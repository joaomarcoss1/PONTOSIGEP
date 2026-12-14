import { ShieldCheck } from 'lucide-react';
import CentralLayout from '@/features/protocolos/layouts/CentralLayout';
import { QrPessoal } from '../components/QrPessoal';

/** QR pessoal para a equipe registrar presença na entrada dos eventos. */
export default function MeuQr() {
  return (
    <CentralLayout titulo="Meu QR de presença" subtitulo="Mostre este código na entrada do evento. Ele muda a cada 30 segundos e não pode ser reaproveitado por print.">
      <div className="mx-auto max-w-md rounded-md border border-border bg-card px-6 py-8 inst-entrar">
        <QrPessoal />
        <p className="mt-6 flex items-start gap-2 border-t border-border pt-4 text-xs text-muted-foreground">
          <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-[hsl(var(--inst-verde))]" />
          Aumente o brilho da tela para facilitar a leitura. Se a equipe não conseguir ler, você também pode ler o QR exibido no telão do evento.
        </p>
      </div>
    </CentralLayout>
  );
}
