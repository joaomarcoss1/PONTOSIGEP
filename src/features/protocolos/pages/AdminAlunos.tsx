import { useMemo, useRef, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { FileText, FileUp, Plus, Search, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Badge } from '@/components/ui/badge';
import { Checkbox } from '@/components/ui/checkbox';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useToast } from '@/hooks/use-toast';
import { useConfirm } from '@/hooks/useConfirm';
import { useAppSettings } from '@/hooks/useAppSettings';
import { supabase } from '@/integrations/supabase/client';
import { readSpreadsheetFile } from '@/lib/rosterImport';
import { academicoDb, rpc } from '../api/db';
import { Carregando, Erro, Vazio } from '../components/Estados';
import { cpfValido, formatarCpf, somenteDigitos } from '../lib/cpf';
import { parsePlanilhaAlunos, type LinhaAluno } from '../lib/importAlunos';
import { cursoDoCadastro, lerListagem, linhasDoPdf, semNomesRepetidos, situacaoCadastro, type AlunoListagem } from '../lib/listagemPdf';

interface Aluno {
  id: string; user_id: string | null; matricula: string; nome: string; cpf: string | null; data_nascimento: string | null;
  email: string | null; telefone: string | null; curso_id: string; turma_id: string | null; situacao: string;
}
type Edicao = Omit<Aluno, 'id' | 'user_id' | 'cpf' | 'data_nascimento'> & { id?: string; cpf: string; data_nascimento: string };
const SITUACOES = ['ativo', 'trancado', 'formado', 'cancelado'];
const NOVO: Edicao = { matricula: '', nome: '', cpf: '', data_nascimento: '', email: '', telefone: '', curso_id: '', turma_id: null, situacao: 'ativo' };
const TODOS = '__todos';
const POR_PAGINA = 100;

const sem = (s: string) => s.normalize('NFD').replace(/[̀-ͯ]/g, '').toUpperCase().replace(/\s+/g, ' ').trim();

interface PreviaPdf { novos: (AlunoListagem & { curso_id: string | null })[]; repetidosNoArquivo: AlunoListagem[]; jaCadastrados: AlunoListagem[]; semCurso: AlunoListagem[] }
interface ResultadoImportacao { inseridos: number; matricula_repetida: unknown[]; nome_repetido: unknown[]; erros: unknown[] }

