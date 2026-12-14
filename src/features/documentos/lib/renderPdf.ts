import { jsPDF } from 'jspdf';
import QRCode from 'qrcode';
import { mascararCpf } from './mascarar';

// Renderização pura e determinística: mesmo snapshot + assinaturas + código ⇒ mesmos bytes.
// Não usa relógio, fuso da máquina nem canvas (o QR é desenhado com retângulos).

export interface SnapshotDocumento {
  modelo: string;
  modelo_nome: string;
  titulo: string;
  emitido_em: string; // horário local de Fortaleza, sem fuso
  aluno?: { nome: string; matricula: string; cpf?: string; curso_id?: string; curso_nome?: string; turma?: string | null } | null;
  protocolo?: {
    numero: string; tipo_id: string; tipo_nome: string; aberto_em: string; status: string;
    decisao: string | null; parecer_final: string | null; fora_do_prazo?: boolean; dados: Record<string, unknown>;
  } | null;
  texto?: string | null;
  disciplina?: string | null;
  professor?: string | null;
  tcc?: { titulo?: string; situacao?: string; nota_final?: number | null; orientador?: string | null } | null;
  horas?: { categoria: string; descricao: string; emissor?: string | null; data?: string | null; horas_declaradas: number; horas_deferidas: number; deste_protocolo?: boolean }[];
  total_horas?: number;
  /** Texto do modelo vigente na emissão (editável em Admin › Modelos e assinaturas). */
  layout?: LayoutModelo | null;
  evento?: { titulo: string; data: string; local?: string | null; local_frase?: string; carga_horaria: string; inicio?: string; fim?: string } | null;
}

export interface LayoutModelo { titulo?: string; orientacao?: 'retrato' | 'paisagem'; paragrafos: string[] }

/** Campos aceitos nos modelos ({{campo}}), com a descrição exibida no editor. */
export const CAMPOS_MODELO: [string, string][] = [
  ['aluno.nome', 'Nome do aluno'], ['aluno.matricula', 'Matrícula'], ['aluno.curso', 'Curso'], ['aluno.turma', 'Turma'],
  ['protocolo.numero', 'Nº do protocolo'], ['protocolo.tipo', 'Tipo do protocolo'], ['protocolo.aberto_em', 'Data de abertura'],
  ['protocolo.decisao', 'Decisão (DEFERIDO/INDEFERIDO)'], ['protocolo.parecer', 'Parecer final'],
  ['disciplina', 'Disciplina (2ª chamada)'], ['professor', 'Professor (2ª chamada)'],
  ['agendamento.data_prova', 'Data da 2ª chamada'], ['agendamento.horario', 'Horário da 2ª chamada'], ['agendamento.local', 'Local da 2ª chamada'], ['agendamento.taxa', 'Frase da taxa'],
  ['tcc.titulo', 'Título do TCC'], ['tcc.orientador', 'Orientador(a)'], ['tcc.nota_final', 'Nota homologada'],
  ['evento.titulo', 'Título do evento'], ['evento.data', 'Data do evento'], ['evento.local_frase', '", em <local>" do evento'], ['evento.carga_horaria', 'Carga horária do evento'],
  ['dados.<campo>', 'Qualquer campo do pedido (ex.: dados.avaliacao)'], ['texto', 'Texto livre (declarações)'], ['emitido_em', 'Data de emissão'],
];

export interface AssinaturaRender {
  ordem: number;
  papel: string;
  cargo: string | null;
  nome_signatario: string | null;
  status: 'pendente' | 'assinado' | 'recusado';
  assinado_em: string | null;
  sha256_snapshot?: string | null;
}

export interface EntradaPdf {
  snapshot: SnapshotDocumento;
  assinaturas: AssinaturaRender[];
  codigo: string;
  status: 'aguardando_assinatura' | 'assinado' | 'cancelado';
  urlValidacao: string;
  logoDataUrl?: string;
}

const VERDE: [number, number, number] = [30, 100, 56];
const M = 20; // margem (mm)
const L = 210 - 2 * M;

