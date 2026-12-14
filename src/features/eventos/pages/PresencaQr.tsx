import { useEffect, useRef } from 'react';
import { Link, useParams, useSearchParams } from 'react-router-dom';
import { motion } from 'framer-motion';
import { Button } from '@/components/ui/button';
import CentralLayout, { EASE } from '@/features/protocolos/layouts/CentralLayout';
import Selo from '@/features/protocolos/components/identidade/Selo';
import { useCheckinQr } from '../api/eventos';

/** Destino do QR do telão (lido pela câmera do celular): registra a presença e mostra o resultado. */
export default function PresencaQr() {
  const { id = '' } = useParams();
  const [params] = useSearchParams();
  const codigo = (params.get('c') ?? '').toLowerCase();
  const checkin = useCheckinQr();
  const feito = useRef(false);
  useEffect(() => {
    if (feito.current || !id || !codigo) return;
    feito.current = true;
    checkin.mutate({ id, codigo });
  }, [id, codigo, checkin]);

  const ok = checkin.isSuccess && checkin.data.ok;
  return (
    <CentralLayout>
      <motion.div initial={{ opacity: 0, y: 10 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.5, ease: EASE }}
        className="mx-auto flex max-w-md flex-col items-center rounded-md border border-border bg-card px-6 py-10 text-center">
        {checkin.isPending || checkin.isIdle ? (
          <><span className="h-10 w-10 animate-spin rounded-full border-2 border-primary/20 border-t-primary" /><p className="mt-4 text-sm text-muted-foreground">Registrando sua presença…</p></>
        ) : ok ? (
          <>
            <Selo texto={checkin.data.ja_presente ? 'Presença já registrada' : 'Presença confirmada'} className="h-36 w-36" />
            <h1 className="inst-title mt-5 text-2xl">{checkin.data.ja_presente ? 'Você já estava na lista' : 'Presença confirmada'}</h1>
            <p className="mt-1 text-sm text-muted-foreground">{checkin.data.mensagem}</p>
          </>
        ) : (
          <>
            <Selo texto="Presença não registrada" tom="ambar" icone="alerta" className="h-32 w-32" />
            <h1 className="inst-title mt-5 text-2xl">Não foi possível registrar</h1>
            <p className="mt-1 text-sm text-muted-foreground">{checkin.isError ? (checkin.error as Error).message : checkin.data?.mensagem}</p>
          </>
        )}
        <Button asChild variant="outline" className="mt-8 rounded-md"><Link to={`/conecta/eventos/${id}`}>Ver o evento</Link></Button>
      </motion.div>
    </CentralLayout>
  );
}
