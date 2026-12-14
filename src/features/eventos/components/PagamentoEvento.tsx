import { useMemo, useRef, useState } from 'react';
import { CheckCircle2, Copy, FileUp, Hourglass, QrCode, RotateCcw, XCircle } from 'lucide-react';
import { Link } from 'react-router-dom';
import { Button } from '@/components/ui/button';
import { useToast } from '@/hooks/use-toast';
import { useAuth } from '@/contexts/AuthContext';
import { brl, useEnviarComprovante, usePagamentoConfig, type Evento } from '../api/eventos';
import { pixComValor, pixValido } from '../lib/pix';
import { dataHora } from '../lib/datas';
import { QrImagem } from './QrImagem';

/** Pagamento do ingresso de um evento pago: Pix com o valor certo, envio do comprovante e situação. */
export function PagamentoEvento({ e }: { e: Evento }) {
  const { alunoId } = useAuth();
  const { toast } = useToast();
  const cfg = usePagamentoConfig();
  const enviar = useEnviarComprovante();
  const arquivoRef = useRef<HTMLInputElement>(null);
  const [reenviar, setReenviar] = useState(false);
  const m = e.minha;
  const valor = m?.pagamento_valor ?? e.valor;
  const codigo = useMemo(() => {
    const base = cfg.data?.pix_payload;
    if (!base || !pixValido(base)) return null;
    try { return pixComValor(base, valor); } catch { return null; }
  }, [cfg.data?.pix_payload, valor]);

  if (!m || m.status !== 'inscrito') return null;

  async function copiar() {
    if (!codigo) return;
    try { await navigator.clipboard.writeText(codigo); toast({ title: 'Código Pix copiado', description: 'Cole no app do seu banco, na opção Pix copia e cola.' }); }
    catch { toast({ title: 'Não foi possível copiar', description: 'Selecione o código e copie manualmente.', variant: 'destructive' }); }
  }

  function escolher(f: File | undefined) {
    if (!f || !alunoId) return;
    enviar.mutate({ eventoId: e.id, alunoId, arquivo: f }, {
      onSuccess: () => { setReenviar(false); toast({ title: 'Comprovante enviado', description: 'Você recebe um aviso quando a organização confirmar.' }); },
      onError: (x) => toast({ title: (x as Error).message, variant: 'destructive' }),
    });
  }

  const inputArquivo = (
    <input ref={arquivoRef} type="file" accept="image/*,application/pdf" className="hidden"
      onChange={(ev) => { escolher(ev.target.files?.[0]); ev.target.value = ''; }} />
  );

  if (m.pagamento_status === 'aprovado') {
    return (
      <div className="space-y-3">
        <div className="flex items-start gap-3 rounded-md bg-[hsl(var(--inst-verde)/0.08)] p-3">
          <CheckCircle2 className="mt-0.5 h-5 w-5 shrink-0 text-[hsl(var(--inst-verde))] dark:text-primary" />
          <div className="text-sm">
            <p className="font-semibold">Ingresso confirmado</p>
            <p className="text-muted-foreground">Pagamento de {brl(valor)} conferido. No dia, mostre seu QR na entrada.</p>
          </div>
        </div>
        <Button asChild variant="outline" className="h-11 w-full rounded-md"><Link to="/conecta/qr"><QrCode className="h-4 w-4" /> Meu QR de entrada</Link></Button>
      </div>
    );
  }

  if (m.pagamento_status === 'em_analise' && !reenviar) {
    return (
      <div className="space-y-3">
        <div className="flex items-start gap-3 rounded-md border border-amber-300/60 bg-amber-50 p-3 dark:border-amber-800 dark:bg-amber-950/40">
          <Hourglass className="mt-0.5 h-5 w-5 shrink-0 text-amber-700 dark:text-amber-300" />
          <div className="text-sm">
            <p className="font-semibold">Comprovante em conferência</p>
            <p className="text-muted-foreground">Enviado{m.comprovante_enviado_em ? ` em ${dataHora(m.comprovante_enviado_em)}` : ''}. Você será avisado quando o ingresso for confirmado.</p>
          </div>
        </div>
        <Button variant="ghost" size="sm" className="rounded-md text-muted-foreground" onClick={() => setReenviar(true)}><RotateCcw className="h-4 w-4" /> Enviar outro comprovante</Button>
      </div>
    );
  }

  return (
    <div className="space-y-4">
      {m.pagamento_status === 'recusado' && (
        <div className="flex items-start gap-3 rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm">
          <XCircle className="mt-0.5 h-5 w-5 shrink-0 text-destructive" />
          <div><p className="font-semibold text-destructive">Pagamento não confirmado</p>{m.pagamento_obs && <p className="text-foreground/80">{m.pagamento_obs}</p>}<p className="text-muted-foreground">Envie um novo comprovante abaixo.</p></div>
        </div>
      )}
      <div>
        <p className="inst-kicker">Pague o ingresso</p>
        <p className="mt-1 text-3xl font-semibold tracking-tight">{brl(valor)}</p>
      </div>
      {codigo ? (
        <>
          <div className="mx-auto w-52 rounded-md border border-border bg-white p-2.5"><QrImagem texto={codigo} className="aspect-square w-full" /></div>
          <p className="text-center text-xs text-muted-foreground">Leia no app do banco, em <b>Pix › Ler QR Code</b>, ou copie o código.</p>
          <Button variant="outline" className="h-11 w-full rounded-md" onClick={copiar}><Copy className="h-4 w-4" /> Copiar Pix copia e cola</Button>
          <p className="text-xs text-muted-foreground">Recebedor: <b>{cfg.data?.favorecido}</b>{cfg.data?.documento ? ` · CNPJ ${cfg.data.documento}` : ''}</p>
        </>
      ) : cfg.isLoading ? null : (
        <p className="text-sm text-muted-foreground">O Pix da instituição ainda não foi configurado. Procure a organização do evento.</p>
      )}
      <div className="space-y-2 border-t border-border pt-4">
        <p className="text-sm">Depois de pagar, envie o comprovante (foto ou PDF).</p>
        {inputArquivo}
        <Button className="h-11 w-full rounded-md" disabled={enviar.isPending} onClick={() => arquivoRef.current?.click()}>
          <FileUp className="h-4 w-4" /> {enviar.isPending ? 'Enviando…' : 'Enviar comprovante'}
        </Button>
        {reenviar && <Button variant="ghost" size="sm" className="w-full rounded-md text-muted-foreground" onClick={() => setReenviar(false)}>Voltar</Button>}
        {cfg.data?.instrucoes && <p className="text-xs text-muted-foreground">{cfg.data.instrucoes}</p>}
      </div>
    </div>
  );
}