/** ISO com fuso → "dd/mm/aaaa hh:mm" em America/Fortaleza (UTC-3 fixo, sem horário de verão). */
export function dataHoraBR(valor: string | null | undefined): string {
  if (!valor) return '';
  const temFuso = /[zZ]|[+-]\d{2}:?\d{2}$/.test(valor);
  const d = new Date(temFuso ? valor : `${valor.slice(0, 19)}Z`);
  if (Number.isNaN(d.getTime())) return valor;
  const f = new Date(d.getTime() - (temFuso ? 3 * 3600_000 : 0));
  const p = (n: number) => String(n).padStart(2, '0');
  return `${p(f.getUTCDate())}/${p(f.getUTCMonth() + 1)}/${f.getUTCFullYear()} ${p(f.getUTCHours())}:${p(f.getUTCMinutes())}`;
}
export const dataBR = (v: string | null | undefined) => (v ? `${v.slice(8, 10)}/${v.slice(5, 7)}/${v.slice(0, 4)}` : '');

const ISO_DATA = /^\d{4}-\d{2}-\d{2}$/;

/** Valor de um {{campo}} a partir do snapshot (sempre texto; datas ISO viram dd/mm/aaaa). */
export function valorCampo(s: SnapshotDocumento, campo: string): string {
  const p = s.protocolo;
  const d = (p?.dados ?? {}) as Record<string, unknown>;
  const ag = (d.agendamento ?? {}) as Record<string, unknown>;
  const fmt = (v: unknown) => {
    if (v === null || v === undefined || v === '') return '';
    const t = String(v);
    return ISO_DATA.test(t) ? dataBR(t) : t;
  };
  switch (campo) {
    case 'aluno.nome': return s.aluno?.nome ?? '';
    case 'aluno.matricula': return s.aluno?.matricula ?? '';
    case 'aluno.curso': return s.aluno?.curso_nome ?? '';
    case 'aluno.turma': return s.aluno?.turma ?? '';
    case 'protocolo.numero': return p?.numero ?? '';
    case 'protocolo.tipo': return p?.tipo_nome ?? '';
    case 'protocolo.aberto_em': return dataHoraBR(p?.aberto_em);
    case 'protocolo.decisao': return (p?.decisao ?? '').toUpperCase();
    case 'protocolo.parecer': return p?.parecer_final || 'sem observações.';
    case 'disciplina': return s.disciplina ?? '';
    case 'professor': return s.professor ?? '';
    case 'agendamento.taxa':
      return ag.taxa_valor ? `Taxa: R$ ${Number(ag.taxa_valor).toFixed(2).replace('.', ',')}${ag.boleto_link ? ` — boleto: ${ag.boleto_link}` : ''}.` : 'Sem taxa.';
    case 'tcc.titulo': return fmt(s.tcc?.titulo ?? d.titulo ?? d.titulo_final);
    case 'tcc.orientador': return fmt(s.tcc?.orientador);
    case 'tcc.nota_final': return fmt(s.tcc?.nota_final ?? d.nota_homologada);
    case 'texto': return s.texto ?? '';
    case 'emitido_em': return dataBR(s.emitido_em?.slice(0, 10));
    default:
      if (campo.startsWith('agendamento.')) return fmt(ag[campo.slice(12)]);
      if (campo.startsWith('dados.')) return fmt(d[campo.slice(6)]);
      if (campo.startsWith('evento.')) return fmt((s.evento as Record<string, unknown> | null | undefined)?.[campo.slice(7)]);
      return '';
  }
}

/** Substitui {{campo}} pelos valores; campo vazio vira "-" (exceto frases opcionais como evento.local_frase). */
export function preencherModelo(texto: string, s: SnapshotDocumento): string {
  return texto.replace(/\{\{\s*([\w.]+)\s*\}\}/g, (_m, campo: string) => {
    const v = valorCampo(s, campo);
    return v || (campo.endsWith('_frase') || campo === 'texto' ? '' : '-');
  });
}

