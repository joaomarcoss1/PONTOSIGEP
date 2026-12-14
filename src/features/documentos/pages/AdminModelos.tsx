import { useEffect, useMemo, useRef, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowDown, ArrowUp, Eye, Plus, Save, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Switch } from '@/components/ui/switch';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useToast } from '@/hooks/use-toast';
import { cn } from '@/lib/utils';
import { academicoDb, rpc } from '@/features/protocolos/api/db';
import { Carregando, Erro } from '@/features/protocolos/components/Estados';
import { Secao } from '@/features/protocolos/components/Secao';
import { previaModelo } from '../api/documentos';
import { CAMPOS_MODELO, type AssinaturaRender, type LayoutModelo, type SnapshotDocumento } from '../lib/renderPdf';
import { VisualizadorPdf } from '../components/VisualizadorPdf';

interface Signatario { ordem: number; papel: string; cargo: string; nome?: string; user_id?: string }
interface Modelo { id: string; nome: string; tipo: string; descricao: string | null; ativo: boolean; layout: LayoutModelo | Record<string, never>; signatarios: Signatario[]; atualizado_em: string | null }

const PAPEIS: [string, string][] = [
  ['aluno', 'Aluno (aceite eletrônico)'], ['decisor', 'Quem decidiu o protocolo'], ['coordenador', 'Coordenação do curso'],
  ['secretaria', 'Secretaria Acadêmica'], ['diretor', 'Direção'], ['usuario', 'Pessoa específica'], ['institucional', 'Assinatura institucional (automática)'],
];

const AMOSTRA: SnapshotDocumento = {
  modelo: 'previa', modelo_nome: 'Prévia', titulo: 'Prévia', emitido_em: '2026-11-09T10:00:00',
  aluno: { nome: 'Maria Silva de Oliveira', matricula: '2026001', curso_nome: 'Pedagogia', turma: 'PED 7º Período', cpf: '52998224725' },
  protocolo: { numero: '2026.000123', tipo_id: 'segunda_chamada', tipo_nome: 'Segunda chamada de avaliação', aberto_em: '2026-11-03T19:40:00', status: 'concluido', decisao: 'deferido', parecer_final: 'Pedido cabível e tempestivo.',
    dados: { avaliacao: 'AV1', data_avaliacao: '2026-11-03', agendamento: { data_prova: '2026-11-20', horario: '19h', local: 'Sala 12' }, linha_pesquisa: 'Educação inclusiva', data_defesa: '2026-12-01', banca: 'Profa. A, Prof. B' } },
  disciplina: 'Didática', professor: 'Prof. Ana Lima', tcc: { titulo: 'Leitura e inclusão', orientador: 'Prof. João', nota_final: 9.5 },
  evento: { titulo: 'Semana Acadêmica de Pedagogia', data: '20/11/2026', local_frase: ', em Auditório Central', carga_horaria: '4' },
  texto: 'Declaramos, para os devidos fins, que a aluna está regularmente matriculada.',
  horas: [], total_horas: 0,
};

