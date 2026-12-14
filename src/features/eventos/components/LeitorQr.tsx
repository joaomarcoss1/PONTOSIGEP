import { useEffect, useRef, useState } from 'react';
import jsQR from 'jsqr';
import { CameraOff, SwitchCamera } from 'lucide-react';
import { Button } from '@/components/ui/button';

interface Props { onLeitura: (texto: string) => void; pausado?: boolean }

/**
 * Leitor de QR pela câmera. Usa BarcodeDetector quando o navegador tem (Chrome/Android) e jsQR nos demais
 * (Safari/iPhone). Ignora a mesma leitura repetida por 3 s para não registrar duas vezes.
 */
export function LeitorQr({ onLeitura, pausado = false }: Props) {
  const video = useRef<HTMLVideoElement>(null);
  const canvas = useRef<HTMLCanvasElement>(null);
  const ultimo = useRef<{ t: string; em: number }>({ t: '', em: 0 });
  const cb = useRef(onLeitura);
  cb.current = onLeitura;
  const pausa = useRef(pausado);
  pausa.current = pausado;
  const [erro, setErro] = useState<string | null>(null);
  const [frente, setFrente] = useState(false);

  useEffect(() => {
    let stream: MediaStream | null = null;
    let raf = 0;
    let vivo = true;
    const Detector = (window as unknown as { BarcodeDetector?: new (o: { formats: string[] }) => { detect: (v: HTMLVideoElement) => Promise<{ rawValue: string }[]> } }).BarcodeDetector;
    const detector = Detector ? new Detector({ formats: ['qr_code'] }) : null;

    async function iniciar() {
      try {
        stream = await navigator.mediaDevices.getUserMedia({ video: { facingMode: frente ? 'user' : 'environment', width: { ideal: 1280 }, height: { ideal: 720 } }, audio: false });
        if (!vivo || !video.current) return;
        video.current.srcObject = stream;
        await video.current.play();
        setErro(null);
        laco();
      } catch {
        setErro('Não foi possível abrir a câmera. Permita o acesso à câmera nas configurações do navegador.');
      }
    }
    function entregar(t: string) {
      const agora = Date.now();
      if (t === ultimo.current.t && agora - ultimo.current.em < 3000) return;
      ultimo.current = { t, em: agora };
      if (navigator.vibrate) navigator.vibrate(60);
      cb.current(t);
    }
    async function laco() {
      if (!vivo) return;
      const v = video.current;
      if (v && v.readyState >= 2 && !pausa.current) {
        try {
          if (detector) {
            const r = await detector.detect(v);
            if (r[0]?.rawValue) entregar(r[0].rawValue);
          } else if (canvas.current) {
            const c = canvas.current;
            const escala = Math.min(1, 640 / v.videoWidth);
            c.width = Math.round(v.videoWidth * escala);
            c.height = Math.round(v.videoHeight * escala);
            const ctx = c.getContext('2d', { willReadFrequently: true });
            if (ctx) {
              ctx.drawImage(v, 0, 0, c.width, c.height);
              const img = ctx.getImageData(0, 0, c.width, c.height);
              const r = jsQR(img.data, img.width, img.height, { inversionAttempts: 'dontInvert' });
              if (r?.data) entregar(r.data);
            }
          }
        } catch { /* quadro ilegível: tenta o próximo */ }
      }
      raf = window.setTimeout(() => requestAnimationFrame(laco), 120) as unknown as number;
    }
    void iniciar();
    return () => { vivo = false; clearTimeout(raf); stream?.getTracks().forEach((t) => t.stop()); };
  }, [frente]);

  if (erro) {
    return (
      <div className="flex aspect-square w-full flex-col items-center justify-center gap-3 rounded-md border border-dashed border-border p-6 text-center text-sm text-muted-foreground">
        <CameraOff className="h-8 w-8" />{erro}
      </div>
    );
  }
  return (
    <div className="relative aspect-square w-full overflow-hidden rounded-md bg-black">
      <video ref={video} muted playsInline className="h-full w-full object-cover" />
      <canvas ref={canvas} className="hidden" />
      {/* Moldura de mira com cantos dourados e linha de varredura */}
      <div className="pointer-events-none absolute inset-[14%]">
        {['left-0 top-0 border-l-[3px] border-t-[3px]', 'right-0 top-0 border-r-[3px] border-t-[3px]', 'bottom-0 left-0 border-b-[3px] border-l-[3px]', 'bottom-0 right-0 border-b-[3px] border-r-[3px]'].map((c) => (
          <span key={c} className={`absolute h-8 w-8 rounded-[3px] border-[hsl(214_16%_67%)] ${c}`} />
        ))}
        {!pausado && <span className="inst-varredura absolute inset-x-2 h-0.5 bg-[hsl(214_16%_67%)] shadow-[0_0_12px_hsl(214_16%_67%)]" />}
      </div>
      <Button type="button" size="icon" variant="secondary" onClick={() => setFrente((f) => !f)} aria-label="Trocar câmera"
        className="absolute bottom-3 right-3 h-10 w-10 rounded-full bg-black/50 text-white hover:bg-black/70">
        <SwitchCamera className="h-5 w-5" />
      </Button>
    </div>
  );
}
