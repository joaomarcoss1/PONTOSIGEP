/** Símbolo do SIGEP (cinco barras ascendentes), em vetor para fundos escuros. */
export const BARRAS_SIGEP = [
  { x: 14, y: 70, h: 52 },
  { x: 32, y: 44, h: 78 },
  { x: 50, y: 18, h: 104 },
  { x: 68, y: -6, h: 128 },
  { x: 86, y: -22, h: 144 },
];
export const CORES_SIGEP = ['#1F5FA8', '#3B82C4', '#7FB8E6', '#B4C0CE', '#E2E7ED'];

export default function MarcaSigep({ className, mono }: { className?: string; mono?: boolean }) {
  return (
    <svg viewBox="10 -26 94 152" className={className} aria-hidden="true" focusable="false">
      {BARRAS_SIGEP.map((b, i) => (
        <rect key={b.x} x={b.x} y={b.y} width={14} height={b.h} rx={4} fill={mono ? 'currentColor' : CORES_SIGEP[i]} />
      ))}
    </svg>
  );
}
