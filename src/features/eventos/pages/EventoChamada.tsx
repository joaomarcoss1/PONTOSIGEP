import { useMemo, useRef, useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { AnimatePresence, motion } from 'framer-motion';
import { AlertTriangle, CheckCircle2, ChevronLeft, Download, Search, UserPlus } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import { useToast } from '@/hooks/use-toast';
import { cn } from '@/lib/utils';
import CentralLayout from '@/features/protocolos/layouts/CentralLayout';
import { Erro } from '@/features/protocolos/components/Estados';
import { buscarAluno, useChamada, useCheckinEquipe, useEvento, useMarcarPresenca, type ResultadoCheckin } from '../api/eventos';
import { LeitorQr } from '../components/LeitorQr';
import { hora } from '../lib/datas';

const MODO = { equipe: 'QR do aluno', qr_evento: 'QR do telão', manual: 'Manual' } as const;
type Filtro = 'todos' | 'presentes' | 'ausentes';

function exportarCsv(titulo: string, linhas: { nome: string; matricula: string; curso: string; presente: boolean; checkin_em: string | null; checkin_modo: string | null }[]) {
  const esc = (v: string) => `"${v.replace(/"/g, '""')}"`;
  const csv = ['Nome;Matrícula;Curso;Presente;Horário;Forma']
    .concat(linhas.map((l) => [esc(l.nome), esc(l.matricula), esc(l.curso), l.presente ? 'Sim' : 'Não', l.checkin_em ? hora(l.checkin_em) : '', l.checkin_modo ?? ''].join(';')))
    .join('\n');
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob(['﻿' + csv], { type: 'text/csv;charset=utf-8' }));
  a.download = `Chamada - ${titulo}.csv`;
  a.click();
}

