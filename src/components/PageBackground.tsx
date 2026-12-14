import { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import MarcaAnimada from '@/features/protocolos/components/identidade/MarcaAnimada';
import Guilloche from '@/features/protocolos/components/identidade/Guilloche';

/**
 * Fundo institucional das telas públicas (Bater Ponto, Permuta, Enviar Prova,
 * Coordenação, Instalar). Fundo limpo (sem manchas de cor), com:
 * grade fina, relógio de mostrador com a hora real, arcos dourados, folhas nas
 * cores do símbolo subindo devagar e o símbolo SIGEP colorido sobre a rosácea.
 * Segue o tema (claro/escuro); as cores ficam em .ponto-* (index.css).
 */

const CORES = ['#1F5FA8', '#3B82C4', '#7FB8E6', '#B4C0CE', '#D5DCE4'];
const FOLHA = 'M0,11 L46,22 L81,11 L46,0 Z';

// Folhas flutuantes: posições e tempos fixos (sem aleatoriedade a cada render).
const FOLHAS = [
  { x: 6, w: 34, cor: 0, dur: 34, atraso: 0, giro: 40, mob: true },
  { x: 18, w: 22, cor: 3, dur: 41, atraso: 9, giro: -60, mob: false },
  { x: 29, w: 28, cor: 1, dur: 37, atraso: 18, giro: 80, mob: true },
  { x: 41, w: 18, cor: 4, dur: 45, atraso: 4, giro: -30, mob: false },
  { x: 58, w: 26, cor: 2, dur: 39, atraso: 13, giro: 50, mob: true },
  { x: 69, w: 20, cor: 0, dur: 43, atraso: 24, giro: -70, mob: false },
  { x: 80, w: 30, cor: 3, dur: 36, atraso: 7, giro: 65, mob: true },
  { x: 91, w: 22, cor: 1, dur: 47, atraso: 20, giro: -45, mob: false },
  { x: 50, w: 16, cor: 4, dur: 50, atraso: 30, giro: 90, mob: true },
  { x: 12, w: 18, cor: 2, dur: 44, atraso: 27, giro: -80, mob: false },
  { x: 35, w: 24, cor: 3, dur: 38, atraso: 33, giro: 55, mob: false },
  { x: 74, w: 18, cor: 4, dur: 42, atraso: 15, giro: -50, mob: true },
];

// Ramo de louros (metade inferior do medalhão): folhas ao longo de um arco, alternando dentro/fora.
function Louros() {
  const folhas: { x: number; y: number; ang: number }[] = [];
  for (const lado of [-1, 1]) {
    for (let i = 0; i < 11; i++) {
      const graus = 96 + i * 8.5; // a partir da base, subindo pela lateral
      const t = (lado === 1 ? 180 - graus : graus) * (Math.PI / 180);
      const r = 117 + (i % 2 ? 4.5 : -4.5);
      const tangente = (lado === 1 ? 180 - graus : graus) + 90 * lado;
      folhas.push({ x: r * Math.cos(t), y: r * Math.sin(t), ang: tangente + (i % 2 ? 28 : -28) * lado });
    }
  }
  return (
    <g className="ponto-relogio-ouro">
      <path d="M -18 117.5 A 117.5 117.5 0 0 1 -116.2 -17" className="ponto-relogio-ramo" fill="none" />
      <path d="M 18 117.5 A 117.5 117.5 0 0 0 116.2 -17" className="ponto-relogio-ramo" fill="none" />
      {folhas.map((f, i) => (
        <ellipse key={i} cx={f.x} cy={f.y} rx="6.8" ry="2.5" transform={`rotate(${f.ang} ${f.x} ${f.y})`} />
      ))}
    </g>
  );
}

const ROMANOS: [string, number][] = [['XII', 0], ['III', 90], ['VI', 180], ['IX', 270]];

function Relogio({ className }: { className?: string }) {
  const [agora, setAgora] = useState(() => new Date());
  useEffect(() => {
    const t = setInterval(() => setAgora(new Date()), 20_000);
    return () => clearInterval(t);
  }, []);
  const min = agora.getMinutes() + agora.getSeconds() / 60;
  const hora = (agora.getHours() % 12) + min / 60;
  const seg = agora.getSeconds();
  return (
    <svg viewBox="-135 -135 270 270" className={className} aria-hidden="true" focusable="false">
      <defs>
        <path id="ponto-arco-texto" d="M -106 0 A 106 106 0 0 1 106 0" />
      </defs>
      {/* Medalhão: aro duplo, inscrição em arco e louros. */}
      <circle r="100" className="ponto-relogio-aro-ouro" fill="none" />
      <circle r="112" className="ponto-relogio-aro-fino" fill="none" />
      <text className="ponto-relogio-inscricao"><textPath href="#ponto-arco-texto" startOffset="50%" textAnchor="middle">SIGEP · PONTO DIGITAL</textPath></text>
      <Louros />

      <circle r="96" className="ponto-relogio-aro" fill="none" />
      <circle r="58" className="ponto-relogio-aro-fino" fill="none" />
      {Array.from({ length: 60 }, (_, i) => {
        const forte = i % 5 === 0;
        const a = (i * 6 * Math.PI) / 180;
        const r1 = 91, r2 = forte ? 83 : 87.5;
        return (
          <line key={i} x1={r1 * Math.sin(a)} y1={-r1 * Math.cos(a)} x2={r2 * Math.sin(a)} y2={-r2 * Math.cos(a)}
            className={forte ? 'ponto-relogio-marca-forte' : 'ponto-relogio-marca'} />
        );
      })}
      {ROMANOS.map(([n, g]) => {
        const a = (g * Math.PI) / 180;
        return <text key={n} x={70 * Math.sin(a)} y={-70 * Math.cos(a)} className="ponto-relogio-numeral" textAnchor="middle" dominantBaseline="central">{n}</text>;
      })}
      <line y1="8" y2="-42" className="ponto-relogio-hora" transform={`rotate(${hora * 30})`} />
      <line y1="10" y2="-62" className="ponto-relogio-minuto" transform={`rotate(${min * 6})`} />
      <g className="ponto-relogio-seg" style={{ animationDelay: `-${seg}s` }}>
        <line y1="16" y2="-80" />
        <circle r="3.2" />
      </g>
      <circle r="2" className="ponto-relogio-centro" />
    </svg>
  );
}

/**
 * Versão "ancorada" para o computador: o leque SIGEP nasce da borda direita do
 * painel de ponto e o medalhão do relógio fica preso à borda esquerda por um
 * fio dourado com pino. Vão dentro da coluna do formulário (position: relative),
 * então rolam junto com o painel. No celular não aparecem (lá vale o fundo).
 */
export function LequeAncorado({ topo = '23rem' }: { topo?: string }) {
  return (
    <div aria-hidden="true" className="pointer-events-none absolute left-full -z-10 hidden -translate-y-1/2 lg:block"
      style={{ top: topo, height: 'min(36rem, calc((100vw - 32rem) / 2 * 1.3))' }}>
      {/* O vértice do leque (5% da largura do desenho) encosta na borda do painel. */}
      <div className="relative h-full aspect-[94/152] -translate-x-[5%]">
        <div className="ponto-rosacea absolute left-[5%] top-1/2 h-[135%] aspect-square -translate-x-1/2 -translate-y-1/2">
          <Guilloche aneis={12} raio={330} className="h-full w-full" />
        </div>
        <motion.div
          className="relative h-full w-full origin-[5%_50%]"
          animate={{ rotate: [-2.5, 2.5, -2.5], scale: [1, 1.02, 1] }}
          transition={{ duration: 10, repeat: Infinity, ease: 'easeInOut' }}
        >
          <MarcaAnimada atraso={250} className="ponto-marca h-full w-full" />
        </motion.div>
      </div>
    </div>
  );
}

export function MedalhaoAncorado({ topo = '21rem' }: { topo?: string }) {
  return (
    <div aria-hidden="true" className="pointer-events-none absolute right-full mr-14 -z-10 hidden -translate-y-1/2 lg:block"
      style={{ top: topo, width: 'min(26rem, calc((100vw - 32rem) / 2 - 6rem))' }}>
      <div className="ponto-relogio ponto-relogio-ancorado relative">
        <Relogio className="h-auto w-full" />
        {/* Fio dourado do aro (posição do III) até a borda do painel, com pino. */}
        <div className="ponto-fio absolute left-[87%] right-[-3.5rem] top-1/2 h-px -translate-y-1/2" />
        <div className="ponto-pino absolute right-[-3.5rem] top-1/2 h-3 w-3 -translate-y-1/2 translate-x-1/2 rounded-full" />
      </div>
    </div>
  );
}

export default function PageBackground({ ancorado = false }: { ancorado?: boolean }) {
  // Com `ancorado`, a tela desenha leque e medalhão presos ao painel no computador;
  // aqui ficam só para o celular.
  const soCelular = ancorado ? ' lg:hidden' : '';
  return (
    <div className="ponto-fundo fixed inset-0 -z-10 overflow-hidden" aria-hidden="true">
      {/* Grade fina, sumindo nas bordas. */}
      <div className="ponto-fundo-grade absolute inset-0" />

      {/* Arcos dourados finos atravessando a composição. */}
      <svg className={`ponto-arcos absolute inset-0 h-full w-full${soCelular}`} viewBox="0 0 1600 900" preserveAspectRatio="xMidYMid slice" fill="none">
        <circle cx="1330" cy="450" r="430" />
        <circle cx="1330" cy="450" r="560" strokeDasharray="2 10" />
        <circle cx="1330" cy="450" r="430" className="ponto-arco-brilho" pathLength={100} />
        <circle cx="250" cy="420" r="330" className="ponto-arco-brilho ponto-arco-brilho-2" pathLength={100} />
        <circle cx="250" cy="420" r="330" />
        <path d="M-50 820 C 420 640, 1100 980, 1650 700" strokeDasharray="1 7" />
      </svg>

      {/* Relógio com a hora real: à esquerda no computador; no celular, discreto no canto inferior. */}
      <div className={`ponto-relogio absolute left-[-26vw] bottom-[-8vh] w-[82vw] lg:bottom-auto lg:right-auto lg:left-[calc((100vw-32rem)/4)] lg:top-1/2 lg:w-[min(64vh,30rem,calc((100vw-32rem)/2-2.5rem))] lg:-translate-x-1/2 lg:-translate-y-1/2${soCelular}`}>
        <Relogio className="h-auto w-full" />
      </div>

      {/* Folhas nas cores do símbolo subindo devagar. */}
      {FOLHAS.map((f, i) => (
        <motion.svg
          key={i}
          viewBox="0 0 81 22"
          className={`ponto-folha absolute bottom-0 ${f.mob ? '' : 'hidden lg:block'}`}
          style={{ left: `${f.x}%`, width: f.w }}
          initial={{ y: '10vh', rotate: 0, opacity: 0 }}
          animate={{ y: ['10vh', '-110vh'], rotate: [0, f.giro], opacity: [0, 1, 1, 0] }}
          transition={{ duration: f.dur, delay: f.atraso, repeat: Infinity, ease: 'linear' }}
        >
          <path d={FOLHA} fill={CORES[f.cor]} />
        </motion.svg>
      ))}

      {/* Composição do símbolo: à direita no computador; no celular, no alto, ao lado do título. */}
      <div className={`absolute right-[6vw] top-[calc(4rem+2.5vh)] h-[12.5vh] lg:bottom-auto lg:right-[-3%] lg:top-1/2 lg:h-[min(78vh,46rem)] lg:-translate-y-1/2 lg:translate-x-0 lg:opacity-100 xl:right-[3%]${soCelular}`}>
        <div className="relative h-full aspect-[94/152]">
          <div className="ponto-rosacea absolute left-1/2 top-1/2 h-[190%] aspect-square -translate-x-1/2 -translate-y-1/2">
            <Guilloche aneis={12} raio={330} className="h-full w-full" />
          </div>
          <motion.div
            className="relative h-full w-full"
            animate={{ y: [0, -16, 0], rotate: [-1.5, 1.5, -1.5] }}
            transition={{ y: { duration: 9, repeat: Infinity, ease: 'easeInOut' }, rotate: { duration: 14, repeat: Infinity, ease: 'easeInOut' } }}
          >
            <MarcaAnimada atraso={250} className="ponto-marca h-full w-full" />
          </motion.div>
        </div>
      </div>

      {/* Fio dourado no rodapé. */}
      <div className="absolute inset-x-0 bottom-0 h-px bg-gradient-to-r from-transparent via-[hsl(214_16%_62%/0.45)] to-transparent" />
    </div>
  );
}