function corpo(s: SnapshotDocumento): string[] {
  if (s.layout?.paragrafos?.length) {
    return s.layout.paragrafos.flatMap((par) => preencherModelo(par, s).split(/\n+/)).map((t) => t.trim()).filter(Boolean);
  }
  const a = s.aluno;
  const p = s.protocolo;
  const d = (p?.dados ?? {}) as Record<string, string | number | undefined>;
  const quem = a ? `${a.nome}, matrícula ${a.matricula}${a.curso_nome ? `, do curso de ${a.curso_nome}` : ''}${a.turma ? `, turma ${a.turma}` : ''}` : '';
  switch (s.modelo) {
    case 'comprovante_protocolo':
      return [
        `Certificamos que ${quem} protocolou em ${dataHoraBR(p?.aberto_em)} o requerimento nº ${p?.numero} — ${p?.tipo_nome}.`,
        'O requerente declarou, por aceite eletrônico, que as informações prestadas são verdadeiras.',
        'Acompanhe o andamento pelo SIGEP Conecta.',
      ];
    case 'parecer_protocolo':
      return [
        `Requerimento nº ${p?.numero} — ${p?.tipo_nome}, apresentado por ${quem}.`,
        `Decisão: ${(p?.decisao ?? '').toUpperCase()}.`,
        `Parecer: ${p?.parecer_final || 'sem observações.'}`,
      ];
    case 'deferimento_segunda_chamada': {
      const ag = (d.agendamento ?? {}) as unknown as Record<string, string | number | undefined>;
      return [
        `Fica DEFERIDO o pedido de segunda chamada nº ${p?.numero}, apresentado por ${quem}.`,
        `Disciplina: ${s.disciplina ?? '-'}${s.professor ? ` — Prof(a). ${s.professor}` : ''}. Avaliação: ${d.avaliacao ?? '-'}, perdida em ${dataBR(String(d.data_avaliacao ?? ''))}.`,
        `A avaliação será aplicada em ${dataBR(String(ag.data_prova ?? ''))}, às ${ag.horario ?? '-'}, no local: ${ag.local ?? '-'}.`,
        ag.taxa_valor ? `Taxa: R$ ${Number(ag.taxa_valor).toFixed(2).replace('.', ',')}${ag.boleto_link ? ` — boleto: ${ag.boleto_link}` : ''}.` : 'Sem taxa.',
        ...(p?.fora_do_prazo ? ['Pedido apresentado fora do prazo regimental e acolhido pela coordenação.'] : []),
      ];
    }
    case 'termo_aceite_tcc':
      return [
        `Declaramos aceito o projeto de Trabalho de Conclusão de Curso de ${quem} (protocolo nº ${p?.numero}).`,
        `Título: ${s.tcc?.titulo ?? d.titulo ?? '-'}.`,
        `Orientador(a): ${s.tcc?.orientador ?? '-'}${d.coorientador ? `. Coorientador(a): ${d.coorientador}` : ''}. Linha de pesquisa: ${d.linha_pesquisa ?? '-'}.`,
      ];
    case 'homologacao_tcc':
      return [
        `Homologamos o Trabalho de Conclusão de Curso de ${quem} (protocolo nº ${p?.numero}).`,
        `Título: ${s.tcc?.titulo ?? d.titulo_final ?? '-'}. Orientador(a): ${s.tcc?.orientador ?? '-'}.`,
        `Defesa em ${dataBR(String(d.data_defesa ?? ''))}. Banca: ${d.banca ?? '-'}.`,
        `Nota final homologada: ${s.tcc?.nota_final ?? d.nota_homologada ?? '-'}.`,
      ];
    case 'extrato_horas':
      return [`Extrato de horas complementares deferidas de ${quem}${p ? ` (protocolo nº ${p.numero})` : ''}.`];
    default:
      return [...(quem ? [`Titular: ${quem}.`] : []), ...(s.texto ?? '').split(/\n+/).filter(Boolean)];
  }
}

