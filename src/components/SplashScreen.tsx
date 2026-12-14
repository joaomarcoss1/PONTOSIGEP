import { useEffect, useState } from 'react';
import { AnimatePresence, motion, MotionConfig } from 'framer-motion';
import MarcaAnimada from '@/features/protocolos/components/identidade/MarcaAnimada';
import Guilloche from '@/features/protocolos/components/identidade/Guilloche';

const EASE = [0.22, 1, 0.36, 1] as const;
const DURACAO = 2100;

/** Qual produto está abrindo: o portal do aluno (Conecta) ou o Ponto Digital dos professores. */
function produto(path: string) {
  return /^\/(conecta|central)/.test(path)
    ? { nome: 'Conecta', apoio: 'Portal do Aluno', chave: 'splash-conecta' }
    : { nome: 'Ponto Digital', apoio: 'Registro de aulas', chave: 'splash-ponto' };
}

/**
 * Abertura institucional (uma vez por sessão): fundo verde SIGEP com rosácea guilhochê, o símbolo
 * em vetor se abrindo como leque, o nome do produto em serifa e um fio dourado de progresso.
 * Escala com a tela (clamp) para ficar proporcional no celular e no computador.
 */
export default function SplashScreen({ children }: { children: React.ReactNode }) {
  const [p] = useState(() => produto(typeof window === 'undefined' ? '/' : window.location.pathname));
  const [show, setShow] = useState(() => {
    if (typeof window === 'undefined') return false;
    if (/^\/(validar|reset-password)/.test(window.location.pathname)) return false;
    try { return !sessionStorage.getItem(p.chave); } catch { return true; }
  });

  useEffect(() => {
    // A tela estática do index.html (visível enquanto o app baixa) sai assim que o app assume.
    const inicial = document.getElementById('carregando-inicial');
    if (inicial) { inicial.style.opacity = '0'; setTimeout(() => inicial.remove(), 400); }
    if (!show) return;
    const t = setTimeout(() => {
      setShow(false);
      try { sessionStorage.setItem(p.chave, '1'); } catch { /* navegação privada */ }
    }, DURACAO);
    return () => clearTimeout(t);
  }, [show, p.chave]);

  return (
    <MotionConfig reducedMotion="user">
      <AnimatePresence>
        {show && (
          <motion.div
            key="splash"
            role="status"
            aria-label={`Carregando SIGEP ${p.nome}`}
            initial={{ opacity: 1 }}
            exit={{ opacity: 0, transition: { duration: 0.55, ease: EASE } }}
            className="fixed inset-0 z-[100] flex items-center justify-center overflow-hidden bg-[hsl(218_62%_9%)] px-6 text-white"
          >
            <div aria-hidden="true" className="absolute inset-0 bg-[radial-gradient(60%_50%_at_50%_45%,hsl(218_55%_17%)_0%,transparent_72%)]" />
            <div aria-hidden="true" className="inst-bar pointer-events-none absolute inset-0 flex items-center justify-center !bg-transparent">
              <Guilloche aneis={13} raio={330} className="h-[min(125vw,46rem)] w-[min(125vw,46rem)] max-w-none" />
            </div>
            <div aria-hidden="true" className="absolute left-1/2 top-[44%] h-[min(72vw,24rem)] w-[min(72vw,24rem)] -translate-x-1/2 -translate-y-1/2 rounded-full bg-[radial-gradient(circle,hsl(214_16%_67%/0.16),transparent_65%)]" />

            <motion.div className="relative flex flex-col items-center text-center" exit={{ scale: 1.04, transition: { duration: 0.55, ease: EASE } }}>
              <MarcaAnimada atraso={150} className="h-[clamp(6.5rem,22vw,10rem)] w-auto drop-shadow-[0_20px_45px_rgba(0,0,0,0.4)]" />
              <motion.p
                className="mt-[clamp(1.5rem,5vw,2.25rem)] text-[clamp(0.65rem,2.6vw,0.78rem)] font-semibold uppercase tracking-[0.42em] text-white/60"
                initial={{ opacity: 0, letterSpacing: '0.7em' }} animate={{ opacity: 1, letterSpacing: '0.42em' }}
                transition={{ duration: 0.9, delay: 0.55, ease: EASE }}
              >
                Sistema de Gestão
              </motion.p>
              <motion.h1
                className="mt-1.5 whitespace-nowrap font-['Source_Serif_4',Georgia,serif] text-[clamp(2rem,9vw,3.4rem)] font-bold leading-none tracking-tight"
                initial={{ opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.8, delay: 0.7, ease: EASE }}
              >
                SIGEP <span className="text-[hsl(214_16%_72%)]">{p.nome}</span>
              </motion.h1>
              <motion.p className="mt-3 text-[clamp(0.85rem,3.2vw,1rem)] text-white/65"
                initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.8, delay: 0.95 }}>
                {p.apoio}
              </motion.p>
              <div className="mt-[clamp(1.75rem,6vw,2.5rem)] h-[2px] w-[clamp(7rem,32vw,11rem)] overflow-hidden rounded-full bg-white/10">
                <motion.div
                  className="h-full origin-left bg-gradient-to-r from-[hsl(214_16%_62%)] via-[hsl(214_16%_67%)] to-[hsl(202_80%_55%)]"
                  initial={{ scaleX: 0 }} animate={{ scaleX: 1 }} transition={{ duration: (DURACAO - 400) / 1000, delay: 0.3, ease: [0.65, 0, 0.35, 1] }}
                />
              </div>
            </motion.div>
            <div aria-hidden="true" className="inst-rule absolute inset-x-0 bottom-0" />
          </motion.div>
        )}
      </AnimatePresence>
      {children}
    </MotionConfig>
  );
}
