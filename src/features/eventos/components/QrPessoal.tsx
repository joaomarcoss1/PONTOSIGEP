import { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { WifiOff } from 'lucide-react';
import { QrImagem } from './QrImagem';
import { useCredencialQr } from '../api/eventos';
import { codigoQrPessoal, segundosRestantes } from '../lib/qrDinamico';
import { cn } from '@/lib/utils';

/** QR pessoal que muda a cada 30 s (anel de contagem regressiva). Calculado no aparelho: funciona offline. */
export function QrPessoal({ className }: { className?: string }) {
  const { data: cred, isLoading, error } = useCredencialQr();
  const [codigo, setCodigo] = useState('');
  const [restam, setRestam] = useState(segundosRestantes());
  const [online, setOnline] = useState(typeof navigator === 'undefined' ? true : navigator.onLine);

  useEffect(() => {
    if (!cred) return;
    let vivo = true;
    const tick = async () => {
      const c = await codigoQrPessoal(cred.aluno_id, cred.segredo);
      if (vivo) { setCodigo(c); setRestam(segundosRestantes()); }
    };
    void tick();
    const t = setInterval(() => void tick(), 1000);
    const on = () => setOnline(navigator.onLine);
    window.addEventListener('online', on); window.addEventListener('offline', on);
    return () => { vivo = false; clearInterval(t); window.removeEventListener('online', on); window.removeEventListener('offline', on); };
  }, [cred]);

  if (error) return <p className="text-sm text-destructive">Não foi possível carregar seu QR. Verifique a conexão e tente novamente.</p>;
  const r = 46;
  const volta = 2 * Math.PI * r;
  return (
    <div className={cn('flex flex-col items-center', className)}>
      <div className="relative aspect-square w-full max-w-[18rem]">
        <svg viewBox="0 0 100 100" className="absolute inset-0 h-full w-full -rotate-90" aria-hidden="true">
          <circle cx="50" cy="50" r={r} fill="none" stroke="hsl(var(--border))" strokeWidth="1.5" />
          <motion.circle cx="50" cy="50" r={r} fill="none" stroke="hsl(214 16% 62%)" strokeWidth="1.5" strokeLinecap="round"
            strokeDasharray={volta} animate={{ strokeDashoffset: volta * (1 - restam / 30) }} transition={{ duration: 0.9, ease: 'linear' }} />
        </svg>
        <div className="absolute inset-[11%] overflow-hidden rounded-md bg-white p-2 shadow-[0_10px_40px_-12px_hsl(218_60%_10%/0.45)]">
          {isLoading || !codigo ? <div className="h-full w-full animate-pulse rounded bg-muted" /> : (
            <motion.div key={codigo} initial={{ opacity: 0.2, scale: 0.97 }} animate={{ opacity: 1, scale: 1 }} transition={{ duration: 0.35 }} className="h-full w-full">
              <QrImagem texto={codigo} className="h-full w-full" />
            </motion.div>
          )}
        </div>
      </div>
      <p className="mt-3 text-xs tabular-nums text-muted-foreground">Novo código em {restam}s</p>
      {cred && (
        <div className="mt-4 text-center">
          <p className="inst-title text-xl">{cred.nome}</p>
          <p className="text-sm text-muted-foreground">Matrícula {cred.matricula} · {cred.curso}</p>
        </div>
      )}
      {!online && <p className="mt-3 inline-flex items-center gap-1.5 text-xs text-muted-foreground"><WifiOff className="h-3.5 w-3.5" /> Sem internet — o QR continua válido.</p>}
    </div>
  );
}
