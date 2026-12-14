/**
 * Leitura da "LISTAGEM ALUNOS" emitida pelo sistema acadêmico (PDF), com blocos assim:
 *   CURSO: DIREITO
 *   TURMA: DIREITO 2023.1   TURNO: Noite   BLOCO DO PERÍODO LETIVO: 8
 *   MATRÍCULA  ALUNO  SITUAÇÃO   MATRÍCULA  ALUNO  SITUAÇÃO
 *   23204009   ANTONIO ...  MATRICULADO   23204010   ANTONIO ...  MATRICULADO
 * O bloco do período letivo vira a turma "<CURSO> <n>º Período" no Conecta.
 */

export interface AlunoListagem { matricula: string; nome: string; curso: string; turma: string | null; periodo: number | null; situacao: string }

const SITUACOES = /^(MATRICULADO|MATRICULADA|TRANCADO|TRANCADA|CANCELADO|CANCELADA|FORMADO|FORMADA|DESISTENTE|TRANSFERIDO|TRANSFERIDA|EVADIDO|EVADIDA|CONCLU[IÍ]DO|CONCLU[IÍ]DA)$/i;
const MATRICULA = /^\d{6,12}$/;

/** Cada linha visual do PDF como lista de fragmentos de texto, da esquerda para a direita. */
export function lerListagem(linhas: string[][]): AlunoListagem[] {
  const out: AlunoListagem[] = [];
  let curso = '';
  let turma: string | null = null;
  let periodo: number | null = null;
  for (const itens of linhas) {
    const pedacos = itens.map((t) => t.replace(/\s+/g, ' ').trim()).filter(Boolean);
    const texto = pedacos.join(' ');
    const mc = texto.match(/^CURSO:\s*(.+)$/i);
    if (mc && !/Filtros/i.test(texto)) { curso = mc[1].trim(); continue; }
    const mt = texto.match(/TURMA:\s*(.+?)\s+TURNO:.*BLOCO DO PER[IÍ]ODO LETIVO:\s*(\d+)/i);
    if (mt) { turma = mt[1].trim(); periodo = Number(mt[2]); continue; }
    if (!curso) continue;
    // Separa fragmentos que vieram colados ("23204009 ANTONIO CRUZ") em palavras, mantendo a ordem.
    const tokens = pedacos.flatMap((p) => p.split(' '));
    let i = 0;
    while (i < tokens.length) {
      if (!MATRICULA.test(tokens[i])) { i++; continue; }
      const matricula = tokens[i];
      const nome: string[] = [];
      let j = i + 1;
      while (j < tokens.length && !SITUACOES.test(tokens[j]) && !MATRICULA.test(tokens[j])) nome.push(tokens[j++]);
      const situacao = j < tokens.length && SITUACOES.test(tokens[j]) ? tokens[j].toUpperCase() : '';
      if (nome.length && situacao) out.push({ matricula, nome: nome.join(' ').toUpperCase(), curso, turma, periodo, situacao });
      i = situacao ? j + 1 : j;
    }
  }
  return out;
}

export type SituacaoCadastro = 'ativo' | 'trancado' | 'formado' | 'cancelado';
export function situacaoCadastro(s: string): SituacaoCadastro {
  if (/^TRANCAD/.test(s)) return 'trancado';
  if (/^(FORMAD|CONCLU)/.test(s)) return 'formado';
  if (/^(CANCELAD|DESISTENTE|TRANSFERID|EVADID)/.test(s)) return 'cancelado';
  return 'ativo';
}

const sem = (s: string) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toUpperCase().replace(/\s+/g, ' ').trim();

/** Remove nomes completos repetidos (fica o primeiro que aparece com a matrícula mais recente). */
export function semNomesRepetidos(lista: AlunoListagem[]): { unicos: AlunoListagem[]; repetidos: AlunoListagem[] } {
  const porNome = new Map<string, AlunoListagem>();
  const repetidos: AlunoListagem[] = [];
  for (const a of lista) {
    const k = sem(a.nome);
    const atual = porNome.get(k);
    if (!atual) { porNome.set(k, a); continue; }
    // Fica a matrícula mais recente (número maior); a outra vai para a lista de repetidos.
    if (a.matricula > atual.matricula) { repetidos.push(atual); porNome.set(k, a); } else repetidos.push(a);
  }
  return { unicos: [...porNome.values()], repetidos };
}

/** Curso da listagem ("DIREITO") para o código usado no Conecta ("dir"). */
export function cursoDoCadastro(nome: string, cursos: { id: string; nome: string }[]): string | null {
  const n = sem(nome);
  return cursos.find((c) => sem(c.nome) === n || sem(c.id) === n)?.id
    ?? cursos.find((c) => n.includes(sem(c.nome)) || sem(c.nome).includes(n))?.id ?? null;
}

export async function linhasDoPdf(arquivo: File): Promise<string[][]> {
  const pdfjs = await import('pdfjs-dist');
  pdfjs.GlobalWorkerOptions.workerSrc = (await import('pdfjs-dist/build/pdf.worker.min.mjs?url')).default;
  const pdf = await pdfjs.getDocument({ data: await arquivo.arrayBuffer() }).promise;
  const linhas: string[][] = [];
  for (let p = 1; p <= pdf.numPages; p++) {
    const conteudo = await (await pdf.getPage(p)).getTextContent();
    const porY = new Map<number, { x: number; s: string }[]>();
    for (const it of conteudo.items as { str?: string; transform?: number[] }[]) {
      if (!it.str?.trim() || !it.transform) continue;
      const y = Math.round(it.transform[5] / 2) * 2;
      const linha = porY.get(y) ?? porY.set(y, []).get(y)!;
      linha.push({ x: it.transform[4], s: it.str });
    }
    for (const y of [...porY.keys()].sort((a, b) => b - a)) linhas.push(porY.get(y)!.sort((a, b) => a.x - b.x).map((i) => i.s));
  }
  return linhas;
}