function desenharQr(doc: jsPDF, texto: string, x: number, y: number, tamanho: number) {
  const qr = QRCode.create(texto, { errorCorrectionLevel: 'M' });
  const n = qr.modules.size;
  const c = tamanho / n;
  doc.setFillColor(0, 0, 0);
  for (let r = 0; r < n; r++) {
    for (let col = 0; col < n; col++) {
      if (qr.modules.get(r, col)) doc.rect(x + col * c, y + r * c, c, c, 'F');
    }
  }
}

export async function renderDocumentoPdf(e: EntradaPdf): Promise<Uint8Array<ArrayBuffer>> {
  if (e.snapshot.layout?.orientacao === 'paisagem') return renderCertificado(e);
  const doc = new jsPDF({ unit: 'mm', format: 'a4', compress: true });
  const s = e.snapshot;
  // determinismo: data de criação e ID do arquivo derivados do snapshot/código
  const criado = new Date(`${(s.emitido_em || '2000-01-01T00:00:00').slice(0, 19)}Z`);
  doc.setCreationDate(Number.isNaN(criado.getTime()) ? new Date(0) : criado);
  doc.setFileId(Array.from(e.codigo.padEnd(16, '0').slice(0, 16)).map((ch) => ch.charCodeAt(0).toString(16).padStart(2, '0')).join('').toUpperCase());
  doc.setProperties({ title: s.titulo, subject: s.modelo_nome, author: 'SIGEP', creator: 'SIGEP Conecta' });

  const cabecalho = () => {
    doc.setFillColor(...VERDE);
    doc.rect(0, 0, 210, 4, 'F');
    if (e.logoDataUrl) {
      try { doc.addImage(e.logoDataUrl, 'JPEG', M, 10, 22, 22); } catch { /* logo opcional */ }
    }
    doc.setTextColor(...VERDE);
    doc.setFont('helvetica', 'bold');
    doc.setFontSize(13);
    doc.text('SIGEP', M + 26, 18);
    doc.setFont('helvetica', 'normal');
    doc.setFontSize(9);
    doc.setTextColor(90, 90, 90);
    doc.text('Secretaria Acadêmica', M + 26, 24);
    doc.setDrawColor(...VERDE);
    doc.line(M, 36, 210 - M, 36);
  };
  const rodape = (pagina: number, total: number) => {
    doc.setFontSize(8);
    doc.setTextColor(90, 90, 90);
    doc.text(`Código de validação: ${e.codigo}`, M, 285);
    doc.text(`Valide em ${e.urlValidacao}`, M, 289);
    doc.text(`Página ${pagina} de ${total}`, 210 - M, 289, { align: 'right' });
  };
  const marcaDagua = () => {
    if (e.status === 'assinado') return;
    doc.setTextColor(200, 200, 200);
    doc.setFont('helvetica', 'bold');
    doc.setFontSize(34);
    doc.text(e.status === 'cancelado' ? 'DOCUMENTO CANCELADO' : 'PRÉVIA — AGUARDANDO ASSINATURAS', 105, 160, { align: 'center', angle: 30 });
  };

  cabecalho();
  marcaDagua();
  let y = 50;
  doc.setTextColor(20, 20, 20);
  doc.setFont('helvetica', 'bold');
  doc.setFontSize(15);
  doc.text((s.layout?.titulo || s.modelo_nome).toUpperCase(), 105, y, { align: 'center' });
  y += 12;
  doc.setFont('helvetica', 'normal');
  doc.setFontSize(11);
  const novaPaginaSe = (alturaNecessaria: number) => {
    if (y + alturaNecessaria > 265) { doc.addPage(); cabecalho(); marcaDagua(); y = 48; doc.setTextColor(20, 20, 20); doc.setFont('helvetica', 'normal'); doc.setFontSize(11); }
  };
  for (const par of corpo(s)) {
    const linhas = doc.splitTextToSize(par, L) as string[];
    novaPaginaSe(linhas.length * 5.5);
    doc.text(linhas, M, y, { align: 'justify', maxWidth: L });
    y += linhas.length * 5.5 + 3;
  }

  if (s.modelo === 'extrato_horas' && s.horas?.length) {
    y += 2;
    doc.setFontSize(9);
    doc.setFont('helvetica', 'bold');
    const cols = [M, M + 22, M + 70, M + 135, M + 152];
    novaPaginaSe(8);
    ['Data', 'Categoria', 'Atividade', 'Declar.', 'Deferidas'].forEach((t, i) => doc.text(t, cols[i], y));
    y += 5;
    doc.setFont('helvetica', 'normal');
    for (const h of s.horas) {
      const desc = doc.splitTextToSize(h.descricao, 62) as string[];
      novaPaginaSe(desc.length * 4.5 + 2);
      doc.text(dataBR(h.data ?? ''), cols[0], y);
      doc.text(doc.splitTextToSize(h.categoria, 46) as string[], cols[1], y);
      doc.text(desc, cols[2], y);
      doc.text(String(h.horas_declaradas), cols[3], y);
      doc.text(String(h.horas_deferidas), cols[4], y);
      y += Math.max(desc.length, 2) * 4.5 + 1;
    }
    doc.setFont('helvetica', 'bold');
    doc.text(`Total deferido: ${s.total_horas ?? 0} h`, 210 - M, y + 2, { align: 'right' });
    y += 10;
    doc.setFontSize(11);
  }

  y += 4;
  novaPaginaSe(10);
  doc.setFont('helvetica', 'normal');
  doc.setFontSize(10);
  doc.text(`Emitido em ${dataHoraBR(s.emitido_em)}.`, M, y);
  y += 12;

  for (const a of [...e.assinaturas].sort((x, z) => x.ordem - z.ordem)) {
    novaPaginaSe(22);
    doc.setDrawColor(120, 120, 120);
    doc.line(M + 30, y, 210 - M - 30, y);
    doc.setFont('helvetica', 'bold');
    doc.text(a.nome_signatario ?? '(assinatura pendente)', 105, y + 5, { align: 'center' });
    doc.setFont('helvetica', 'normal');
    doc.text(a.cargo ?? a.papel, 105, y + 10, { align: 'center' });
    doc.setFontSize(8);
    doc.text(a.status === 'assinado' ? `Assinado eletronicamente em ${dataHoraBR(a.assinado_em)}` : 'Pendente', 105, y + 14, { align: 'center' });
    doc.setFontSize(10);
    y += 22;
  }

  desenharQr(doc, e.urlValidacao, 210 - M - 26, 250, 26);

  if (e.status === 'assinado') {
    doc.addPage();
    cabecalho();
    y = 50;
    doc.setTextColor(20, 20, 20);
    doc.setFont('helvetica', 'bold');
    doc.setFontSize(13);
    doc.text('MANIFESTO DE ASSINATURAS', 105, y, { align: 'center' });
    y += 10;
    doc.setFont('helvetica', 'normal');
    doc.setFontSize(9);
    const intro = doc.splitTextToSize(
      `Documento "${s.titulo}", código ${e.codigo}, assinado eletronicamente com reautenticação do signatário, nos termos da Lei 14.063/2020. ` +
      'Cada assinatura registra data, hora e o resumo SHA-256 do conteúdo assinado.', L) as string[];
    doc.text(intro, M, y);
    y += intro.length * 4.5 + 6;
    for (const a of [...e.assinaturas].sort((x, z) => x.ordem - z.ordem)) {
      doc.setFont('helvetica', 'bold');
      doc.text(`${a.ordem}. ${a.nome_signatario ?? '-'} — ${a.cargo ?? a.papel}`, M, y);
      doc.setFont('helvetica', 'normal');
      doc.text(`Assinado em ${dataHoraBR(a.assinado_em)}`, M + 4, y + 5);
      if (a.sha256_snapshot) doc.text(`SHA-256 do conteúdo: ${a.sha256_snapshot}`, M + 4, y + 10);
      y += 17;
    }
    if (s.aluno?.cpf) doc.text(`Titular: ${s.aluno.nome} — CPF ${mascararCpf(s.aluno.cpf)}`, M, y + 4);
  }

  const total = doc.getNumberOfPages();
  for (let i = 1; i <= total; i++) { doc.setPage(i); rodape(i, total); }
  return new Uint8Array(doc.output('arraybuffer'));
}