/** Banco de alunos do Conecta: cadastro, edição, exclusão e importação (listagem em PDF ou planilha). */
export default function AdminAlunos() {
  const { toast } = useToast();
  const { confirm, ConfirmDialog } = useConfirm();
  const qc = useQueryClient();
  const { cursos } = useAppSettings();
  const [busca, setBusca] = useState('');
  const [fCurso, setFCurso] = useState(TODOS);
  const [fTurma, setFTurma] = useState(TODOS);
  const [fSituacao, setFSituacao] = useState(TODOS);
  const [limite, setLimite] = useState(POR_PAGINA);
  const [marcados, setMarcados] = useState<Set<string>>(new Set());
  const [edit, setEdit] = useState<Edicao | null>(null);
  const [previa, setPrevia] = useState<LinhaAluno[] | null>(null);
  const [previaPdf, setPreviaPdf] = useState<PreviaPdf | null>(null);
  const [lendo, setLendo] = useState(false);
  const [salvando, setSalvando] = useState(false);
  const planilhaRef = useRef<HTMLInputElement>(null);
  const pdfRef = useRef<HTMLInputElement>(null);

  const alunos = useQuery({
    queryKey: ['admin_alunos'],
    queryFn: async () => {
      const { data, error } = await academicoDb.from('alunos').select('*').order('nome').limit(10000);
      if (error) throw new Error(error.message);
      return data as Aluno[];
    },
  });
  const turmas = useQuery({
    queryKey: ['turmas_lista'],
    queryFn: async () => ((await supabase.from('turmas').select('id, nome, curso_id').order('nome')).data ?? []) as { id: string; nome: string; curso_id: string }[],
  });
  const atualizar = () => { void qc.invalidateQueries({ queryKey: ['admin_alunos'] }); void qc.invalidateQueries({ queryKey: ['turmas_lista'] }); };

  const lista = useMemo(() => {
    const q = sem(busca);
    const dig = somenteDigitos(busca);
    return (alunos.data ?? []).filter((a) =>
      (fCurso === TODOS || a.curso_id === fCurso) && (fTurma === TODOS || a.turma_id === fTurma) && (fSituacao === TODOS || a.situacao === fSituacao) &&
      (!q || sem(a.nome).includes(q) || a.matricula.toUpperCase().includes(q) || (!!dig && dig.length >= 4 && !!a.cpf?.includes(dig))));
  }, [alunos.data, busca, fCurso, fTurma, fSituacao]);
  const nomeTurma = (id: string | null) => turmas.data?.find((t) => t.id === id)?.nome;
  const nomeCurso = (id: string) => cursos.find((c) => c.id === id)?.nome ?? id;
  const visiveis = lista.slice(0, limite);
  const todosMarcados = visiveis.length > 0 && visiveis.every((a) => marcados.has(a.id));

  function alternar(id: string) {
    setMarcados((m) => { const n = new Set(m); if (n.has(id)) n.delete(id); else n.add(id); return n; });
  }

  async function salvar() {
    if (!edit) return;
    const cpf = somenteDigitos(edit.cpf);
    if (!edit.matricula.trim() || !edit.nome.trim() || !edit.curso_id) return toast({ title: 'Preencha matrícula, nome e curso', variant: 'destructive' });
    if (cpf && !cpfValido(cpf)) return toast({ title: 'CPF inválido', description: 'Corrija ou deixe em branco.', variant: 'destructive' });
    const dupNome = (alunos.data ?? []).find((a) => a.id !== edit.id && sem(a.nome) === sem(edit.nome));
    if (dupNome && !(await confirm(`Já existe "${dupNome.nome}" (matrícula ${dupNome.matricula}). Cadastrar mesmo assim?`, { title: 'Nome repetido', confirmLabel: 'Cadastrar' }))) return;
    setSalvando(true);
    const { id, ...resto } = edit;
    const dados = {
      ...resto, cpf: cpf || null, data_nascimento: edit.data_nascimento || null, matricula: edit.matricula.trim(),
      nome: edit.nome.replace(/\s+/g, ' ').trim().toUpperCase(), email: edit.email?.trim() || null, telefone: edit.telefone?.trim() || null,
      updated_at: new Date().toISOString(),
    };
    const { error } = id ? await academicoDb.from('alunos').update(dados).eq('id', id) : await academicoDb.from('alunos').insert(dados);
    setSalvando(false);
    if (error) return toast({ title: 'Não foi possível salvar', description: /duplicate|unique/i.test(error.message) ? 'Matrícula ou CPF já cadastrados.' : error.message, variant: 'destructive' });
    setEdit(null);
    toast({ title: id ? 'Aluno atualizado' : 'Aluno cadastrado' });
    atualizar();
  }

  async function excluir(ids: string[]) {
    if (!ids.length) return;
    const nomes = (alunos.data ?? []).filter((a) => ids.includes(a.id)).map((a) => a.nome);
    const texto = ids.length === 1 ? `${nomes[0]} será removido(a) do cadastro e perde o acesso ao Conecta.` : `${ids.length} alunos serão removidos do cadastro e perdem o acesso ao Conecta.`;
    if (!(await confirm(`${texto} Quem já tem protocolos ou documentos não é excluído (mude a situação para "cancelado").`, { title: 'Excluir alunos?', confirmLabel: 'Excluir', danger: true }))) return;
    setSalvando(true);
    try {
      const r = await rpc<{ excluidos: number; bloqueados: { nome: string }[] }>('alunos_excluir', { p_ids: ids });
      toast({
        title: `${r.excluidos} aluno(s) excluído(s)`,
        description: r.bloqueados.length ? `Não excluídos (têm histórico): ${r.bloqueados.map((b) => b.nome).join(', ')}` : undefined,
        variant: r.bloqueados.length && !r.excluidos ? 'destructive' : 'default',
      });
      setMarcados(new Set());
      setEdit(null);
      atualizar();
    } catch (x) { toast({ title: (x as Error).message, variant: 'destructive' }); }
    finally { setSalvando(false); }
  }

  async function lerPlanilha(f: File) {
    try {
      const rows = await readSpreadsheetFile(f);
      const existentes = { matriculas: new Set((alunos.data ?? []).map((a) => a.matricula.toLowerCase())), cpfs: new Set((alunos.data ?? []).map((a) => a.cpf ?? '').filter(Boolean)) };
      setPrevia(parsePlanilhaAlunos(rows, cursos, turmas.data ?? [], existentes));
    } catch (e) {
      toast({ title: 'Não foi possível ler o arquivo', description: (e as Error).message, variant: 'destructive' });
    }
  }

  async function lerPdf(arquivos: File[]) {
    setLendo(true);
    try {
      let todos: AlunoListagem[] = [];
      for (const f of arquivos) todos = todos.concat(lerListagem(await linhasDoPdf(f)));
      if (!todos.length) throw new Error('Nenhum aluno encontrado. Use a "Listagem de alunos" exportada do sistema acadêmico.');
      const { unicos, repetidos } = semNomesRepetidos(todos);
      const mats = new Set((alunos.data ?? []).map((a) => a.matricula.toUpperCase()));
      const nomes = new Set((alunos.data ?? []).map((a) => sem(a.nome)));
      const jaCadastrados = unicos.filter((a) => mats.has(a.matricula.toUpperCase()) || nomes.has(sem(a.nome)));
      const restantes = unicos.filter((a) => !jaCadastrados.includes(a)).map((a) => ({ ...a, curso_id: cursoDoCadastro(a.curso, cursos) }));
      setPreviaPdf({ novos: restantes.filter((a) => a.curso_id), semCurso: restantes.filter((a) => !a.curso_id), repetidosNoArquivo: repetidos, jaCadastrados });
    } catch (e) {
      toast({ title: 'Não foi possível ler o PDF', description: (e as Error).message, variant: 'destructive' });
    } finally { setLendo(false); }
  }

  async function importarPdf() {
    if (!previaPdf) return;
    setSalvando(true);
    let inseridos = 0;
    try {
      const itens = previaPdf.novos.map((a) => ({ matricula: a.matricula, nome: a.nome, curso_id: a.curso_id, periodo: a.periodo, situacao: situacaoCadastro(a.situacao) }));
      for (let i = 0; i < itens.length; i += 100) {
        const r = await rpc<ResultadoImportacao>('alunos_importar', { p: itens.slice(i, i + 100) });
        inseridos += r.inseridos;
      }
      setPreviaPdf(null);
      toast({ title: `${inseridos} aluno(s) importado(s)`, description: 'Eles já podem entrar no Conecta com nome e matrícula.' });
    } catch (x) {
      toast({ title: `Importação interrompida após ${inseridos} aluno(s)`, description: (x as Error).message, variant: 'destructive' });
    } finally { setSalvando(false); atualizar(); }
  }

  async function importarPlanilha() {
    const validos = (previa ?? []).filter((l) => !l.erros.length);
    setSalvando(true);
    for (let i = 0; i < validos.length; i += 200) {
      const lote = validos.slice(i, i + 200).map(({ matricula, nome, cpf, data_nascimento, email, curso_id, turma_id }) =>
        ({ matricula, nome, cpf: cpf || null, data_nascimento: data_nascimento || null, email, curso_id, turma_id }));
      const { error } = await academicoDb.from('alunos').insert(lote);
      if (error) {
        setSalvando(false);
        atualizar();
        return toast({ title: `Importação parou na linha ${validos[i].linha}`, description: error.message, variant: 'destructive' });
      }
    }
    setSalvando(false);
    setPrevia(null);
    toast({ title: `${validos.length} aluno(s) importado(s)` });
    atualizar();
  }

  return (
    <div className="space-y-4">
      {ConfirmDialog}
      <div className="flex flex-wrap items-center gap-2">
        <div className="relative min-w-[12rem] flex-1">
          <Search className="absolute left-2.5 top-2.5 h-4 w-4 text-muted-foreground" />
          <Input className="pl-8" placeholder="Buscar por nome, matrícula ou CPF" value={busca} onChange={(e) => { setBusca(e.target.value); setLimite(POR_PAGINA); }} />
        </div>
        <Button variant="outline" onClick={() => pdfRef.current?.click()} disabled={lendo}><FileText className="h-4 w-4" /> {lendo ? 'Lendo PDF…' : 'Importar listagem (PDF)'}</Button>
        <input ref={pdfRef} type="file" accept="application/pdf,.pdf" multiple className="hidden" onChange={(e) => { const fs = [...(e.target.files ?? [])]; if (fs.length) void lerPdf(fs); e.target.value = ''; }} />
        <Button variant="outline" onClick={() => planilhaRef.current?.click()}><FileUp className="h-4 w-4" /> Planilha</Button>
        <input ref={planilhaRef} type="file" accept=".csv,.xlsx,.xls" className="hidden" onChange={(e) => { const f = e.target.files?.[0]; if (f) void lerPlanilha(f); e.target.value = ''; }} />
        <Button onClick={() => setEdit({ ...NOVO })}><Plus className="h-4 w-4" /> Novo aluno</Button>
      </div>

      <div className="flex flex-wrap items-center gap-2">
        <Select value={fCurso} onValueChange={(v) => { setFCurso(v); setFTurma(TODOS); setLimite(POR_PAGINA); }}>
          <SelectTrigger className="h-9 w-[11rem]"><SelectValue /></SelectTrigger>
          <SelectContent><SelectItem value={TODOS}>Todos os cursos</SelectItem>{cursos.map((c) => <SelectItem key={c.id} value={c.id}>{c.nome}</SelectItem>)}</SelectContent>
        </Select>
        <Select value={fTurma} onValueChange={(v) => { setFTurma(v); setLimite(POR_PAGINA); }}>
          <SelectTrigger className="h-9 w-[11rem]"><SelectValue /></SelectTrigger>
          <SelectContent>
            <SelectItem value={TODOS}>Todas as turmas</SelectItem>
            {(turmas.data ?? []).filter((t) => fCurso === TODOS || t.curso_id === fCurso).map((t) => <SelectItem key={t.id} value={t.id}>{t.nome}</SelectItem>)}
          </SelectContent>
        </Select>
        <Select value={fSituacao} onValueChange={(v) => { setFSituacao(v); setLimite(POR_PAGINA); }}>
          <SelectTrigger className="h-9 w-[9.5rem]"><SelectValue /></SelectTrigger>
          <SelectContent><SelectItem value={TODOS}>Toda situação</SelectItem>{SITUACOES.map((s) => <SelectItem key={s} value={s} className="capitalize">{s}</SelectItem>)}</SelectContent>
        </Select>
        {marcados.size > 0 && (
          <Button variant="destructive" size="sm" className="ml-auto" disabled={salvando} onClick={() => excluir([...marcados])}><Trash2 className="h-4 w-4" /> Excluir {marcados.size} selecionado(s)</Button>
        )}
      </div>

      {alunos.isLoading ? <Carregando /> : alunos.error ? <Erro erro={alunos.error} /> : !lista.length ? <Vazio texto={alunos.data?.length ? 'Nenhum aluno neste filtro.' : 'Nenhum aluno cadastrado. Importe a listagem em PDF do sistema acadêmico.'} /> : (
        <div className="overflow-hidden rounded-md border border-border bg-card">
          <div className="flex items-center gap-3 border-b border-border px-3 py-2 text-xs text-muted-foreground">
            <Checkbox checked={todosMarcados} aria-label="Selecionar todos os visíveis"
              onCheckedChange={(v) => setMarcados((m) => { const n = new Set(m); visiveis.forEach((a) => (v ? n.add(a.id) : n.delete(a.id))); return n; })} />
            <span>{lista.length} aluno(s){lista.length !== (alunos.data?.length ?? 0) ? ` de ${alunos.data?.length}` : ''}</span>
          </div>
          <ul className="divide-y divide-border">
            {visiveis.map((a) => (
              <li key={a.id} className="flex items-center gap-3 px-3 py-2.5 hover:bg-muted/40">
                <Checkbox checked={marcados.has(a.id)} onCheckedChange={() => alternar(a.id)} aria-label={`Selecionar ${a.nome}`} />
                <button type="button" className="flex min-w-0 flex-1 flex-wrap items-center justify-between gap-2 text-left"
                  onClick={() => setEdit({ ...a, cpf: a.cpf ?? '', data_nascimento: a.data_nascimento ?? '', email: a.email ?? '', telefone: a.telefone ?? '' })}>
                  <span className="min-w-0">
                    <span className="block truncate font-medium">{a.nome}</span>
                    <span className="block text-xs text-muted-foreground"><span className="font-mono">{a.matricula}</span> · {nomeCurso(a.curso_id)}{nomeTurma(a.turma_id) ? ` · ${nomeTurma(a.turma_id)}` : ''}</span>
                  </span>
                  <span className="flex gap-1.5">
                    {a.situacao !== 'ativo' && <Badge variant="secondary" className="capitalize">{a.situacao}</Badge>}
                    <Badge variant={a.user_id ? 'default' : 'outline'}>{a.user_id ? 'já acessou' : 'nunca acessou'}</Badge>
                  </span>
                </button>
              </li>
            ))}
          </ul>
          {lista.length > limite && (
            <div className="border-t border-border p-2 text-center"><Button variant="ghost" size="sm" onClick={() => setLimite((l) => l + POR_PAGINA)}>Mostrar mais {Math.min(POR_PAGINA, lista.length - limite)}</Button></div>
          )}
        </div>
      )}

      {edit && (
        <Dialog open onOpenChange={(o) => !o && setEdit(null)}>
          <DialogContent className="max-h-[90vh] max-w-lg overflow-y-auto">
            <DialogHeader><DialogTitle>{edit.id ? 'Editar aluno' : 'Novo aluno'}</DialogTitle><DialogDescription>O aluno entra no Conecta com o primeiro nome e a matrícula.</DialogDescription></DialogHeader>
            <div className="grid gap-3 sm:grid-cols-2">
              <div className="space-y-1"><Label>Matrícula *</Label><Input className="input-premium h-11 font-mono" value={edit.matricula} onChange={(e) => setEdit({ ...edit, matricula: e.target.value })} /></div>
              <div className="space-y-1"><Label>Situação</Label>
                <Select value={edit.situacao} onValueChange={(v) => setEdit({ ...edit, situacao: v })}>
                  <SelectTrigger className="h-11"><SelectValue /></SelectTrigger>
                  <SelectContent>{SITUACOES.map((s) => <SelectItem key={s} value={s} className="capitalize">{s}</SelectItem>)}</SelectContent>
                </Select>
              </div>
              <div className="space-y-1 sm:col-span-2"><Label>Nome completo *</Label><Input className="input-premium h-11" value={edit.nome} onChange={(e) => setEdit({ ...edit, nome: e.target.value })} /></div>
              <div className="space-y-1"><Label>Curso *</Label>
                <Select value={edit.curso_id} onValueChange={(v) => setEdit({ ...edit, curso_id: v, turma_id: null })}>
                  <SelectTrigger className="h-11"><SelectValue placeholder="Curso" /></SelectTrigger>
                  <SelectContent>{cursos.map((c) => <SelectItem key={c.id} value={c.id}>{c.nome}</SelectItem>)}</SelectContent>
                </Select>
              </div>
              <div className="space-y-1"><Label>Turma</Label>
                <Select value={edit.turma_id ?? ''} onValueChange={(v) => setEdit({ ...edit, turma_id: v })}>
                  <SelectTrigger className="h-11"><SelectValue placeholder="Turma" /></SelectTrigger>
                  <SelectContent>{(turmas.data ?? []).filter((t) => t.curso_id === edit.curso_id).map((t) => <SelectItem key={t.id} value={t.id}>{t.nome}</SelectItem>)}</SelectContent>
                </Select>
              </div>
              <div className="space-y-1"><Label>CPF</Label><Input className="input-premium h-11" inputMode="numeric" placeholder="Opcional" value={formatarCpf(edit.cpf)} onChange={(e) => setEdit({ ...edit, cpf: e.target.value })} /></div>
              <div className="space-y-1"><Label>Nascimento</Label><Input className="input-premium h-11" type="date" value={edit.data_nascimento} onChange={(e) => setEdit({ ...edit, data_nascimento: e.target.value })} /></div>
              <div className="space-y-1"><Label>E-mail</Label><Input className="input-premium h-11" type="email" placeholder="Opcional" value={edit.email ?? ''} onChange={(e) => setEdit({ ...edit, email: e.target.value })} /></div>
              <div className="space-y-1"><Label>Telefone</Label><Input className="input-premium h-11" placeholder="Opcional" value={edit.telefone ?? ''} onChange={(e) => setEdit({ ...edit, telefone: e.target.value })} /></div>
            </div>
            <DialogFooter className="gap-2 sm:justify-between">
              {edit.id ? <Button variant="ghost" className="text-destructive hover:text-destructive" disabled={salvando} onClick={() => excluir([edit.id!])}><Trash2 className="h-4 w-4" /> Excluir</Button> : <span />}
              <div className="flex gap-2"><Button variant="ghost" onClick={() => setEdit(null)}>Cancelar</Button><Button onClick={salvar} disabled={salvando}>Salvar</Button></div>
            </DialogFooter>
          </DialogContent>
        </Dialog>
      )}

      {previaPdf && (
        <Dialog open onOpenChange={(o) => !o && setPreviaPdf(null)}>
          <DialogContent className="max-h-[90vh] max-w-3xl overflow-y-auto">
            <DialogHeader>
              <DialogTitle>Importar listagem de alunos</DialogTitle>
              <DialogDescription>
                <b>{previaPdf.novos.length}</b> novo(s) para cadastrar · {previaPdf.jaCadastrados.length} já cadastrado(s) · {previaPdf.repetidosNoArquivo.length} nome(s) repetido(s) no arquivo (ficou só um)
                {previaPdf.semCurso.length ? ` · ${previaPdf.semCurso.length} com curso não encontrado` : ''}.
              </DialogDescription>
            </DialogHeader>
            {previaPdf.repetidosNoArquivo.length > 0 && (
              <p className="rounded-md bg-muted/60 p-2 text-xs text-muted-foreground">Nomes repetidos (mantida a matrícula mais recente; ignoradas): {previaPdf.repetidosNoArquivo.map((a) => `${a.nome} (${a.matricula})`).join('; ')}</p>
            )}
            {previaPdf.semCurso.length > 0 && (
              <p className="rounded-md bg-destructive/5 p-2 text-xs text-destructive">Curso não encontrado no Conecta (cadastre o curso em Configurações e importe de novo): {[...new Set(previaPdf.semCurso.map((a) => a.curso))].join(', ')}</p>
            )}
            <div className="max-h-[50vh] overflow-auto rounded-md border border-border">
              <table className="w-full text-xs">
                <thead className="sticky top-0 bg-card"><tr className="text-left text-muted-foreground"><th className="p-2">Matrícula</th><th className="p-2">Nome</th><th className="p-2">Curso</th><th className="p-2">Período</th></tr></thead>
                <tbody>
                  {previaPdf.novos.map((a) => (
                    <tr key={a.matricula} className="border-t border-border"><td className="p-2 font-mono">{a.matricula}</td><td className="p-2">{a.nome}</td><td className="p-2">{nomeCurso(a.curso_id!)}</td><td className="p-2">{a.periodo ? `${a.periodo}º` : '—'}</td></tr>
                  ))}
                </tbody>
              </table>
            </div>
            <DialogFooter>
              <Button variant="ghost" onClick={() => setPreviaPdf(null)}>Cancelar</Button>
              <Button onClick={importarPdf} disabled={salvando || !previaPdf.novos.length}>{salvando ? 'Importando…' : `Importar ${previaPdf.novos.length} aluno(s)`}</Button>
            </DialogFooter>
          </DialogContent>
        </Dialog>
      )}

      {previa && (
        <Dialog open onOpenChange={(o) => !o && setPrevia(null)}>
          <DialogContent className="max-h-[90vh] max-w-3xl overflow-y-auto">
            <DialogHeader><DialogTitle>Prévia da importação</DialogTitle></DialogHeader>
            <p className="text-sm">
              {previa.filter((l) => !l.erros.length).length} válida(s) · {previa.filter((l) => l.duplicado).length} duplicada(s) ·{' '}
              {previa.filter((l) => l.erros.length && !l.duplicado).length} com erro
            </p>
            <p className="text-xs text-muted-foreground">Colunas: Matrícula, Nome, Curso, Turma (obrigatórias: matrícula, nome e curso); CPF, Data de nascimento e E-mail são opcionais.</p>
            <div className="overflow-x-auto">
              <table className="w-full text-xs">
                <thead><tr className="text-left text-muted-foreground"><th className="p-1">Linha</th><th className="p-1">Matrícula</th><th className="p-1">Nome</th><th className="p-1">CPF</th><th className="p-1">Situação</th></tr></thead>
                <tbody>
                  {previa.map((l) => (
                    <tr key={l.linha} className={l.erros.length ? 'text-destructive' : ''}>
                      <td className="p-1">{l.linha}</td><td className="p-1">{l.matricula}</td><td className="p-1">{l.nome}</td>
                      <td className="whitespace-nowrap p-1">{l.cpf ? formatarCpf(l.cpf) : '—'}</td>
                      <td className="p-1">{l.erros.join(', ') || 'ok'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <DialogFooter>
              <Button variant="ghost" onClick={() => setPrevia(null)}>Cancelar</Button>
              <Button onClick={importarPlanilha} disabled={salvando || !previa.some((l) => !l.erros.length)}>
                {salvando ? 'Importando…' : `Importar ${previa.filter((l) => !l.erros.length).length} válido(s)`}
              </Button>
            </DialogFooter>
          </DialogContent>
        </Dialog>
      )}
    </div>
  );
}
