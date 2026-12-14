import { useEffect, useState } from 'react';
import { useParams } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { Maximize2 } from 'lucide-react';
import Guilloche from '@/features/protocolos/components/identidade/Guilloche';
import MarcaAnimada from '@/features/protocolos/components/identidade/MarcaAnimada';
import { useContagem } from '@/features/protocolos/components/identidade/useContagem';
import { useQrEvento } from '../api/eventos';
import { QrImagem } from '../components/QrImagem';
import { segundosRestantes } from '../lib/qrDinamico';

/** Tela para projetar: QR que muda a cada 30 s, contador de presentes e instruções. */
export default function EventoTelao() {
  const { id } = useParams();
  const { data, error } = useQrEvento(id);
  const [restam, setRestam] = useState(segundosRestantes());
  const presentes = useContagem(data?.presentes ?? 0, 600);
  useEffect(() => { const t = setInterval(() => setRestam(segundosRestantes()), 500); return () => clearInterval(t); }, []);
  const url = data ? `${window.location.origin}/conecta/eventos/${id}/presenca?c=${data.codigo}` : '';

  return (
    <div className="inst-bar relative isolate flex min-h-screen flex-col overflow-hidden text-white">
      <Guilloche aneis={12} raio={420} className="absolute -left-[18rem] -top-[18rem] -z-10 h-[60rem] w-[60rem] max-w-none opacity-80" />
      <Guilloche aneis={8} raio={300} className="absolute -bottom-[16rem] -right-[14rem] -z-10 h-[44rem] w-[44rem] max-w-none opacity-60" />
      <header className="flex items-center justify-between px-8 py-6">
        <div className="flex items-center gap-3"><MarcaAnimada className="h-10 w-10" /><span className="font-['Source_Serif_4',Georgia,serif] text-xl font-semibold">SIGEP <span className="text-[hsl(214_16%_74%)]">Conecta</span></span></div>
        <button type="button" onClick={() => void document.documentElement.requestFullscreen?.()} className="rounded-md p-2 text-white/60 hover:bg-white/10 hover:text-white" aria-label="Tela cheia"><Maximize2 className="h-5 w-5" /></button>
      </header>
      <main className="flex flex-1 flex-col items-center justify-center gap-8 px-6 pb-10 lg:flex-row lg:gap-20">
        <div className="max-w-xl text-center lg:text-left">
          <p className="text-sm uppercase tracking-[0.25em] text-[hsl(214_16%_74%)]">Lista de presença</p>
          <h1 className="mt-3 font-['Source_Serif_4',Georgia,serif] text-4xl font-semibold leading-tight lg:text-6xl">{data?.titulo ?? '…'}</h1>
          <p className="mt-6 text-lg text-white/75 lg:text-xl">Aponte a câmera do celular para o código e confirme sua presença no SIGEP Conecta.</p>
          <div className="mt-10 inline-flex items-baseline gap-3 border-t border-white/15 pt-6">
            <span className="font-['Source_Serif_4',Georgia,serif] text-6xl font-semibold tabular-nums text-[hsl(214_16%_74%)]">{presentes}</span>
            <span className="text-lg text-white/70">presentes</span>
          </div>
        </div>
        <div className="flex flex-col items-center">
          <div className="relative rounded-xl bg-white p-5 shadow-[0_30px_80px_-20px_rgba(0,0,0,0.6)]">
            <AnimatePresence mode="wait">
              {url ? (
                <motion.div key={data?.codigo} initial={{ opacity: 0, rotateY: -70 }} animate={{ opacity: 1, rotateY: 0 }} exit={{ opacity: 0, rotateY: 70 }} transition={{ duration: 0.45 }}>
                  <QrImagem texto={url} className="h-[min(62vh,34rem)] w-[min(62vh,34rem)]" />
                </motion.div>
              ) : <div className="h-[min(62vh,34rem)] w-[min(62vh,34rem)] animate-pulse rounded bg-neutral-200" />}
            </AnimatePresence>
          </div>
          <div className="mt-5 h-1 w-full max-w-[34rem] overflow-hidden rounded-full bg-white/15">
            <motion.div className="h-full bg-[hsl(214_16%_67%)]" animate={{ width: `${(restam / 30) * 100}%` }} transition={{ duration: 0.5, ease: 'linear' }} />
          </div>
          <p className="mt-2 text-sm text-white/60">{error ? (error as Error).message : data && !data.checkin_aberto ? 'A lista ainda não está aberta.' : `Novo código em ${restam}s`}</p>
        </div>
      </main>
    </div>
  );
}
