import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import { ArrowRight, CalendarDays, ChevronRight, FilePlus2, FolderOpen, QrCode } from 'lucide-react';
import CentralLayout, { EASE } from '@/features/protocolos/layouts/CentralLayout';
import { useMeusProtocolos } from '@/features/protocolos/api/protocolos';
import { StatusBadge, PrazoBadge } from '@/features/protocolos/components/Badges';
import { Secao } from '@/features/protocolos/components/Secao';
import { STATUS_FINAIS, dataBR } from '@/features/protocolos/lib/rotulos';
import { useCredencialQr, useEventos } from '@/features/eventos/api/eventos';
import { CapaEvento } from '@/features/eventos/components/CapaEvento';
import { periodo } from '@/features/eventos/lib/datas';
import { InstalarApp } from '../components/InstalarApp';

const ATALHOS = [
  { to: '/conecta/protocolos/novo', titulo: 'Novo protocolo', texto: '2ª chamada, TCC, abono, horas…', icon: FilePlus2 },
  { to: '/conecta/qr', titulo: 'Meu QR', texto: 'Presença nos eventos', icon: QrCode },
  { to: '/conecta/eventos', titulo: 'Eventos', texto: 'Inscrições e certificados', icon: CalendarDays },
  { to: '/conecta/documentos', titulo: 'Documentos', texto: 'Comprovantes e certificados', icon: FolderOpen },
];

function saudacao() {
  const h = Number(new Intl.DateTimeFormat('pt-BR', { timeZone: 'America/Fortaleza', hour: 'numeric', hourCycle: 'h23' }).format(new Date()));
  return h < 12 ? 'Bom dia' : h < 18 ? 'Boa tarde' : 'Boa noite';
}

/** Painel inicial do aluno no SIGEP Conecta. */
export default function Inicio() {
  const { data: cred } = useCredencialQr();
  const { data: protocolos = [] } = useMeusProtocolos();
  const { data: eventos = [] } = useEventos();
  const andamento = protocolos.filter((p) => !STATUS_FINAIS.includes(p.status)).slice(0, 4);
  const agora = Date.now();
  const proximos = eventos.filter((e) => e.status === 'publicado' && new Date(e.fim).getTime() > agora)
    .sort((a, b) => a.inicio.localeCompare(b.inicio)).slice(0, 3);
  const primeiroNome = cred?.nome?.split(' ')[0];

  return (
    <CentralLayout>
      <div className="mb-8">
        <p className="inst-kicker">{saudacao()}{primeiroNome ? `, ${primeiroNome}` : ''}</p>
        <h1 className="inst-title mt-1 text-[30px] leading-tight sm:text-[36px]">Seu espaço na SIGEP</h1>
        <motion.span aria-hidden="true" className="mt-4 block h-0.5 w-12 origin-left bg-[hsl(214_16%_64%)]" initial={{ scaleX: 0 }} animate={{ scaleX: 1 }} transition={{ duration: 0.7, delay: 0.15, ease: EASE }} />
      </div>

      <nav aria-label="Atalhos" className="mb-8 grid grid-cols-2 gap-3 lg:grid-cols-4">
        {ATALHOS.map((a, i) => (
          <motion.div key={a.to} initial={{ opacity: 0, y: 12 }} animate={{ opacity: 1, y: 0 }} transition={{ delay: 0.05 * i, duration: 0.5, ease: EASE }}>
            <Link to={a.to} className="group flex h-full flex-col gap-3 rounded-md border border-border bg-card p-4 transition-all duration-300 hover:-translate-y-0.5 hover:border-[hsl(var(--inst-verde)/0.4)] hover:shadow-[0_12px_30px_-16px_hsl(218_40%_15%/0.35)]">
              <span className="flex h-10 w-10 items-center justify-center rounded-md bg-[hsl(var(--inst-verde))] text-white transition-transform duration-300 group-hover:scale-105">
                <a.icon className="h-5 w-5" />
              </span>
              <span>
                <span className="flex items-center gap-1 font-semibold">{a.titulo}<ArrowRight className="h-3.5 w-3.5 opacity-0 transition-all duration-300 group-hover:translate-x-0.5 group-hover:opacity-100" /></span>
                <span className="block text-xs text-muted-foreground">{a.texto}</span>
              </span>
            </Link>
          </motion.div>
        ))}
      </nav>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1fr)]">
        <Secao titulo="Protocolos em andamento" acao={<Link to="/conecta/protocolos" className="text-xs text-muted-foreground hover:text-foreground">Ver todos</Link>} semCorpo>
          {andamento.length === 0 ? (
            <p className="px-5 py-8 text-sm text-muted-foreground">Nenhum pedido em andamento. <Link to="/conecta/protocolos/novo" className="inst-link">Abrir um protocolo</Link></p>
          ) : (
            <ul className="inst-list">
              {andamento.map((p) => (
                <li key={p.id}>
                  <Link to={`/conecta/protocolos/${p.id}`} className="inst-row group">
                    <span className="min-w-0 flex-1">
                      <span className="block truncate font-medium">{p.protocolo_tipos?.nome ?? p.tipo_id}</span>
                      <span className="block text-xs text-muted-foreground">Nº {p.numero} · {dataBR(p.aberto_em)}</span>
                      <span className="mt-1.5 flex flex-wrap gap-1.5"><StatusBadge status={p.status} />{p.status === 'aguardando_aluno' && <PrazoBadge status={p.status} prazo={p.prazo_resposta_em} />}</span>
                    </span>
                    <ChevronRight className="h-4 w-4 text-muted-foreground transition-transform group-hover:translate-x-0.5" />
                  </Link>
                </li>
              ))}
            </ul>
          )}
        </Secao>

        <Secao titulo="Próximos eventos" acao={<Link to="/conecta/eventos" className="text-xs text-muted-foreground hover:text-foreground">Ver todos</Link>} semCorpo>
          {proximos.length === 0 ? (
            <p className="px-5 py-8 text-sm text-muted-foreground">Nenhum evento agendado por enquanto.</p>
          ) : (
            <ul className="inst-list">
              {proximos.map((e) => (
                <li key={e.id}>
                  <Link to={`/conecta/eventos/${e.id}`} className="inst-row group">
                    <CapaEvento banner={e.banner_path} inicio={e.inicio} data={false} className="w-24 shrink-0 rounded-sm sm:w-28" />
                    <span className="min-w-0 flex-1">
                      <span className="block truncate font-medium">{e.titulo}</span>
                      <span className="block text-xs text-muted-foreground">{periodo(e.inicio, e.fim)}</span>
                      {e.minha?.status === 'inscrito' && <span className="mt-1 inline-block text-[11px] font-semibold uppercase tracking-wide text-[hsl(var(--inst-verde))] dark:text-primary">Inscrito</span>}
                    </span>
                    <ChevronRight className="h-4 w-4 text-muted-foreground transition-transform group-hover:translate-x-0.5" />
                  </Link>
                </li>
              ))}
            </ul>
          )}
        </Secao>
      </div>

      <InstalarApp variante="bloco" className="mt-6" />
    </CentralLayout>
  );
}
