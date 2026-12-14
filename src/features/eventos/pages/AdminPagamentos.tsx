import { useEffect, useMemo, useState } from 'react';
import { CheckCircle2, CircleAlert, ImageUp } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Textarea } from '@/components/ui/textarea';
import { useToast } from '@/hooks/use-toast';
import { cn } from '@/lib/utils';
import { Secao } from '@/features/protocolos/components/Secao';
import { Carregando } from '@/features/protocolos/components/Estados';
import { usePagamentoConfig, useSalvarPagamentoConfig } from '../api/eventos';
import { pixComValor, pixRecebedor, pixValido } from '../lib/pix';
import { QrImagem } from '../components/QrImagem';

/** Lê o QR de uma imagem (foto/print do QR do banco) para preencher o código Pix. */
async function lerQrDeImagem(arquivo: File): Promise<string | null> {
  const { default: jsQR } = await import('jsqr');
  const bmp = await createImageBitmap(arquivo);
  const escala = Math.min(1, 1600 / Math.max(bmp.width, bmp.height));
  const c = document.createElement('canvas');
  c.width = Math.round(bmp.width * escala);
  c.height = Math.round(bmp.height * escala);
  const ctx = c.getContext('2d')!;
  ctx.drawImage(bmp, 0, 0, c.width, c.height);
  const img = ctx.getImageData(0, 0, c.width, c.height);
  return jsQR(img.data, img.width, img.height)?.data ?? null;
}

/** Conta Pix usada nos eventos pagos do SIGEP Conecta. */
export default function AdminPagamentos() {
  const cfg = usePagamentoConfig();
  const salvar = useSalvarPagamentoConfig();
  const { toast } = useToast();
  const [f, setF] = useState({ pix_payload: '', favorecido: '', documento: '', instrucoes: '' });
  useEffect(() => {
    if (cfg.data) setF({ pix_payload: cfg.data.pix_payload ?? '', favorecido: cfg.data.favorecido ?? '', documento: cfg.data.documento ?? '', instrucoes: cfg.data.instrucoes ?? '' });
  }, [cfg.data]);
  const valido = !!f.pix_payload && pixValido(f.pix_payload);
  const exemplo = useMemo(() => (valido ? pixComValor(f.pix_payload, 10) : null), [valido, f.pix_payload]);

  async function imagem(arquivo?: File) {
    if (!arquivo) return;
    try {
      const t = await lerQrDeImagem(arquivo);
      if (!t || !pixValido(t)) throw new Error('Não encontrei um QR Pix válido nessa imagem. Tente um print mais nítido ou cole o código.');
      setF((x) => ({ ...x, pix_payload: t, favorecido: x.favorecido || (pixRecebedor(t) ?? '') }));
      toast({ title: 'QR Pix lido', description: 'Confira o recebedor e salve.' });
    } catch (x) { toast({ title: (x as Error).message, variant: 'destructive' }); }
  }

  if (cfg.isLoading) return <Carregando rows={2} />;
  return (
    <div className="space-y-6">
      <div className={cn('flex items-start gap-3 rounded-md border p-4', valido ? 'border-emerald-300 bg-emerald-50 dark:border-emerald-800 dark:bg-emerald-950/40' : 'border-amber-300 bg-amber-50 dark:border-amber-800 dark:bg-amber-950/40')}>
        {valido ? <CheckCircle2 className="h-5 w-5 shrink-0 text-emerald-600" /> : <CircleAlert className="h-5 w-5 shrink-0 text-amber-600" />}
        <div className="text-sm">
          <p className="font-semibold">{valido ? 'Pix configurado para eventos pagos' : 'Configure o Pix da instituição'}</p>
          <p className="text-muted-foreground">Em cada evento pago, o aluno vê um QR e um "copia e cola" já com o valor do ingresso, paga no app do banco e envia o comprovante pelo Conecta. A organização confere e confirma o ingresso.</p>
        </div>
      </div>
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-[minmax(0,1fr)_20rem]">
        <div className="space-y-6">
          <Secao titulo="Conta de recebimento">
            <div className="space-y-4">
              <div className="space-y-1.5">
                <div className="flex items-end justify-between gap-2">
                  <Label htmlFor="pix">Código Pix (copia e cola do QR do banco)</Label>
                  <label className="inline-flex cursor-pointer items-center gap-1.5 text-xs text-muted-foreground hover:text-foreground">
                    <ImageUp className="h-3.5 w-3.5" /> Ler de uma imagem do QR
                    <input type="file" accept="image/*" className="hidden" onChange={(e) => { void imagem(e.target.files?.[0]); e.target.value = ''; }} />
                  </label>
                </div>
                <Textarea id="pix" rows={4} className="font-mono text-xs" value={f.pix_payload} onChange={(x) => setF({ ...f, pix_payload: x.target.value.trim() })} />
                {f.pix_payload && !valido && <p className="text-xs text-destructive">Código incompleto ou inválido (o final de verificação não confere).</p>}
              </div>
              <div className="grid gap-4 sm:grid-cols-2">
                <div className="space-y-1.5"><Label>Recebedor (exibido ao aluno)</Label><Input className="inst-field" value={f.favorecido} onChange={(x) => setF({ ...f, favorecido: x.target.value })} /></div>
                <div className="space-y-1.5"><Label>CNPJ</Label><Input className="inst-field" value={f.documento} onChange={(x) => setF({ ...f, documento: x.target.value })} /></div>
              </div>
              <div className="space-y-1.5"><Label>Orientação ao aluno</Label><Textarea rows={2} value={f.instrucoes} onChange={(x) => setF({ ...f, instrucoes: x.target.value })} /></div>
            </div>
          </Secao>
          <div className="flex justify-end">
            <Button className="rounded-md" disabled={salvar.isPending || (!!f.pix_payload && !valido)}
              onClick={() => salvar.mutate(f, { onSuccess: () => toast({ title: 'Pix salvo' }), onError: (x) => toast({ title: (x as Error).message, variant: 'destructive' }) })}>
              {salvar.isPending ? 'Salvando…' : 'Salvar'}
            </Button>
          </div>
        </div>
        <Secao titulo="Teste com R$ 10,00">
          {exemplo ? (
            <div className="space-y-2 text-center">
              <div className="mx-auto w-48 rounded-md border border-border bg-white p-2"><QrImagem texto={exemplo} className="aspect-square w-full" /></div>
              <p className="text-xs text-muted-foreground">Leia com o app do banco: deve aparecer <b>{pixRecebedor(f.pix_payload)}</b> e o valor R$ 10,00. Não é preciso concluir o pagamento.</p>
            </div>
          ) : <p className="text-sm text-muted-foreground">Informe um código Pix válido para ver o teste.</p>}
        </Secao>
      </div>
    </div>
  );
}
