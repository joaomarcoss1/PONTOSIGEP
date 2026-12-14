import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { Award, Ban, CheckCircle2, ChevronLeft, ClipboardList, Copy, Flag, Monitor, Pencil, Send } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Checkbox } from '@/components/ui/checkbox';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { useToast } from '@/hooks/use-toast';
import { useConfirm } from '@/hooks/useConfirm';
import CentralLayout from '@/features/protocolos/layouts/CentralLayout';
import { Carregando, Erro } from '@/features/protocolos/components/Estados';
import { Campos, Secao } from '@/features/protocolos/components/Secao';
import { useContagem } from '@/features/protocolos/components/identidade/useContagem';
import { brl, useLiberarCertificados, useEvento, useStatusEvento } from '../api/eventos';
import { PagamentosEquipe } from '../components/PagamentosEquipe';
import { CapaEvento } from '../components/CapaEvento';
import { periodo } from '../lib/datas';

const ROTULO = { rascunho: 'Rascunho', publicado: 'Publicado', encerrado: 'Encerrado', cancelado: 'Cancelado' } as const;

function Indicador({ rotulo, valor, texto }: { rotulo: string; valor: number; texto?: string }) {
  const v = useContagem(valor);
  return (
    <div className="px-4 py-4 sm:px-5"><dt className="inst-kicker">{rotulo}</dt>
      <dd className={texto ? 'mt-2 text-lg font-medium text-muted-foreground' : "mt-1 font-['Source_Serif_4',Georgia,serif] text-3xl font-semibold tabular-nums"}>{texto ?? v}</dd>
    </div>
  );
}

