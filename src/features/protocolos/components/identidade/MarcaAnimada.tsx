import { cn } from '@/lib/utils';
import { BARRAS_SIGEP, CORES_SIGEP } from '@/components/MarcaSigep';

/**
 * Símbolo SIGEP animado: as cinco barras sobem uma a uma a partir da base.
 * `mono` usa currentColor. `atraso` em ms. Respeita prefers-reduced-motion (via CSS).
 */
export default function MarcaAnimada({ className, mono = false, atraso = 0, animar = true }: {
  className?: string; mono?: boolean; atraso?: number; animar?: boolean;
}) {
  return (
    <svg viewBox="10 -26 94 152" className={cn('overflow-visible', className)} aria-hidden="true" focusable="false">
      {BARRAS_SIGEP.map((b, i) => (
        <rect key={b.x} x={b.x} y={b.y} width={14} height={b.h} rx={4} fill={mono ? 'currentColor' : CORES_SIGEP[i]}
          className={animar ? 'inst-folha' : undefined}
          style={animar ? { animationDelay: `${atraso + i * 85}ms` } : undefined} />
      ))}
    </svg>
  );
}
