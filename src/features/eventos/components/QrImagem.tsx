import { useEffect, useState } from 'react';
import QRCode from 'qrcode';
import { cn } from '@/lib/utils';

/** QR em SVG nítido (qualquer tamanho), cores institucionais. */
export function QrImagem({ texto, className, claro = '#ffffff', escuro = '#0b1f3f' }: { texto: string; className?: string; claro?: string; escuro?: string }) {
  const [svg, setSvg] = useState('');
  useEffect(() => {
    let vivo = true;
    QRCode.toString(texto, { type: 'svg', errorCorrectionLevel: 'M', margin: 1, color: { dark: escuro, light: claro } })
      .then((s) => vivo && setSvg(s)).catch(() => undefined);
    return () => { vivo = false; };
  }, [texto, claro, escuro]);
  return <div role="img" aria-label="QR Code" className={cn('[&>svg]:h-full [&>svg]:w-full', className)} dangerouslySetInnerHTML={{ __html: svg }} />;
}