/** Carrega uma imagem (ex.: logo importado pelo Vite) como data URL para o PDF. */
export async function carregarDataUrl(url: string): Promise<string | undefined> {
  try {
    const blob = await (await fetch(url)).blob();
    return await new Promise((ok) => { const r = new FileReader(); r.onload = () => ok(String(r.result)); r.readAsDataURL(blob); });
  } catch { return undefined; }
}

const OURO: [number, number, number] = [196, 150, 40];

/**
 * Certificado em A4 paisagem: moldura dupla verde e dourada, rosáceas nos cantos, título em serifa,
 * texto do modelo centralizado, assinaturas, código e QR de validação. Também determinístico.
 */
function renderCertificado(e: EntradaPdf): Uint8Array<ArrayBuffer> {
  const doc = new jsPDF({ unit: 'mm', format: 'a4', orientation: 'landscape', compress: true });
  const s = e.snapshot;
  const W = 297;
  const H = 210;
  const criado = new Date(`${(s.emitido_em || '2000-01-01T00:00:00').slice(0, 19)}Z`);
  doc.setCreationDate(Number.isNaN(criado.getTime()) ? new Date(0) : criado);
  doc.setFileId(Array.from(e.codigo.padEnd(16, '0').slice(0, 16)).map((ch) => ch.charCodeAt(0).toString(16).padStart(2, '0')).join('').toUpperCase());
  doc.setProperties({ title: s.titulo, subject: s.modelo_nome, author: 'SIGEP', creator: 'SIGEP Conecta' });

  // Moldura
  doc.setFillColor(...VERDE);
  doc.rect(0, 0, W, H, 'F');
  doc.setFillColor(255, 255, 255);
  doc.rect(8, 8, W - 16, H - 16, 'F');
  doc.setDrawColor(...OURO);
  doc.setLineWidth(0.8);
  doc.rect(12, 12, W - 24, H - 24);
  doc.setLineWidth(0.25);
  doc.rect(14, 14, W - 28, H - 28);
  // Rosáceas (guilhochê simplificado) nos cantos
  const rosacea = (cx: number, cy: number) => {
    doc.setLineWidth(0.15);
    for (let k = 0; k < 6; k++) {
      const R = 7 + k * 2.2;
      const pts: [number, number][] = [];
      for (let i = 0; i <= 72; i++) {
        const t = (i / 72) * Math.PI * 2;
        const r = R + 0.9 * Math.sin(12 * t + k);
        pts.push([cx + r * Math.cos(t), cy + r * Math.sin(t)]);
      }
      doc.setDrawColor(...(k % 2 ? VERDE : OURO));
      for (let i = 1; i < pts.length; i++) doc.line(pts[i - 1][0], pts[i - 1][1], pts[i][0], pts[i][1]);
    }
  };
  rosacea(14, 14); rosacea(W - 14, 14); rosacea(14, H - 14); rosacea(W - 14, H - 14);

  if (e.status !== 'assinado') {
    doc.setTextColor(215, 215, 215);
    doc.setFont('helvetica', 'bold');
    doc.setFontSize(40);
    doc.text(e.status === 'cancelado' ? 'CANCELADO' : 'PRÉVIA', W / 2, H / 2 + 10, { align: 'center', angle: 15 });
  }

  // Cabeçalho
  if (e.logoDataUrl) { try { doc.addImage(e.logoDataUrl, 'JPEG', W / 2 - 9, 22, 18, 18); } catch { /* opcional */ } }
  doc.setTextColor(...VERDE);
  doc.setFont('helvetica', 'bold');
  doc.setFontSize(11);
  doc.text('SIGEP', W / 2, 47, { align: 'center', charSpace: 1.2 });
  doc.setFont('times', 'bold');
  doc.setFontSize(40);
  doc.setTextColor(25, 45, 35);
  doc.text((s.layout?.titulo || 'Certificado').toUpperCase(), W / 2, 66, { align: 'center', charSpace: 2 });
  doc.setDrawColor(...OURO);
  doc.setLineWidth(0.6);
  doc.line(W / 2 - 22, 71, W / 2 + 22, 71);

  // Texto: o nome do aluno ganha linha própria, em destaque (quando aparece no 1º parágrafo do modelo).
  const paragrafos = corpo(s);
  const nome = s.aluno?.nome ?? '';
  let y = 84;
  const escrever = (texto: string, tam: number) => {
    doc.setFont('times', 'normal');
    doc.setFontSize(tam);
    doc.setTextColor(40, 40, 40);
    const linhas = doc.splitTextToSize(texto, W - 80) as string[];
    doc.text(linhas, W / 2, y, { align: 'center' });
    y += linhas.length * (tam * 0.47) + 3;
  };
  paragrafos.forEach((par, i) => {
    const pos = i === 0 && nome ? par.indexOf(nome) : -1;
    if (pos < 0) { escrever(par, 14); return; }
    const antes = par.slice(0, pos).trim();
    const depois = par.slice(pos + nome.length).replace(/^[,\s]+/, '').trim();
    if (antes) escrever(antes, 14);
    y += 4;
    doc.setFont('times', 'bolditalic');
    doc.setFontSize(28);
    doc.setTextColor(25, 45, 35);
    doc.text(nome, W / 2, y, { align: 'center' });
    doc.setDrawColor(...OURO);
    doc.setLineWidth(0.4);
    const larg = Math.min(doc.getTextWidth(nome) + 16, W - 90);
    doc.line(W / 2 - larg / 2, y + 3, W / 2 + larg / 2, y + 3);
    y += 13;
    if (depois) escrever(depois, 14);
  });
  doc.setFont('helvetica', 'normal');
  doc.setFontSize(9);
  doc.setTextColor(90, 90, 90);
  doc.text(`Emitido em ${dataHoraBR(s.emitido_em)}.`, W / 2, Math.min(y + 4, 140), { align: 'center' });

  // Assinaturas
  const ass = [...e.assinaturas].sort((x, z) => x.ordem - z.ordem);
  const largura = 70;
  const espaco = ass.length > 1 ? Math.min(100, (W - 60) / ass.length) : 0;
  const x0 = W / 2 - (espaco * (ass.length - 1)) / 2;
  ass.forEach((a, i) => {
    const x = x0 + i * espaco;
    doc.setDrawColor(120, 120, 120);
    doc.setLineWidth(0.3);
    doc.line(x - largura / 2, 160, x + largura / 2, 160);
    doc.setFont('helvetica', 'bold');
    doc.setFontSize(10);
    doc.setTextColor(30, 30, 30);
    doc.text(a.nome_signatario ?? '(assinatura pendente)', x, 165, { align: 'center' });
    doc.setFont('helvetica', 'normal');
    doc.setFontSize(9);
    doc.text(a.cargo ?? a.papel, x, 170, { align: 'center' });
    doc.setFontSize(7);
    doc.setTextColor(110, 110, 110);
    doc.text(a.status === 'assinado' ? `Assinado eletronicamente em ${dataHoraBR(a.assinado_em)}` : 'Pendente', x, 174, { align: 'center' });
  });

  // Validação
  desenharQr(doc, e.urlValidacao, W - 46, H - 50, 24);
  doc.setFontSize(7.5);
  doc.setTextColor(90, 90, 90);
  doc.text(`Código de validação: ${e.codigo}`, 36, H - 25);
  doc.text(`Valide em ${e.urlValidacao}`, 36, H - 21);
  return new Uint8Array(doc.output('arraybuffer'));
}
