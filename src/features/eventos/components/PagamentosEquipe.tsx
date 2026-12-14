import { useMemo, useState } from 'react';
import { Banknote, Check, Eye, Search, X } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Textarea } from '@/components/ui/textarea';
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from '@/components/ui/dialog';
import { useToast } from '@/hooks/use-toast';
import { cn } from '@/lib/utils';
import { Secao } from '@/features/protocolos/components/Secao';
import { brl, buscarAluno, urlComprovante, useAnalisarPagamento, useChamada, type Evento, type LinhaChamada, type StatusPagamento } from '../api/eventos';
import { dataHora } from '../lib/datas';

const ROTULO: Record<StatusPagamento, string> = {
  em_analise: 'Comprovante para conferir', aguardando: 'Aguardando pagamento', recusado: 'Recusado', aprovado: 'Confirmado', nao_requer: '—',
};
const ORDEM: StatusPagamento[] = ['em_analise', 'aguardando', 'recusado', 'aprovado'];
const TOM: Record<StatusPagamento, string> = {
  em_analise: 'bg-amber-100 text-amber-900 dark:bg-amber-950 dark:text-amber-200',
  aguardando: 'bg-muted text-muted-foreground',
  recusado: 'bg-destructive/10 text-destructive',
  aprovado: 'bg-emerald-100 text-emerald-900 dark:bg-emerald-950 dark:text-emerald-200',
  nao_requer: 'bg-muted text-muted-foreground',
};