/** Gestão de um evento pela equipe: publicar, chamada, telão, certificados. */
export default function EventoEquipe() {
  const { id } = useParams();
  const { data: e, isLoading, error } = useEvento(id);
  const status = useStatusEvento();
  const liberar = useLiberarCertificados();
  const { toast } = useToast();
  const { confirm, ConfirmDialog } = useConfirm();
  const [publicar, setPublicar] = useState(false);
  const [avisar, setAvisar] = useState(true);
  const falha = (x: unknown) => toast({ title: (x as Error).message, variant: 'destructive' });
  const linkAluno = `${window.location.origin}/conecta/eventos/${id}`;

  return (
    <CentralLayout>
      {ConfirmDialog}
      <Link to="/conecta/equipe/eventos" className="mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"><ChevronLeft className="h-4 w-4" /> Eventos</Link>
      {isLoading ? <Carregando rows={3} /> : error || !e ? <Erro erro={error} /> : (
        <div className="space-y-6">
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-[22rem_minmax(0,1fr)]">
            <div className="overflow-hidden rounded-md border border-border"><CapaEvento banner={e.banner_path} inicio={e.inicio} titulo={e.titulo} /></div>
            <div className="min-w-0">
              <p className="inst-kicker">{ROTULO[e.status]}{e.certificados_liberados_em ? ' · certificados liberados' : ''}</p>
              <h1 className="inst-title mt-1 text-[28px] leading-tight">{e.titulo}</h1>
              <p className="mt-1 text-sm text-muted-foreground">{periodo(e.inicio, e.fim)}{e.local ? ` · ${e.local}` : ''}</p>
              <div className="mt-4 flex flex-wrap gap-2">
                {e.pode_editar && <Button asChild variant="outline" size="sm" className="rounded-md"><Link to={`/conecta/equipe/eventos/${e.id}/editar`}><Pencil className="h-4 w-4" /> Editar</Link></Button>}
                {e.pode_editar && e.status === 'rascunho' && <Button size="sm" className="rounded-md" onClick={() => setPublicar(true)}><Send className="h-4 w-4" /> Publicar</Button>}
                {e.status === 'publicado' && <Button asChild size="sm" className="rounded-md"><Link to={`/conecta/equipe/eventos/${e.id}/chamada`}><ClipboardList className="h-4 w-4" /> Chamada</Link></Button>}
                {e.status === 'publicado' && e.checkin_qr_evento && <Button asChild variant="outline" size="sm" className="rounded-md"><Link to={`/conecta/equipe/eventos/${e.id}/telao`} target="_blank"><Monitor className="h-4 w-4" /> Abrir telão</Link></Button>}
                {e.pode_editar && ['publicado', 'encerrado'].includes(e.status) && !e.certificados_liberados_em && (
                  <Button variant="outline" size="sm" className="rounded-md" disabled={liberar.isPending || new Date(e.inicio) > new Date()}
                    onClick={async () => { if (await confirm(`Os ${e.presentes} presentes poderão baixar o certificado assinado e serão avisados.`, { title: 'Liberar certificados?', confirmLabel: 'Liberar' })) liberar.mutate(e.id, { onSuccess: () => toast({ title: 'Certificados liberados' }), onError: falha }); }}>
                    <Award className="h-4 w-4" /> Liberar certificados
                  </Button>
                )}
                {e.pode_editar && e.status === 'publicado' && new Date(e.fim) < new Date() && (
                  <Button variant="ghost" size="sm" className="rounded-md" onClick={() => status.mutate({ id: e.id, status: 'encerrado' }, { onError: falha })}><Flag className="h-4 w-4" /> Encerrar</Button>
                )}
                {e.pode_editar && ['rascunho', 'publicado'].includes(e.status) && (
                  <Button variant="ghost" size="sm" className="rounded-md text-destructive hover:text-destructive"
                    onClick={async () => { if (await confirm('Os inscritos serão avisados do cancelamento.', { title: 'Cancelar evento?', confirmLabel: 'Cancelar evento', danger: true })) status.mutate({ id: e.id, status: 'cancelado' }, { onError: falha }); }}>
                    <Ban className="h-4 w-4" /> Cancelar
                  </Button>
                )}
              </div>
            </div>
          </div>

          <dl className="grid grid-cols-2 divide-border overflow-hidden rounded-md border border-border bg-card sm:grid-cols-4 sm:divide-x">
            <Indicador rotulo="Inscritos" valor={e.inscritos} />
            <Indicador rotulo="Presentes" valor={e.presentes} />
            <Indicador rotulo="Vagas" valor={e.vagas ?? 0} texto={e.vagas ? undefined : 'Sem limite'} />
            <Indicador rotulo="Carga horária" valor={Number(e.carga_horaria)} />
          </dl>

          {e.valor > 0 && e.status !== 'rascunho' && <PagamentosEquipe e={e} />}

          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Secao titulo="Configuração">
              <Campos itens={[
                ['Ingresso', e.valor > 0 ? `${brl(e.valor)} (Pix + comprovante)` : 'Gratuito'],
                ['Inscrições', e.inscricao_aberta ? 'Abertas' : 'Fechadas'],
                ['Sem inscrição', e.permite_sem_inscricao ? 'Aceita na presença' : 'Não aceita'],
                ['Presença', [e.checkin_equipe && 'QR do aluno', e.checkin_qr_evento && 'QR do telão'].filter(Boolean).join(' + ')],
                ['Janela', `${e.checkin_abre_min} min antes até ${e.checkin_fecha_min} min depois`],
                ['Cursos', e.cursos.length ? e.cursos.join(', ').toUpperCase() : 'Todos'],
                ['Horas complementares', e.ac_categoria_id ? `Sim (${e.ac_categoria_id})` : 'Não'],
              ]} />
            </Secao>
            <Secao titulo="Link para os alunos">
              <p className="mb-3 text-sm text-muted-foreground">Compartilhe no grupo da turma; o evento também aparece no SIGEP Conecta para os cursos selecionados.</p>
              <div className="flex gap-2">
                <code className="min-w-0 flex-1 truncate rounded-md border border-border bg-muted/50 px-3 py-2 text-xs">{linkAluno}</code>
                <Button variant="outline" size="sm" className="rounded-md" onClick={async () => { await navigator.clipboard.writeText(linkAluno); toast({ title: 'Link copiado' }); }}><Copy className="h-4 w-4" /></Button>
              </div>
              {e.status === 'publicado' && <p className="mt-3 flex items-center gap-1.5 text-xs text-muted-foreground"><CheckCircle2 className="h-3.5 w-3.5 text-[hsl(var(--inst-verde))]" /> Publicado e visível para os alunos.</p>}
            </Secao>
          </div>

          <Dialog open={publicar} onOpenChange={setPublicar}>
            <DialogContent className="max-w-md rounded-md">
              <DialogHeader><DialogTitle>Publicar evento</DialogTitle><DialogDescription>O evento passa a aparecer no SIGEP Conecta para {e.cursos.length ? 'os cursos selecionados' : 'todos os cursos'}.</DialogDescription></DialogHeader>
              <label className="flex items-start gap-2 text-sm"><Checkbox checked={avisar} onCheckedChange={(v) => setAvisar(!!v)} className="mt-0.5" /> Avisar os alunos agora (no app e por e-mail)</label>
              <DialogFooter>
                <Button variant="ghost" className="rounded-md" onClick={() => setPublicar(false)}>Cancelar</Button>
                <Button className="rounded-md" disabled={status.isPending} onClick={() => status.mutate({ id: e.id, status: 'publicado', avisar }, { onSuccess: () => { setPublicar(false); toast({ title: 'Evento publicado' }); }, onError: falha })}>Publicar</Button>
              </DialogFooter>
            </DialogContent>
          </Dialog>
        </div>
      )}
    </CentralLayout>
  );
}
