import { useMemo, useState } from 'react';
import CentralLayout from '@/features/protocolos/layouts/CentralLayout';
import { Carregando, Erro, Vazio } from '@/features/protocolos/components/Estados';
import { cn } from '@/lib/utils';
import { useEventos } from '../api/eventos';
import { EventoCard } from '../components/EventoCard';

type Aba = 'proximos' | 'meus' | 'anteriores';

/** Eventos institucionais visíveis para o curso do aluno. */
export default function Eventos() {
  const { data = [], isLoading, error } = useEventos();
  const [aba, setAba] = useState<Aba>('proximos');
  const agora = Date.now();
  const grupos = useMemo(() => ({
    proximos: data.filter((e) => e.status === 'publicado' && new Date(e.fim).getTime() >= agora).sort((a, b) => a.inicio.localeCompare(b.inicio)),
    meus: data.filter((e) => e.minha && (e.minha.status === 'inscrito' || e.minha.presente)),
    anteriores: data.filter((e) => e.status !== 'publicado' || new Date(e.fim).getTime() < agora),
  }), [data, agora]);
  const lista = grupos[aba];
  return (
    <CentralLayout titulo="Eventos" subtitulo="Palestras, semanas acadêmicas e atividades da SIGEP. Inscreva-se, registre presença e baixe seu certificado.">
      <div role="tablist" aria-label="Filtrar eventos" className="mb-6 flex gap-1 border-b border-border">
        {([['proximos', 'Próximos'], ['meus', 'Minhas inscrições'], ['anteriores', 'Anteriores']] as const).map(([v, r]) => (
          <button key={v} role="tab" aria-selected={aba === v} onClick={() => setAba(v)}
            className={cn('-mb-px border-b-2 px-3 py-2.5 text-sm transition-colors', aba === v ? 'border-[hsl(214_16%_62%)] font-semibold' : 'border-transparent text-muted-foreground hover:text-foreground')}>
            {r} <span className="ml-1 tabular-nums text-muted-foreground">{grupos[v].length}</span>
          </button>
        ))}
      </div>
      {isLoading ? <Carregando /> : error ? <Erro erro={error} /> : !lista.length ? (
        <Vazio texto={aba === 'proximos' ? 'Nenhum evento agendado por enquanto. Você será avisado quando houver.' : aba === 'meus' ? 'Você ainda não se inscreveu em nenhum evento.' : 'Nenhum evento anterior.'} />
      ) : (
        <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {lista.map((e, i) => <EventoCard key={e.id} e={e} indice={i} href={`/conecta/eventos/${e.id}`} />)}
        </div>
      )}
    </CentralLayout>
  );
}
