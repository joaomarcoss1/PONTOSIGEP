import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import { Award, CheckCircle2, Clock, MapPin } from 'lucide-react';
import { EASE } from '@/features/protocolos/layouts/CentralLayout';
import { brl, type Evento } from '../api/eventos';
import { CapaEvento } from './CapaEvento';
import { periodo } from '../lib/datas';

/** Cartão de evento (o banner é o conteúdo: aqui o cartão com imagem faz sentido). */
export function EventoCard({ e, href, indice = 0 }: { e: Evento; href: string; indice?: number }) {
  const presente = e.minha?.presente;
  const inscrito = e.minha?.status === 'inscrito';
  return (
    <motion.div initial={{ opacity: 0, y: 14 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: Math.min(indice, 8) * 0.05, duration: 0.5, ease: EASE }}>
      <Link to={href} className="group flex h-full flex-col overflow-hidden rounded-md border border-border bg-card transition-all duration-300 hover:-translate-y-0.5 hover:border-[hsl(var(--inst-verde)/0.4)] hover:shadow-[0_16px_36px_-18px_hsl(218_40%_15%/0.45)]">
        <CapaEvento banner={e.banner_path} inicio={e.inicio} titulo={e.titulo} />
        <div className="flex flex-1 flex-col gap-2 p-4">
          <h3 className="inst-title text-lg leading-snug">{e.titulo}</h3>
          {e.resumo && <p className="line-clamp-2 text-sm text-muted-foreground">{e.resumo}</p>}
          <div className="mt-auto space-y-1 pt-2 text-xs text-muted-foreground">
            <p className="flex items-center gap-1.5"><Clock className="h-3.5 w-3.5" />{periodo(e.inicio, e.fim)}</p>
            {e.local && <p className="flex items-center gap-1.5"><MapPin className="h-3.5 w-3.5" />{e.local}</p>}
          </div>
          <div className="flex flex-wrap gap-1.5 pt-1">
            {e.status === 'cancelado' && <span className="rounded-sm bg-destructive/10 px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide text-destructive">Cancelado</span>}
            {e.status === 'rascunho' && <span className="rounded-sm bg-muted px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide text-muted-foreground">Rascunho</span>}
            {presente ? (
              <span className="inline-flex items-center gap-1 rounded-sm bg-emerald-100 px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide text-emerald-900 dark:bg-emerald-950 dark:text-emerald-200"><CheckCircle2 className="h-3 w-3" /> Presente</span>
            ) : inscrito && (e.valor > 0 && e.minha?.pagamento_status !== 'aprovado'
              ? <span className="rounded-sm bg-amber-100 px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide text-amber-900 dark:bg-amber-950 dark:text-amber-200">{e.minha?.pagamento_status === 'em_analise' ? 'Pagamento em análise' : 'Pagamento pendente'}</span>
              : <span className="rounded-sm bg-[hsl(var(--inst-verde)/0.1)] px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide text-[hsl(var(--inst-verde))] dark:text-primary">{e.valor > 0 ? 'Ingresso' : 'Inscrito'}</span>)}
            {e.valor > 0 && !inscrito && <span className="rounded-sm bg-muted px-2 py-0.5 text-[11px] font-semibold text-foreground/80">{brl(e.valor)}</span>}
            {presente && e.certificados_liberados_em && <span className="inline-flex items-center gap-1 rounded-sm bg-[hsl(214_16%_64%/0.15)] px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide text-[hsl(202_80%_32%)] dark:text-[hsl(214_16%_77%)]"><Award className="h-3 w-3" /> Certificado</span>}
            {e.carga_horaria > 0 && <span className="rounded-sm bg-muted px-2 py-0.5 text-[11px] font-medium text-muted-foreground">{e.carga_horaria} h</span>}
          </div>
        </div>
      </Link>
    </motion.div>
  );
}
