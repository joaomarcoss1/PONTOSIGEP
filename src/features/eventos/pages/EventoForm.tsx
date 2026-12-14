import { useEffect, useRef, useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { ChevronLeft, ImagePlus, Trash2 } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { Switch } from '@/components/ui/switch';
import { Checkbox } from '@/components/ui/checkbox';
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select';
import { useToast } from '@/hooks/use-toast';
import { useAppSettings } from '@/hooks/useAppSettings';
import CentralLayout from '@/features/protocolos/layouts/CentralLayout';
import { Carregando } from '@/features/protocolos/components/Estados';
import { Secao } from '@/features/protocolos/components/Secao';
import { useCategoriasAC } from '@/features/protocolos/api/protocolos';
import { academicoDb } from '@/features/protocolos/api/db';
import { bannerUrl, enviarBanner, useEvento, useSalvarEvento } from '../api/eventos';
import { deInputLocal, paraInputLocal } from '../lib/datas';

const NENHUMA = '__nenhuma';

interface Form {
  titulo: string; resumo: string; descricao: string; local: string; inicio: string; fim: string; carga_horaria: string;
  banner_path: string | null; cursos: string[]; vagas: string; inscricao_aberta: boolean; permite_sem_inscricao: boolean;
  checkin_qr_evento: boolean; checkin_equipe: boolean; checkin_abre_min: string; checkin_fecha_min: string;
  certificado_modelo: string; ac_categoria_id: string; pago: boolean; valor: string;
}
const VAZIO: Form = {
  titulo: '', resumo: '', descricao: '', local: '', inicio: '', fim: '', carga_horaria: '0', banner_path: null, cursos: [], vagas: '',
  inscricao_aberta: true, permite_sem_inscricao: true, checkin_qr_evento: true, checkin_equipe: true,
  checkin_abre_min: '60', checkin_fecha_min: '60', certificado_modelo: 'certificado_evento', ac_categoria_id: NENHUMA, pago: false, valor: '',
};

/** Criar / editar evento, com envio do banner (arrastar e soltar ou escolher). */
export default function EventoForm() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { toast } = useToast();
  const { cursos } = useAppSettings();
  const { data: e, isLoading } = useEvento(id);
  const { data: categorias = [] } = useCategoriasAC();
  const modelos = useQuery({
    queryKey: ['modelos_certificado'],
    queryFn: async () => ((await academicoDb.from('documento_modelos').select('id, nome').eq('tipo', 'certificado').eq('ativo', true)).data ?? []) as { id: string; nome: string }[],
  });
  const salvar = useSalvarEvento();
  const [f, setF] = useState<Form>(VAZIO);
  const [enviando, setEnviando] = useState(false);
  const [arrastando, setArrastando] = useState(false);
  const input = useRef<HTMLInputElement>(null);

  useEffect(() => {
    if (!e) return;
    setF({
      titulo: e.titulo, resumo: e.resumo ?? '', descricao: e.descricao ?? '', local: e.local ?? '',
      inicio: paraInputLocal(e.inicio), fim: paraInputLocal(e.fim), carga_horaria: String(e.carga_horaria ?? 0),
      banner_path: e.banner_path, cursos: e.cursos ?? [], vagas: e.vagas ? String(e.vagas) : '',
      inscricao_aberta: e.inscricao_aberta, permite_sem_inscricao: e.permite_sem_inscricao,
      checkin_qr_evento: e.checkin_qr_evento, checkin_equipe: e.checkin_equipe,
      checkin_abre_min: String(e.checkin_abre_min), checkin_fecha_min: String(e.checkin_fecha_min),
      certificado_modelo: e.certificado_modelo, ac_categoria_id: e.ac_categoria_id ?? NENHUMA,
      pago: e.valor > 0, valor: e.valor > 0 ? String(e.valor).replace('.', ',') : '',
    });
  }, [e]);

  const set = <K extends keyof Form>(k: K, v: Form[K]) => setF((x) => ({ ...x, [k]: v }));

  async function banner(arquivo?: File) {
    if (!arquivo) return;
    setEnviando(true);
    try { set('banner_path', await enviarBanner(arquivo)); }
    catch (x) { toast({ title: (x as Error).message, variant: 'destructive' }); }
    finally { setEnviando(false); }
  }

  async function enviar(ev: React.FormEvent) {
    ev.preventDefault();
    if (!f.checkin_equipe && !f.checkin_qr_evento) return toast({ title: 'Escolha ao menos uma forma de registrar presença.', variant: 'destructive' });
    const valor = f.pago ? Number(f.valor.replace(/\./g, '').replace(',', '.')) : 0;
    if (f.pago && !(valor > 0)) return toast({ title: 'Informe o valor do ingresso (ex.: 25,00).', variant: 'destructive' });
    try {
      const r = await salvar.mutateAsync({
        id: id ?? null, titulo: f.titulo, resumo: f.resumo, descricao: f.descricao, local: f.local,
        inicio: deInputLocal(f.inicio), fim: deInputLocal(f.fim), carga_horaria: Number(f.carga_horaria || 0),
        banner_path: f.banner_path, cursos: f.cursos, vagas: f.vagas ? Number(f.vagas) : null,
        inscricao_aberta: f.inscricao_aberta, permite_sem_inscricao: f.permite_sem_inscricao,
        checkin_qr_evento: f.checkin_qr_evento, checkin_equipe: f.checkin_equipe,
        checkin_abre_min: Number(f.checkin_abre_min || 0), checkin_fecha_min: Number(f.checkin_fecha_min || 0),
        certificado_modelo: f.certificado_modelo, ac_categoria_id: f.ac_categoria_id === NENHUMA ? null : f.ac_categoria_id,
        valor,
      });
      toast({ title: id ? 'Evento atualizado' : 'Evento criado', description: id ? undefined : 'Revise e publique quando estiver pronto.' });
      navigate(`/conecta/equipe/eventos/${r.id}`);
    } catch (x) { toast({ title: (x as Error).message, variant: 'destructive' }); }
  }

  if (id && isLoading) return <CentralLayout><Carregando rows={3} /></CentralLayout>;
  const url = bannerUrl(f.banner_path);
  const alternar = (k: keyof Form, rotulo: string, ajuda: string) => (
    <label className="flex items-start justify-between gap-4 py-2">
      <span><span className="block text-sm font-medium">{rotulo}</span><span className="block text-xs text-muted-foreground">{ajuda}</span></span>
      <Switch checked={f[k] as boolean} onCheckedChange={(v) => set(k, v as never)} />
    </label>
  );

  return (
    <CentralLayout titulo={id ? 'Editar evento' : 'Novo evento'}>
      <Link to={id ? `/conecta/equipe/eventos/${id}` : '/conecta/equipe/eventos'} className="-mt-2 mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"><ChevronLeft className="h-4 w-4" /> Voltar</Link>
      <form onSubmit={enviar} className="grid grid-cols-1 gap-6 lg:grid-cols-[minmax(0,1fr)_22rem]">
        <div className="space-y-6">
          <Secao titulo="Banner">
            <div onDragOver={(x) => { x.preventDefault(); setArrastando(true); }} onDragLeave={() => setArrastando(false)}
              onDrop={(x) => { x.preventDefault(); setArrastando(false); void banner(x.dataTransfer.files[0]); }}
              className={`relative aspect-[16/9] overflow-hidden rounded-md border-2 border-dashed transition-colors ${arrastando ? 'border-[hsl(214_16%_62%)] bg-[hsl(214_16%_62%/0.06)]' : 'border-border'}`}>
              {url ? (
                <>
                  <img src={url} alt="Banner do evento" className="h-full w-full object-cover" />
                  <div className="absolute right-2 top-2 flex gap-2">
                    <Button type="button" size="sm" variant="secondary" className="rounded-md" onClick={() => input.current?.click()}><ImagePlus className="h-4 w-4" /> Trocar</Button>
                    <Button type="button" size="sm" variant="secondary" className="rounded-md" onClick={() => set('banner_path', null)} aria-label="Remover banner"><Trash2 className="h-4 w-4" /></Button>
                  </div>
                </>
              ) : (
                <button type="button" onClick={() => input.current?.click()} className="flex h-full w-full flex-col items-center justify-center gap-2 text-sm text-muted-foreground hover:text-foreground">
                  <ImagePlus className="h-8 w-8" />
                  {enviando ? 'Enviando…' : 'Arraste a imagem ou clique para escolher'}
                  <span className="text-xs">JPG, PNG ou WebP · até 5 MB · ideal 1600×900 (16:9)</span>
                </button>
              )}
              <input ref={input} type="file" accept="image/jpeg,image/png,image/webp" className="hidden" onChange={(x) => void banner(x.target.files?.[0])} />
            </div>
          </Secao>
          <Secao titulo="Informações">
            <div className="grid gap-4">
              <div className="space-y-1.5"><Label htmlFor="ev-t">Título *</Label><Input id="ev-t" className="inst-field" value={f.titulo} onChange={(x) => set('titulo', x.target.value)} required maxLength={160} /></div>
              <div className="space-y-1.5"><Label htmlFor="ev-r">Chamada curta</Label><Input id="ev-r" className="inst-field" value={f.resumo} onChange={(x) => set('resumo', x.target.value)} maxLength={180} placeholder="Aparece no cartão e no aviso aos alunos" /></div>
              <div className="space-y-1.5"><Label htmlFor="ev-d">Descrição</Label><Textarea id="ev-d" rows={6} className="rounded-md" value={f.descricao} onChange={(x) => set('descricao', x.target.value)} placeholder="Programação, palestrantes, orientações…" /></div>
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
                <div className="space-y-1.5"><Label htmlFor="ev-i">Início *</Label><Input id="ev-i" type="datetime-local" className="inst-field" value={f.inicio} onChange={(x) => set('inicio', x.target.value)} required /></div>
                <div className="space-y-1.5"><Label htmlFor="ev-f">Término *</Label><Input id="ev-f" type="datetime-local" className="inst-field" value={f.fim} onChange={(x) => set('fim', x.target.value)} required /></div>
                <div className="space-y-1.5"><Label htmlFor="ev-l">Local</Label><Input id="ev-l" className="inst-field" value={f.local} onChange={(x) => set('local', x.target.value)} placeholder="Auditório, sala, link…" /></div>
                <div className="space-y-1.5"><Label htmlFor="ev-c">Carga horária (h)</Label><Input id="ev-c" type="number" min={0} step="0.5" className="inst-field" value={f.carga_horaria} onChange={(x) => set('carga_horaria', x.target.value)} /></div>
              </div>
            </div>
          </Secao>
        </div>

        <div className="space-y-6">
          <Secao titulo="Público e inscrição">
            <p className="mb-2 text-sm font-medium">Cursos</p>
            <div className="mb-3 space-y-2">
              {cursos.map((c) => (
                <label key={c.id} className="flex items-center gap-2 text-sm">
                  <Checkbox checked={f.cursos.includes(c.id)} onCheckedChange={(v) => set('cursos', v ? [...f.cursos, c.id] : f.cursos.filter((x) => x !== c.id))} /> {c.nome}
                </label>
              ))}
              <p className="text-xs text-muted-foreground">{f.cursos.length ? '' : 'Nenhum marcado = aberto a todos os cursos.'}</p>
            </div>
            <div className="mb-2 space-y-1.5"><Label htmlFor="ev-v">Vagas</Label><Input id="ev-v" type="number" min={1} className="inst-field" value={f.vagas} onChange={(x) => set('vagas', x.target.value)} placeholder="Sem limite" /></div>
            <div className="divide-y divide-border">
              {alternar('inscricao_aberta', 'Inscrições abertas', 'Alunos se inscrevem pelo Conecta.')}
              {!f.pago && alternar('permite_sem_inscricao', 'Aceitar presença sem inscrição', 'Quem chegar sem inscrição entra na lista ao registrar presença.')}
              {alternar('pago', 'Evento pago', 'O aluno paga por Pix e envia o comprovante; a presença só vale com o pagamento confirmado.')}
            </div>
            {f.pago && (
              <div className="mt-2 space-y-1.5">
                <Label htmlFor="ev-valor">Valor do ingresso (R$)</Label>
                <Input id="ev-valor" inputMode="decimal" className="inst-field" placeholder="25,00" value={f.valor}
                  onChange={(x) => set('valor', x.target.value.replace(/[^\d,.]/g, ''))} />
                <p className="text-xs text-muted-foreground">O QR e o código Pix já saem com este valor. A conta de recebimento fica em Admin › Pagamentos (Pix).</p>
              </div>
            )}
          </Secao>
          <Secao titulo="Presença">
            <div className="divide-y divide-border">
              {alternar('checkin_equipe', 'Equipe lê o QR do aluno', 'Na entrada, com o celular da equipe (página Chamada).')}
              {alternar('checkin_qr_evento', 'QR rotativo no telão', 'O aluno lê o QR projetado; o código muda a cada 30 s.')}
            </div>
            <div className="mt-3 grid grid-cols-2 gap-3">
              <div className="space-y-1.5"><Label htmlFor="ev-a" className="text-xs">Abre (min antes)</Label><Input id="ev-a" type="number" min={0} className="inst-field" value={f.checkin_abre_min} onChange={(x) => set('checkin_abre_min', x.target.value)} /></div>
              <div className="space-y-1.5"><Label htmlFor="ev-fe" className="text-xs">Fecha (min depois)</Label><Input id="ev-fe" type="number" min={0} className="inst-field" value={f.checkin_fecha_min} onChange={(x) => set('checkin_fecha_min', x.target.value)} /></div>
            </div>
          </Secao>
          <Secao titulo="Certificado">
            <div className="space-y-3">
              <div className="space-y-1.5"><Label>Modelo</Label>
                <Select value={f.certificado_modelo} onValueChange={(v) => set('certificado_modelo', v)}>
                  <SelectTrigger className="h-11 rounded-md"><SelectValue /></SelectTrigger>
                  <SelectContent>{(modelos.data ?? [{ id: 'certificado_evento', nome: 'Certificado de participação' }]).map((m) => <SelectItem key={m.id} value={m.id}>{m.nome}</SelectItem>)}</SelectContent>
                </Select>
              </div>
              <div className="space-y-1.5"><Label>Lançar como atividade complementar</Label>
                <Select value={f.ac_categoria_id} onValueChange={(v) => set('ac_categoria_id', v)}>
                  <SelectTrigger className="h-11 rounded-md"><SelectValue /></SelectTrigger>
                  <SelectContent><SelectItem value={NENHUMA}>Não lançar</SelectItem>{categorias.filter((c) => c.ativo).map((c) => <SelectItem key={c.id} value={c.id}>{c.nome}</SelectItem>)}</SelectContent>
                </Select>
                <p className="text-xs text-muted-foreground">As horas entram no extrato do aluno ao emitir o certificado, respeitando o limite da categoria.</p>
              </div>
            </div>
          </Secao>
          <Button type="submit" className="h-11 w-full rounded-md" disabled={salvar.isPending || enviando}>{salvar.isPending ? 'Salvando…' : id ? 'Salvar alterações' : 'Criar evento'}</Button>
        </div>
      </form>
    </CentralLayout>
  );
}
