import { Link } from 'react-router-dom';
import { Plus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import CentralLayout from '@/features/protocolos/layouts/CentralLayout';
import { Carregando, Erro, Vazio } from '@/features/protocolos/components/Estados';
import { useEventos } from '../api/eventos';
import { EventoCard } from '../components/EventoCard';

/** Eventos para a equipe: rascunhos, publicados e encerrados. */
export default function EquipeEventos() {
  const { data = [], isLoading, error } = useEventos();
  const ordenados = [...data].sort((a, b) => b.inicio.localeCompare(a.inicio));
  return (
    <CentralLayout titulo="Eventos institucionais" subtitulo="Crie o evento, publique para os cursos, faça a chamada por QR e libere os certificados.">
      <div className="mb-6 flex justify-end">
        <Button asChild className="rounded-md"><Link to="/conecta/equipe/eventos/novo"><Plus className="h-4 w-4" /> Novo evento</Link></Button>
      </div>
      {isLoading ? <Carregando /> : error ? <Erro erro={error} /> : !ordenados.length ? (
        <Vazio texto="Nenhum evento criado ainda." />
      ) : (
        <div className="grid grid-cols-1 gap-5 sm:grid-cols-2 lg:grid-cols-3">
          {ordenados.map((e, i) => <EventoCard key={e.id} e={e} indice={i} href={`/conecta/equipe/eventos/${e.id}`} />)}
        </div>
      )}
    </CentralLayout>
  );
}
