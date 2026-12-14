import { useState } from 'react';
import { Download, Share, SquarePlus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Dialog, DialogContent, DialogDescription, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { cn } from '@/lib/utils';
import { useInstalarApp } from '../lib/instalar';

/** Botão "Instalar app" do SIGEP Conecta. No iPhone mostra o passo a passo (Compartilhar › Adicionar à Tela de Início). */
export function InstalarApp({ variante = 'barra', className }: { variante?: 'barra' | 'bloco'; className?: string }) {
  const { modo, instalar } = useInstalarApp();
  const [ios, setIos] = useState(false);
  if (modo === 'instalado' || modo === 'indisponivel') return null;
  const acao = () => (modo === 'ios' ? setIos(true) : void instalar());
  return (
    <>
      {variante === 'barra' ? (
        <button type="button" onClick={acao} className={cn('inline-flex h-9 items-center gap-2 rounded-md px-3 text-sm transition-colors', className)}>
          <Download className="h-4 w-4" /><span className="hidden sm:inline">Instalar app</span>
        </button>
      ) : (
        <div className={cn('flex flex-wrap items-center gap-4 rounded-md border border-border bg-card p-4', className)}>
          <img src="/icons/conecta-192.png" alt="" className="h-12 w-12 rounded-xl shadow-sm" />
          <div className="min-w-0 flex-1">
            <p className="font-semibold">Instale o SIGEP Conecta</p>
            <p className="text-sm text-muted-foreground">Acesso em um toque, tela cheia e seu QR de presença sempre à mão.</p>
          </div>
          <Button onClick={acao} className="rounded-md"><Download className="h-4 w-4" /> Instalar</Button>
        </div>
      )}
      <Dialog open={ios} onOpenChange={setIos}>
        <DialogContent className="max-w-sm rounded-md">
          <DialogHeader>
            <DialogTitle>Instalar no iPhone</DialogTitle>
            <DialogDescription>No Safari:</DialogDescription>
          </DialogHeader>
          <ol className="space-y-3 text-sm">
            <li className="flex items-center gap-3"><span className="flex h-8 w-8 items-center justify-center rounded-md bg-muted"><Share className="h-4 w-4" /></span> Toque em <b>Compartilhar</b> na barra do Safari.</li>
            <li className="flex items-center gap-3"><span className="flex h-8 w-8 items-center justify-center rounded-md bg-muted"><SquarePlus className="h-4 w-4" /></span> Escolha <b>Adicionar à Tela de Início</b>.</li>
            <li className="flex items-center gap-3"><img src="/icons/conecta-192.png" alt="" className="h-8 w-8 rounded-md" /> Abra pelo ícone <b>SIGEP Conecta</b>.</li>
          </ol>
        </DialogContent>
      </Dialog>
    </>
  );
}
