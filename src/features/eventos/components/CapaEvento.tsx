import { cn } from '@/lib/utils';
import Guilloche from '@/features/protocolos/components/identidade/Guilloche';
import MarcaSigep from '@/components/MarcaSigep';
import { bannerUrl } from '../api/eventos';
import { diaNumero, mesCurto } from '../lib/datas';

/** Capa 16:9 do evento: banner enviado ou, sem banner, composição institucional (rosácea + leque). */
export function CapaEvento({ banner, inicio, className, data = true, titulo }: { banner: string | null; inicio: string; className?: string; data?: boolean; titulo?: string }) {
  const url = bannerUrl(banner);
  return (
    <div className={cn('relative aspect-[16/9] w-full overflow-hidden bg-[hsl(218_62%_11%)]', className)}>
      {url ? (
        <img src={url} alt={titulo ? `Banner: ${titulo}` : ''} loading="lazy" className="h-full w-full object-cover transition-transform duration-700 ease-out group-hover:scale-[1.04]" />
      ) : (
        <div aria-hidden="true" className="inst-bar absolute inset-0">
          <Guilloche aneis={7} raio={220} desenhar={false} className="absolute -right-24 -top-24 h-[28rem] w-[28rem] max-w-none" />
          <MarcaSigep mono className="absolute -bottom-10 left-6 h-44 text-white opacity-[0.08]" />
        </div>
      )}
      {data && (
        <div className="absolute left-3 top-3 flex w-12 flex-col items-center overflow-hidden rounded-md bg-white text-[hsl(218_62%_11%)] shadow-md">
          <span className="w-full bg-[hsl(214_16%_62%)] py-0.5 text-center text-[9px] font-bold tracking-widest text-[hsl(218_62%_11%)]">{mesCurto(inicio)}</span>
          <span className="py-0.5 font-['Source_Serif_4',Georgia,serif] text-xl font-bold leading-none">{diaNumero(inicio)}</span>
        </div>
      )}
    </div>
  );
}
