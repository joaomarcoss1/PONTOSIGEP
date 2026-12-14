import { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { motion } from 'framer-motion';
import { Award, CalendarPlus, ChevronLeft, Clock, Download, Eye, MapPin, QrCode, ScanLine, Share2, Ticket, Timer, Users } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { useToast } from '@/hooks/use-toast';
import CentralLayout, { EASE } from '@/features/protocolos/layouts/CentralLayout';
import { Carregando, Erro } from '@/features/protocolos/components/Estados';
import Selo from '@/features/protocolos/components/identidade/Selo';
import { baixarBlob, obterPdf } from '@/features/documentos/api/documentos';
import { VisualizadorPdf } from '@/features/documentos/components/VisualizadorPdf';
import { brl, useCancelarInscricao, useCheckinQr, useEmitirCertificado, useEvento, useInscrever } from '../api/eventos';
import { PagamentoEvento } from '../components/PagamentoEvento';
import { CapaEvento } from '../components/CapaEvento';
import { LeitorQr } from '../components/LeitorQr';
import { hora, periodo } from '../lib/datas';
import { lerUrlPresenca } from '../lib/qrDinamico';

function linkAgenda(e: { titulo: string; inicio: string; fim: string; local: string | null }) {
  const f = (iso: string) => new Date(iso).toISOString().replace(/[-:]/g, '').replace(/\.\d{3}/, '');
  return `https://calendar.google.com/calendar/render?action=TEMPLATE&text=${encodeURIComponent(e.titulo)}&dates=${f(e.inicio)}/${f(e.fim)}&location=${encodeURIComponent(e.local ?? '')}`;
}

/** Página do evento para o aluno: inscrição, presença (QR pessoal ou do telão) e certificado. */
export default function EventoAluno() {
  const { id } = useParams();
  const { data: e, isLoading, error } = useEvento(id);
  const inscrever = useInscrever();
  const cancelar = useCancelarInscricao();
  const checkin = useCheckinQr();
  const emitir = useEmitirCertificado();
  const { toast } = useToast();
  const [lendo, setLendo] = useState(false);
  const [pdf, setPdf] = useState<{ blob: Blob; nome: string } | null>(null);
  const [baixando, setBaixando] = useState(false);

  const falha = (x: unknown) => toast({ title: (x as Error).message, variant: 'destructive' });

  async function certificado(acao: 'ver' | 'baixar') {
    if (!e) return;
    setBaixando(true);
    try {
      const r = await emitir.mutateAsync(e.id);
      if (r.novo && r.horas_lancadas) toast({ title: 'Certificado emitido', description: `${r.horas_lancadas} h lançadas nas suas atividades complementares.` });
      const arq = await obterPdf(r.documento_id);
      if (acao === 'baixar') baixarBlob(arq.blob, `Certificado - ${e.titulo}.pdf`); else setPdf(arq);
    } catch (x) { falha(x); } finally { setBaixando(false); }
  }

  function leitura(texto: string) {
    const r = lerUrlPresenca(texto);
    if (!r || r.eventoId !== id) { toast({ title: 'Este QR não é o deste evento.', variant: 'destructive' }); return; }
    setLendo(false);
    checkin.mutate({ id: r.eventoId, codigo: r.codigo }, {
      onSuccess: (res) => toast({ title: res.mensagem }),
      onError: falha,
    });
  }

  async function compartilhar() {
    const url = window.location.href;
    if (navigator.share) { try { await navigator.share({ title: e?.titulo, url }); } catch { /* cancelado */ } }
    else { await navigator.clipboard.writeText(url); toast({ title: 'Link copiado' }); }
  }

  return (
    <CentralLayout>
      <Link to="/conecta/eventos" className="mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"><ChevronLeft className="h-4 w-4" /> Eventos</Link>
      {isLoading ? <Carregando rows={3} /> : error || !e ? <Erro erro={error} /> : (() => {
        const inscrito = e.minha?.status === 'inscrito';
        const presente = !!e.minha?.presente;
        const encerrado = new Date(e.fim).getTime() < Date.now();
        const lotado = e.vagas !== null && e.inscritos >= e.vagas && !inscrito;
        const pago = e.valor > 0;
        const liberado = !pago || e.minha?.pagamento_status === 'aprovado';
        return (
          <div className="grid grid-cols-1 gap-8 lg:grid-cols-[minmax(0,1fr)_22rem]">
            <div className="min-w-0 space-y-6">
              <motion.div initial={{ opacity: 0, scale: 0.985 }} animate={{ opacity: 1, scale: 1 }} transition={{ duration: 0.6, ease: EASE }} className="overflow-hidden rounded-md border border-border">
                <CapaEvento banner={e.banner_path} inicio={e.inicio} titulo={e.titulo} />
              </motion.div>
              <div>
                {e.status === 'cancelado' && <p className="mb-3 rounded-md border border-destructive/40 bg-destructive/5 px-3 py-2 text-sm font-medium text-destructive">Este evento foi cancelado.</p>}
                <h1 className="inst-title text-[28px] leading-tight sm:text-[34px]">{e.titulo}</h1>
                {e.resumo && <p className="mt-2 text-lg text-muted-foreground">{e.resumo}</p>}
                <motion.span aria-hidden="true" className="mt-4 block h-0.5 w-12 origin-left bg-[hsl(214_16%_64%)]" initial={{ scaleX: 0 }} animate={{ scaleX: 1 }} transition={{ duration: 0.7, delay: 0.2, ease: EASE }} />
              </div>
              <dl className="grid grid-cols-1 gap-4 text-sm sm:grid-cols-2">
                <div className="flex gap-3"><Clock className="mt-0.5 h-4 w-4 shrink-0 text-[hsl(var(--inst-verde))] dark:text-primary" /><div><dt className="inst-kicker">Quando</dt><dd className="mt-1">{periodo(e.inicio, e.fim)}</dd></div></div>
                {e.local && <div className="flex gap-3"><MapPin className="mt-0.5 h-4 w-4 shrink-0 text-[hsl(var(--inst-verde))] dark:text-primary" /><div><dt className="inst-kicker">Local</dt><dd className="mt-1">{e.local}</dd></div></div>}
                {e.carga_horaria > 0 && <div className="flex gap-3"><Timer className="mt-0.5 h-4 w-4 shrink-0 text-[hsl(var(--inst-verde))] dark:text-primary" /><div><dt className="inst-kicker">Carga horária</dt><dd className="mt-1">{e.carga_horaria} hora(s) no certificado</dd></div></div>}
                <div className="flex gap-3"><Ticket className="mt-0.5 h-4 w-4 shrink-0 text-[hsl(var(--inst-verde))] dark:text-primary" /><div><dt className="inst-kicker">Ingresso</dt><dd className="mt-1">{pago ? brl(e.valor) : 'Gratuito'}</dd></div></div>
                <div className="flex gap-3"><Users className="mt-0.5 h-4 w-4 shrink-0 text-[hsl(var(--inst-verde))] dark:text-primary" /><div><dt className="inst-kicker">Inscritos</dt><dd className="mt-1">{e.inscritos}{e.vagas ? ` de ${e.vagas} vagas` : ''}</dd></div></div>
              </dl>
              {e.descricao && <div className="whitespace-pre-wrap border-t border-border pt-6 text-[15px] leading-relaxed text-foreground/90">{e.descricao}</div>}
            </div>

            <aside className="space-y-4 lg:sticky lg:top-28 lg:self-start">
              <div className="rounded-md border border-border bg-card p-5 inst-entrar">
                {presente ? (
                  <div className="flex flex-col items-center text-center">
                    <Selo texto="Presença confirmada" className="h-28 w-28" />
                    <p className="mt-3 font-semibold">Presença registrada{e.minha?.checkin_em ? ` às ${hora(e.minha.checkin_em)}` : ''}</p>
                    {e.certificados_liberados_em ? (
                      <div className="mt-4 grid w-full gap-2">
                        <Button className="h-11 rounded-md" onClick={() => certificado('baixar')} disabled={baixando}><Download className="h-4 w-4" /> {baixando ? 'Gerando…' : 'Baixar certificado'}</Button>
                        <Button variant="outline" className="h-10 rounded-md" onClick={() => certificado('ver')} disabled={baixando}><Eye className="h-4 w-4" /> Ver certificado</Button>
                        {e.minha?.horas_lancadas ? <p className="text-xs text-muted-foreground">{e.minha.horas_lancadas} h lançadas em atividades complementares.</p> : null}
                      </div>
                    ) : <p className="mt-2 flex items-center gap-1.5 text-sm text-muted-foreground"><Award className="h-4 w-4" /> O certificado fica disponível quando a organização liberar. Você será avisado.</p>}
                  </div>
                ) : e.status === 'publicado' && !encerrado ? (
                  <div className="space-y-3">
                    {inscrito && pago ? (
                      <PagamentoEvento e={e} />
                    ) : inscrito ? (
                      <div className="rounded-md bg-[hsl(var(--inst-verde)/0.08)] px-3 py-2 text-sm"><b>Inscrição confirmada.</b> No dia, registre sua presença na entrada.</div>
                    ) : e.inscricao_aberta ? (
                      <Button className="h-11 w-full rounded-md" disabled={inscrever.isPending || lotado}
                        onClick={() => inscrever.mutate(e.id, { onSuccess: () => toast({ title: pago ? 'Inscrição feita: agora pague o ingresso' : 'Inscrição confirmada' }), onError: falha })}>
                        {lotado ? 'Vagas esgotadas' : inscrever.isPending ? 'Inscrevendo…' : pago ? `Comprar ingresso · ${brl(e.valor)}` : 'Quero participar'}
                      </Button>
                    ) : <p className="text-sm text-muted-foreground">Inscrições encerradas{e.permite_sem_inscricao && !pago ? ' — a presença pode ser registrada no local.' : '.'}</p>}

                    {!liberado ? null : e.checkin_aberto ? (
                      <div className="space-y-2 border-t border-border pt-3">
                        <p className="inst-kicker">Lista de presença aberta</p>
                        {e.checkin_equipe && <Button asChild variant="outline" className="h-11 w-full rounded-md"><Link to="/conecta/qr"><QrCode className="h-4 w-4" /> Mostrar meu QR</Link></Button>}
                        {e.checkin_qr_evento && <Button className="h-11 w-full rounded-md" onClick={() => setLendo(true)} disabled={checkin.isPending}><ScanLine className="h-4 w-4" /> Ler QR do telão</Button>}
                      </div>
                    ) : <p className="text-xs text-muted-foreground">A presença abre {e.checkin_abre_min} min antes do início.</p>}

                    {inscrito && !e.checkin_aberto && (
                      <div className="flex flex-wrap gap-2 border-t border-border pt-3">
                        <Button asChild variant="ghost" size="sm" className="rounded-md"><a href={linkAgenda(e)} target="_blank" rel="noreferrer"><CalendarPlus className="h-4 w-4" /> Agenda</a></Button>
                        {(!pago || ['aguardando', 'recusado'].includes(e.minha?.pagamento_status ?? '')) && (
                          <Button variant="ghost" size="sm" className="rounded-md text-muted-foreground" onClick={() => cancelar.mutate(e.id, { onError: falha })}>Cancelar inscrição</Button>
                        )}
                      </div>
                    )}
                  </div>
                ) : (
                  <p className="text-sm text-muted-foreground">{e.status === 'cancelado' ? 'Evento cancelado.' : 'Evento encerrado. Certificados só para quem teve presença registrada.'}</p>
                )}
              </div>
              <Button variant="ghost" className="w-full rounded-md text-muted-foreground" onClick={compartilhar}><Share2 className="h-4 w-4" /> Compartilhar evento</Button>
            </aside>

            <Dialog open={lendo} onOpenChange={setLendo}>
              <DialogContent className="max-w-sm rounded-md">
                <DialogHeader>
                  <DialogTitle>Ler QR do telão</DialogTitle>
                  <DialogDescription>Aponte a câmera para o QR exibido no evento.</DialogDescription>
                </DialogHeader>
                {lendo && <LeitorQr onLeitura={leitura} />}
              </DialogContent>
            </Dialog>
            {pdf && <VisualizadorPdf blob={pdf.blob} titulo={e.titulo} onClose={() => setPdf(null)} />}
          </div>
        );
      })()}
    </CentralLayout>
  );
}