/** Admin: textos e signatários dos documentos emitidos automaticamente (protocolos e certificados). */
export default function AdminModelos() {
  const { toast } = useToast();
  const qc = useQueryClient();
  const modelos = useQuery({
    queryKey: ['documento_modelos'],
    queryFn: async () => {
      const { data, error } = await academicoDb.from('documento_modelos').select('*').order('tipo').order('nome');
      if (error) throw new Error(error.message);
      return data as Modelo[];
    },
  });
  const pessoas = useQuery({ queryKey: ['equipe_signatarios'], queryFn: () => rpc<{ user_id: string; nome: string; email: string }[]>('equipe_signatarios') });
  const [selId, setSelId] = useState<string | null>(null);
  const [m, setM] = useState<Modelo | null>(null);
  const [foco, setFoco] = useState(0);
  const [salvando, setSalvando] = useState(false);
  const [previa, setPrevia] = useState<Blob | null>(null);
  const refs = useRef<(HTMLTextAreaElement | null)[]>([]);

  useEffect(() => { if (!selId && modelos.data?.length) setSelId(modelos.data[0].id); }, [modelos.data, selId]);
  useEffect(() => {
    const x = modelos.data?.find((d) => d.id === selId);
    if (x) setM({ ...x, layout: { titulo: (x.layout as LayoutModelo).titulo ?? x.nome, orientacao: (x.layout as LayoutModelo).orientacao ?? 'retrato', paragrafos: (x.layout as LayoutModelo).paragrafos?.length ? (x.layout as LayoutModelo).paragrafos : [''] }, signatarios: [...x.signatarios].sort((a, b) => a.ordem - b.ordem) });
  }, [selId, modelos.data]);

  const layout = m?.layout as LayoutModelo | undefined;
  const setLayout = (p: Partial<LayoutModelo>) => setM((x) => (x ? { ...x, layout: { ...(x.layout as LayoutModelo), ...p } } : x));
  const setSig = (i: number, p: Partial<Signatario>) => setM((x) => (x ? { ...x, signatarios: x.signatarios.map((s, j) => (j === i ? { ...s, ...p } : s)) } : x));
  const moverSig = (i: number, d: -1 | 1) => setM((x) => {
    if (!x) return x;
    const l = [...x.signatarios];
    const j = i + d;
    if (j < 0 || j >= l.length) return x;
    [l[i], l[j]] = [l[j], l[i]];
    return { ...x, signatarios: l };
  });

  function inserirCampo(campo: string) {
    if (!layout) return;
    const t = refs.current[foco];
    const atual = layout.paragrafos[foco] ?? '';
    const pos = t?.selectionStart ?? atual.length;
    const novo = `${atual.slice(0, pos)}{{${campo.replace('<campo>', 'avaliacao')}}}${atual.slice(pos)}`;
    setLayout({ paragrafos: layout.paragrafos.map((p, i) => (i === foco ? novo : p)) });
    requestAnimationFrame(() => t?.focus());
  }

  const assinaturasPrevia = useMemo<AssinaturaRender[]>(() => (m?.signatarios ?? []).map((s, i) => ({
    ordem: i + 1, papel: s.papel, cargo: s.cargo,
    nome_signatario: s.papel === 'institucional' ? s.nome ?? '' : s.papel === 'usuario' ? pessoas.data?.find((p) => p.user_id === s.user_id)?.nome ?? null : null,
    status: s.papel === 'institucional' ? 'assinado' : 'pendente', assinado_em: s.papel === 'institucional' ? '2026-11-09T10:00:00' : null,
  })), [m?.signatarios, pessoas.data]);

  async function verPrevia() {
    if (!m || !layout) return;
    setPrevia(await previaModelo({ ...AMOSTRA, modelo: m.id, modelo_nome: m.nome, titulo: m.nome, layout }, assinaturasPrevia));
  }

  async function salvar() {
    if (!m || !layout) return;
    setSalvando(true);
    try {
      await rpc('documento_modelo_salvar', {
        p_id: m.id, p_nome: m.nome, p_ativo: m.ativo,
        p_layout: { ...layout, paragrafos: layout.paragrafos.map((p) => p.trim()).filter(Boolean) },
        p_signatarios: m.signatarios.map((s, i) => ({ ordem: i + 1, papel: s.papel, cargo: s.cargo.trim(), ...(s.papel === 'institucional' ? { nome: (s.nome ?? '').trim() } : {}), ...(s.papel === 'usuario' ? { user_id: s.user_id } : {}) })),
      });
      await qc.invalidateQueries({ queryKey: ['documento_modelos'] });
      toast({ title: 'Modelo salvo', description: 'Vale para os próximos documentos. Os já emitidos não mudam.' });
    } catch (x) { toast({ title: 'Não foi possível salvar', description: (x as Error).message, variant: 'destructive' }); }
    finally { setSalvando(false); }
  }

  if (modelos.isLoading) return <Carregando />;
  if (modelos.error) return <Erro erro={modelos.error} />;

  return (
    <div className="grid grid-cols-1 gap-6 lg:grid-cols-[16rem_minmax(0,1fr)]">
      <nav aria-label="Modelos" className="space-y-1 lg:sticky lg:top-20 lg:self-start">
        <p className="inst-kicker mb-2 px-2">Modelos</p>
        {modelos.data?.map((d) => (
          <button key={d.id} type="button" onClick={() => setSelId(d.id)}
            className={cn('w-full rounded-md px-3 py-2 text-left text-sm transition-colors', d.id === selId ? 'bg-[hsl(var(--inst-verde))] text-white' : 'hover:bg-muted', !d.ativo && 'opacity-60')}>
            <span className="block font-medium">{d.nome}</span>
            <span className={cn('block text-xs', d.id === selId ? 'text-white/70' : 'text-muted-foreground')}>{d.tipo === 'certificado' ? 'Certificado' : d.tipo === 'protocolo' ? 'Protocolo' : 'Avulso'}{d.ativo ? '' : ' · desativado'}</span>
          </button>
        ))}
      </nav>

      {m && layout && (
        <div className="space-y-6">
          {m.descricao && <p className="text-sm text-muted-foreground">{m.descricao}</p>}
          <Secao titulo="Documento" acao={<label className="flex items-center gap-2 text-sm">Ativo <Switch checked={m.ativo} onCheckedChange={(v) => setM({ ...m, ativo: v })} /></label>}>
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-[1fr_1fr_10rem]">
              <div className="space-y-1.5"><Label>Nome interno</Label><Input className="inst-field" value={m.nome} onChange={(x) => setM({ ...m, nome: x.target.value })} /></div>
              <div className="space-y-1.5"><Label>Título no documento</Label><Input className="inst-field" value={layout.titulo ?? ''} onChange={(x) => setLayout({ titulo: x.target.value })} /></div>
              <div className="space-y-1.5"><Label>Orientação</Label>
                <Select value={layout.orientacao ?? 'retrato'} onValueChange={(v) => setLayout({ orientacao: v as 'retrato' | 'paisagem' })}>
                  <SelectTrigger className="h-11 rounded-md"><SelectValue /></SelectTrigger>
                  <SelectContent><SelectItem value="retrato">Retrato (A4)</SelectItem><SelectItem value="paisagem">Paisagem (certificado)</SelectItem></SelectContent>
                </Select>
              </div>
            </div>
          </Secao>

          <Secao titulo="Texto">
            <div className="space-y-3">
              {layout.paragrafos.map((p, i) => (
                <div key={i} className="flex gap-2">
                  <Textarea ref={(el) => { refs.current[i] = el; }} rows={3} value={p} onFocus={() => setFoco(i)} className="rounded-md"
                    onChange={(x) => setLayout({ paragrafos: layout.paragrafos.map((q, j) => (j === i ? x.target.value : q)) })} aria-label={`Parágrafo ${i + 1}`} />
                  <Button type="button" variant="ghost" size="icon" aria-label="Remover parágrafo" disabled={layout.paragrafos.length === 1}
                    onClick={() => setLayout({ paragrafos: layout.paragrafos.filter((_q, j) => j !== i) })}><Trash2 className="h-4 w-4" /></Button>
                </div>
              ))}
              <Button type="button" variant="outline" size="sm" className="rounded-md" onClick={() => setLayout({ paragrafos: [...layout.paragrafos, ''] })}><Plus className="h-4 w-4" /> Parágrafo</Button>
              <div className="border-t border-border pt-3">
                <p className="mb-2 text-xs text-muted-foreground">Clique para inserir um campo no parágrafo selecionado:</p>
                <div className="flex flex-wrap gap-1.5">
                  {CAMPOS_MODELO.map(([c, d]) => (
                    <button key={c} type="button" title={d} onClick={() => inserirCampo(c)}
                      className="rounded-sm border border-border bg-muted/50 px-2 py-1 font-mono text-[11px] transition-colors hover:border-[hsl(var(--inst-verde)/0.5)] hover:bg-[hsl(var(--inst-verde)/0.08)]">{`{{${c}}}`}</button>
                  ))}
                </div>
              </div>
            </div>
          </Secao>

          <Secao titulo="Assinaturas (na ordem)">
            <div className="space-y-3">
              {m.signatarios.map((s, i) => (
                <div key={i} className="grid grid-cols-1 gap-2 rounded-md border border-border p-3 sm:grid-cols-[2rem_1fr_1fr_auto] sm:items-end">
                  <span className="font-['Source_Serif_4',Georgia,serif] text-2xl font-semibold text-muted-foreground">{i + 1}</span>
                  <div className="space-y-1.5"><Label className="text-xs">Quem assina</Label>
                    <Select value={s.papel} onValueChange={(v) => setSig(i, { papel: v })}>
                      <SelectTrigger className="h-10 rounded-md"><SelectValue /></SelectTrigger>
                      <SelectContent>{PAPEIS.map(([v, r]) => <SelectItem key={v} value={v}>{r}</SelectItem>)}</SelectContent>
                    </Select>
                  </div>
                  <div className="space-y-1.5"><Label className="text-xs">Cargo exibido</Label><Input className="inst-field h-10" value={s.cargo} onChange={(x) => setSig(i, { cargo: x.target.value })} /></div>
                  <div className="flex gap-1">
                    <Button type="button" variant="ghost" size="icon" aria-label="Subir" onClick={() => moverSig(i, -1)} disabled={i === 0}><ArrowUp className="h-4 w-4" /></Button>
                    <Button type="button" variant="ghost" size="icon" aria-label="Descer" onClick={() => moverSig(i, 1)} disabled={i === m.signatarios.length - 1}><ArrowDown className="h-4 w-4" /></Button>
                    <Button type="button" variant="ghost" size="icon" aria-label="Remover" disabled={m.signatarios.length === 1} onClick={() => setM({ ...m, signatarios: m.signatarios.filter((_x, j) => j !== i) })}><Trash2 className="h-4 w-4" /></Button>
                  </div>
                  {s.papel === 'institucional' && (
                    <div className="space-y-1.5 sm:col-span-3 sm:col-start-2"><Label className="text-xs">Nome na assinatura (ex.: Profa. Maria Souza — Diretora Acadêmica)</Label>
                      <Input className="inst-field h-10" value={s.nome ?? ''} onChange={(x) => setSig(i, { nome: x.target.value })} />
                      <p className="text-xs text-muted-foreground">Assinada automaticamente na emissão, em nome da instituição. Use para certificados de eventos.</p>
                    </div>
                  )}
                  {s.papel === 'usuario' && (
                    <div className="space-y-1.5 sm:col-span-3 sm:col-start-2"><Label className="text-xs">Pessoa</Label>
                      <Select value={s.user_id ?? ''} onValueChange={(v) => setSig(i, { user_id: v })}>
                        <SelectTrigger className="h-10 rounded-md"><SelectValue placeholder="Escolha quem assina" /></SelectTrigger>
                        <SelectContent>{(pessoas.data ?? []).map((p) => <SelectItem key={p.user_id} value={p.user_id}>{p.nome} · {p.email}</SelectItem>)}</SelectContent>
                      </Select>
                    </div>
                  )}
                </div>
              ))}
              <Button type="button" variant="outline" size="sm" className="rounded-md" onClick={() => setM({ ...m, signatarios: [...m.signatarios, { ordem: m.signatarios.length + 1, papel: 'secretaria', cargo: 'Secretaria Acadêmica' }] })}><Plus className="h-4 w-4" /> Signatário</Button>
              <p className="text-xs text-muted-foreground">Quem assina pessoalmente confirma a senha (assinatura eletrônica avançada, Lei 14.063/2020). Cada um é avisado por e-mail quando chega a sua vez.</p>
            </div>
          </Secao>

          <div className="sticky bottom-3 z-10 flex flex-wrap justify-end gap-2 rounded-md border border-border bg-card/95 p-3 shadow-lg backdrop-blur">
            <Button type="button" variant="outline" className="rounded-md" onClick={() => void verPrevia()}><Eye className="h-4 w-4" /> Prévia com dados de exemplo</Button>
            <Button type="button" className="rounded-md" onClick={() => void salvar()} disabled={salvando}><Save className="h-4 w-4" /> {salvando ? 'Salvando…' : 'Salvar modelo'}</Button>
          </div>
        </div>
      )}
      {previa && <VisualizadorPdf blob={previa} titulo={`Prévia — ${m?.nome ?? ''}`} onClose={() => setPrevia(null)} />}
    </div>
  );
}
