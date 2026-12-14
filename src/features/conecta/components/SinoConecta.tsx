import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { Bell, CalendarDays, CheckCheck, FileText, PenLine } from 'lucide-react';
import { Popover, PopoverContent, PopoverTrigger } from '@/components/ui/popover';
import { cn } from '@/lib/utils';
import { useMarcarLidas, useMinhasNotificacoes, type NotificacaoConecta } from '../api';

const ICONE: Record<string, typeof Bell> = { protocolo: FileText, evento: CalendarDays, assinatura: PenLine, documento: FileText };

function quando(iso: string) {
  const min = Math.round((Date.now() - new Date(iso).getTime()) / 60_000);
  if (min < 1) return 'agora';
  if (min < 60) return `há ${min} min`;
  const h = Math.round(min / 60);
  if (h < 24) return `há ${h} h`;
  return new Date(iso).toLocaleDateString('pt-BR', { day: '2-digit', month: 'short' });
}

/** Sino do SIGEP Conecta: avisos do protocolo, eventos e assinaturas do usuário logado. */
export function SinoConecta({ className }: { className?: string }) {
  const { data = [] } = useMinhasNotificacoes();
  const marcar = useMarcarLidas();
  const navigate = useNavigate();
  const [aberto, setAberto] = useState(false);
  const naoLidas = data.filter((n) => !n.lida);

  function abrir(n: NotificacaoConecta) {
    if (!n.lida) marcar.mutate([n.id]);
    setAberto(false);
    if (n.link) navigate(n.link);
  }

  return (
    <Popover open={aberto} onOpenChange={setAberto}>
      <PopoverTrigger asChild>
        <button type="button" aria-label={naoLidas.length ? `${naoLidas.length} avisos não lidos` : 'Avisos'}
          className={cn('relative inline-flex h-9 w-9 items-center justify-center rounded-md transition-colors', className)}>
          <Bell className="h-[18px] w-[18px]" />
          <AnimatePresence>
            {naoLidas.length > 0 && (
              <motion.span key={naoLidas.length} initial={{ scale: 0 }} animate={{ scale: 1 }} exit={{ scale: 0 }}
                className="absolute -right-0.5 -top-0.5 flex h-[18px] min-w-[18px] items-center justify-center rounded-full bg-[hsl(214_16%_64%)] px-1 text-[10px] font-bold text-[hsl(218_62%_11%)] ring-2 ring-[hsl(218_62%_11%)]">
                {naoLidas.length > 9 ? '9+' : naoLidas.length}
              </motion.span>
            )}
          </AnimatePresence>
        </button>
      </PopoverTrigger>
      <PopoverContent align="end" sideOffset={8} className="w-[min(24rem,calc(100vw-1.5rem))] rounded-md p-0">
        <div className="flex items-center justify-between border-b border-border px-4 py-3">
          <p className="text-sm font-semibold">Avisos</p>
          {naoLidas.length > 0 && (
            <button type="button" onClick={() => marcar.mutate(naoLidas.map((n) => n.id))} className="inline-flex items-center gap-1 text-xs text-muted-foreground hover:text-foreground">
              <CheckCheck className="h-3.5 w-3.5" /> Marcar todos como lidos
            </button>
          )}
        </div>
        <div className="max-h-[60vh] overflow-y-auto">
          {data.length === 0 ? (
            <p className="px-4 py-10 text-center text-sm text-muted-foreground">Nenhum aviso por enquanto.</p>
          ) : (
            <ul className="divide-y divide-border">
              {data.map((n) => {
                const Icone = ICONE[n.tipo] ?? Bell;
                return (
                  <li key={n.id}>
                    <button type="button" onClick={() => abrir(n)} className={cn('flex w-full gap-3 px-4 py-3 text-left transition-colors hover:bg-muted/60', !n.lida && 'bg-[hsl(214_16%_64%/0.07)]')}>
                      <span className={cn('mt-0.5 flex h-8 w-8 shrink-0 items-center justify-center rounded-md', n.lida ? 'bg-muted text-muted-foreground' : 'bg-[hsl(var(--inst-verde))] text-white')}>
                        <Icone className="h-4 w-4" />
                      </span>
                      <span className="min-w-0 flex-1">
                        <span className={cn('block text-sm', !n.lida && 'font-semibold')}>{n.titulo}</span>
                        <span className="line-clamp-2 block text-xs text-muted-foreground">{n.mensagem}</span>
                        <span className="mt-1 block text-[11px] text-muted-foreground/80">{quando(n.created_at)}</span>
                      </span>
                    </button>
                  </li>
                );
              })}
            </ul>
          )}
        </div>
      </PopoverContent>
    </Popover>
  );
}