/** Conferência dos pagamentos de um evento pago (comprovantes enviados pelos alunos e pagamentos em mãos). */
export function PagamentosEquipe({ e }: { e: Evento }) {
  const { data: linhas = [], isLoading } = useChamada(e.id);
  const analisar = useAnalisarPagamento(e.id);
  const { toast } = useToast();
  const [filtro, setFiltro] = useState<StatusPagamento | 'todos'>('em_analise');
  const [recusar, setRecusar] = useState<LinhaChamada | null>(null);
  const [motivo, setMotivo] = useState('');
  const [emMaos, setEmMaos] = useState(false);
  const [termo, setTermo] = useState('');
  const [achados, setAchados] = useState<{ id: string; nome: string; matricula: string; curso: string }[]>([]);
  const falha = (x: unknown) => toast({ title: (x as Error).message, variant: 'destructive' });

  const contagem = useMemo(() => Object.fromEntries(ORDEM.map((s) => [s, linhas.filter((l) => l.pagamento_status === s).length])) as Record<StatusPagamento, number>, [linhas]);
  const visiveis = linhas
    .filter((l) => l.pagamento_status !== 'nao_requer' && (filtro === 'todos' || l.pagamento_status === filtro))
    .sort((a, b) => ORDEM.indexOf(a.pagamento_status) - ORDEM.indexOf(b.pagamento_status) || a.nome.localeCompare(b.nome));
  const arrecadado = linhas.filter((l) => l.pagamento_status === 'aprovado').reduce((t, l) => t + Number(l.pagamento_valor ?? e.valor), 0);

  async function verComprovante(path: string) {
    const aba = window.open('', '_blank');
    try { const url = await urlComprovante(path); if (aba) aba.location.href = url; else window.location.href = url; }
    catch (x) { aba?.close(); falha(x); }
  }
  const aprovar = (aluno: string, nome: string, obs?: string) =>
    analisar.mutate({ aluno, aprovar: true, obs }, { onSuccess: () => toast({ title: `Ingresso confirmado: ${nome}` }), onError: falha });

  async function buscar(t: string) {
    setTermo(t);
    if (t.trim().length < 2) return setAchados([]);
    try { setAchados(await buscarAluno(t)); } catch { setAchados([]); }
  }

  return (
    <Secao titulo={`Pagamentos · ingresso ${brl(e.valor)}`} acao={<Button variant="outline" size="sm" className="rounded-md" onClick={() => setEmMaos(true)}><Banknote className="h-4 w-4" /> Pago em mãos</Button>}>
      <div className="mb-4 flex flex-wrap gap-2">
        {(['em_analise', 'aguardando', 'recusado', 'aprovado', 'todos'] as const).map((s) => (
          <button key={s} type="button" onClick={() => setFiltro(s)}
            className={cn('rounded-sm border px-2.5 py-1 text-xs font-medium transition-colors', filtro === s ? 'border-[hsl(var(--inst-verde))] bg-[hsl(var(--inst-verde)/0.08)] text-foreground' : 'border-border text-muted-foreground hover:text-foreground')}>
            {s === 'todos' ? 'Todos' : ROTULO[s]} {s !== 'todos' && <span className="tabular-nums">({contagem[s]})</span>}
          </button>
        ))}
        <span className="ml-auto self-center text-xs text-muted-foreground">Confirmado: <b className="text-foreground">{brl(arrecadado)}</b></span>
      </div>
      {isLoading ? <p className="text-sm text-muted-foreground">Carregando…</p> : !visiveis.length ? (
        <p className="text-sm text-muted-foreground">{filtro === 'em_analise' ? 'Nenhum comprovante esperando conferência.' : 'Ninguém nesta situação.'}</p>
      ) : (
        <ul className="inst-list">
          {visiveis.map((l) => (
            <li key={l.inscricao_id} className="flex flex-wrap items-center gap-x-4 gap-y-2 py-3">
              <div className="min-w-0 flex-1">
                <p className="font-medium">{l.nome}</p>
                <p className="text-xs text-muted-foreground">{l.matricula} · {l.curso}{l.comprovante_enviado_em ? ` · comprovante em ${dataHora(l.comprovante_enviado_em)}` : ''}</p>
                {l.pagamento_status === 'recusado' && l.pagamento_obs && <p className="text-xs text-destructive">Motivo: {l.pagamento_obs}</p>}
              </div>
              <span className={cn('rounded-sm px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide', TOM[l.pagamento_status])}>{ROTULO[l.pagamento_status]}</span>
              <div className="flex gap-1.5">
                {l.comprovante_path && <Button variant="outline" size="sm" className="rounded-md" onClick={() => verComprovante(l.comprovante_path!)}><Eye className="h-4 w-4" /> Comprovante</Button>}
                {l.pagamento_status !== 'aprovado' && <Button size="sm" className="rounded-md" disabled={analisar.isPending} onClick={() => aprovar(l.aluno_id, l.nome)}><Check className="h-4 w-4" /> Confirmar</Button>}
                {['em_analise', 'aprovado'].includes(l.pagamento_status) && !l.presente && (
                  <Button variant="ghost" size="sm" className="rounded-md text-destructive hover:text-destructive" onClick={() => { setRecusar(l); setMotivo(''); }}><X className="h-4 w-4" /> Recusar</Button>
                )}
              </div>
            </li>
          ))}
        </ul>
      )}

      <Dialog open={!!recusar} onOpenChange={(o) => !o && setRecusar(null)}>
        <DialogContent className="max-w-md rounded-md">
          <DialogHeader><DialogTitle>Recusar pagamento</DialogTitle><DialogDescription>{recusar?.nome} recebe o motivo e pode enviar um novo comprovante.</DialogDescription></DialogHeader>
          <Textarea autoFocus value={motivo} onChange={(x) => setMotivo(x.target.value)} placeholder="Ex.: valor diferente do ingresso; comprovante ilegível." />
          <DialogFooter>
            <Button variant="ghost" className="rounded-md" onClick={() => setRecusar(null)}>Voltar</Button>
            <Button variant="destructive" className="rounded-md" disabled={!motivo.trim() || analisar.isPending}
              onClick={() => recusar && analisar.mutate({ aluno: recusar.aluno_id, aprovar: false, obs: motivo }, { onSuccess: () => { setRecusar(null); toast({ title: 'Pagamento recusado' }); }, onError: falha })}>
              Recusar
            </Button>
          </DialogFooter>
        </DialogContent>
      </Dialog>

      <Dialog open={emMaos} onOpenChange={(o) => { setEmMaos(o); if (!o) { setTermo(''); setAchados([]); } }}>
        <DialogContent className="max-w-md rounded-md">
          <DialogHeader><DialogTitle>Pagamento recebido em mãos</DialogTitle><DialogDescription>Confirma o ingresso do aluno sem comprovante (dinheiro ou Pix conferido na hora).</DialogDescription></DialogHeader>
          <div className="relative">
            <Search className="absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
            <Input autoFocus className="inst-field pl-9" placeholder="Nome ou matrícula" value={termo} onChange={(x) => void buscar(x.target.value)} />
          </div>
          <ul className="max-h-72 overflow-y-auto">
            {achados.map((a) => {
              const ja = linhas.find((l) => l.aluno_id === a.id)?.pagamento_status === 'aprovado';
              return (
                <li key={a.id} className="flex items-center justify-between gap-3 border-b border-border py-2.5 last:border-0">
                  <div className="min-w-0"><p className="truncate text-sm font-medium">{a.nome}</p><p className="text-xs text-muted-foreground">{a.matricula} · {a.curso}</p></div>
                  <Button size="sm" className="rounded-md" disabled={ja || analisar.isPending} onClick={() => aprovar(a.id, a.nome, 'Pago em mãos')}>{ja ? 'Confirmado' : 'Confirmar'}</Button>
                </li>
              );
            })}
          </ul>
        </DialogContent>
      </Dialog>
    </Secao>
  );
}