/** Chamada do evento: leitor do QR pessoal + lista com marcação manual e inclusão de quem não se inscreveu. */
export default function EventoChamada() {
  const { id } = useParams();
  const { data: e } = useEvento(id);
  const { data: lista = [], error } = useChamada(id);
  const checkin = useCheckinEquipe(id);
  const marcar = useMarcarPresenca(id);
  const { toast } = useToast();
  const [ultimo, setUltimo] = useState<ResultadoCheckin | null>(null);
  const [busca, setBusca] = useState('');
  const [filtro, setFiltro] = useState<Filtro>('todos');
  const [resultados, setResultados] = useState<{ id: string; nome: string; matricula: string; curso: string }[]>([]);
  const timer = useRef<number>();

  const presentes = lista.filter((l) => l.presente).length;
  const visiveis = useMemo(() => {
    const t = busca.trim().toLowerCase();
    return lista.filter((l) => (filtro === 'todos' || (filtro === 'presentes' ? l.presente : !l.presente))
      && (!t || l.nome.toLowerCase().includes(t) || l.matricula.toLowerCase().startsWith(t)));
  }, [lista, busca, filtro]);

  function leitura(texto: string) {
    checkin.mutate(texto.trim(), {
      onSuccess: (r) => { setUltimo(r); if (navigator.vibrate && !r.ok) navigator.vibrate([80, 60, 80]); },
      onError: (x) => setUltimo({ ok: false, mensagem: (x as Error).message }),
    });
  }

  function pesquisar(v: string) {
    setBusca(v);
    clearTimeout(timer.current);
    if (v.trim().length < 2) { setResultados([]); return; }
    timer.current = window.setTimeout(async () => {
      try {
        const r = await buscarAluno(v);
        const ids = new Set(lista.map((l) => l.aluno_id));
        setResultados(r.filter((a) => !ids.has(a.id)));
      } catch { setResultados([]); }
    }, 300);
  }

  return (
    <CentralLayout titulo="Chamada" subtitulo={e ? `${e.titulo} · ${presentes} presente(s) de ${lista.length} na lista` : undefined}>
      <Link to={`/conecta/equipe/eventos/${id}`} className="-mt-2 mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"><ChevronLeft className="h-4 w-4" /> Evento</Link>
      {error && <Erro erro={error} />}
      <div className="grid grid-cols-1 gap-6 lg:grid-cols-[24rem_minmax(0,1fr)]">
        <div className="space-y-4 lg:sticky lg:top-28 lg:self-start">
          {e && !e.checkin_aberto && <p className="rounded-md border border-amber-300 bg-amber-50 px-3 py-2 text-sm text-amber-900 dark:border-amber-800 dark:bg-amber-950 dark:text-amber-100">A lista de presença está fechada agora (abre {e.checkin_abre_min} min antes do início).</p>}
          {e?.checkin_equipe ? <LeitorQr onLeitura={leitura} pausado={checkin.isPending} /> : <p className="text-sm text-muted-foreground">Este evento usa só o QR do telão.</p>}
          <AnimatePresence mode="wait">
            {ultimo && (
              <motion.div key={(ultimo.aluno?.matricula ?? '') + ultimo.mensagem} initial={{ opacity: 0, y: 8, scale: 0.98 }} animate={{ opacity: 1, y: 0, scale: 1 }} exit={{ opacity: 0 }}
                className={cn('flex items-start gap-3 rounded-md border p-4', ultimo.ok ? 'border-emerald-300 bg-emerald-50 dark:border-emerald-800 dark:bg-emerald-950/50' : 'border-destructive/40 bg-destructive/5')}>
                {ultimo.ok ? <CheckCircle2 className="h-7 w-7 shrink-0 text-emerald-600" /> : <AlertTriangle className="h-7 w-7 shrink-0 text-destructive" />}
                <div className="min-w-0">
                  {ultimo.aluno && <p className="text-lg font-semibold leading-tight">{ultimo.aluno.nome}</p>}
                  {ultimo.aluno && <p className="text-xs text-muted-foreground">{ultimo.aluno.matricula} · {ultimo.aluno.curso}</p>}
                  <p className={cn('mt-1 text-sm', !ultimo.ok && 'text-destructive')}>{ultimo.mensagem}</p>
                </div>
              </motion.div>
            )}
          </AnimatePresence>
        </div>

        <section className="inst-section">
          <header className="inst-section-head flex-wrap">
            <div className="relative min-w-[12rem] flex-1">
              <Search className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
              <Input value={busca} onChange={(x) => pesquisar(x.target.value)} placeholder="Buscar por nome ou matrícula" className="inst-field h-10 pl-9" aria-label="Buscar aluno" />
            </div>
            <div className="flex items-center gap-1">
              {(['todos', 'presentes', 'ausentes'] as Filtro[]).map((f) => (
                <button key={f} type="button" onClick={() => setFiltro(f)} className={cn('rounded-md px-2.5 py-1.5 text-xs capitalize', filtro === f ? 'bg-[hsl(var(--inst-verde))] text-white' : 'text-muted-foreground hover:bg-muted')}>{f}</button>
              ))}
              <Button type="button" variant="ghost" size="sm" className="rounded-md" onClick={() => e && exportarCsv(e.titulo, lista)} aria-label="Exportar CSV"><Download className="h-4 w-4" /></Button>
            </div>
          </header>
          {resultados.length > 0 && (
            <ul className="border-b border-border bg-[hsl(214_16%_64%/0.06)]">
              {resultados.map((a) => (
                <li key={a.id} className="flex items-center gap-3 px-5 py-2.5 text-sm">
                  <span className="min-w-0 flex-1"><b>{a.nome}</b> <span className="text-muted-foreground">· {a.matricula} · {a.curso}</span></span>
                  <Button size="sm" variant="outline" className="rounded-md" disabled={marcar.isPending}
                    onClick={() => marcar.mutate({ aluno: a.id, presente: true }, { onSuccess: (r) => { toast({ title: r.mensagem, variant: r.ok ? 'default' : 'destructive' }); if (r.ok) setResultados((x) => x.filter((y) => y.id !== a.id)); }, onError: (x) => toast({ title: (x as Error).message, variant: 'destructive' }) })}>
                    <UserPlus className="h-4 w-4" /> Marcar presente
                  </Button>
                </li>
              ))}
            </ul>
          )}
          {visiveis.length === 0 ? <p className="px-5 py-10 text-center text-sm text-muted-foreground">{lista.length ? 'Ninguém neste filtro.' : 'Nenhum inscrito ainda. Presenças registradas aparecem aqui.'}</p> : (
            <ul className="inst-list">
              {visiveis.map((l) => (
                <li key={l.inscricao_id} className="flex items-center gap-3 px-4 py-3 sm:px-5">
                  <span className={cn('h-2 w-2 shrink-0 rounded-full', l.presente ? 'bg-emerald-500' : 'bg-border')} aria-hidden="true" />
                  <span className="min-w-0 flex-1">
                    <span className="block truncate font-medium">{l.nome}
                      {!['nao_requer', 'aprovado'].includes(l.pagamento_status) && <span className="ml-2 rounded-sm bg-amber-100 px-1.5 py-0.5 align-middle text-[10px] font-semibold uppercase tracking-wide text-amber-900 dark:bg-amber-950 dark:text-amber-200">pagamento pendente</span>}
                    </span>
                    <span className="block text-xs text-muted-foreground">{l.matricula} · {l.curso}{l.presente && l.checkin_em ? ` · ${hora(l.checkin_em)} · ${MODO[l.checkin_modo ?? 'manual']}` : ''}</span>
                  </span>
                  <Switch checked={l.presente} disabled={marcar.isPending || l.certificado} aria-label={`Presença de ${l.nome}`}
                    onCheckedChange={(v) => marcar.mutate({ aluno: l.aluno_id, presente: v }, { onSuccess: (r) => !r.ok && toast({ title: r.mensagem, variant: 'destructive' }) })} />
                </li>
              ))}
            </ul>
          )}
        </section>
      </div>
    </CentralLayout>
  );
}
