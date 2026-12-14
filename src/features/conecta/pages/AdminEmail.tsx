import { useEffect, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { CheckCircle2, CircleAlert, ExternalLink, KeyRound, RotateCcw, Send } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Switch } from '@/components/ui/switch';
import { useToast } from '@/hooks/use-toast';
import { useAuth } from '@/contexts/AuthContext';
import { cn } from '@/lib/utils';
import { rpc } from '@/features/protocolos/api/db';
import { Carregando, Erro } from '@/features/protocolos/components/Estados';
import { Secao } from '@/features/protocolos/components/Secao';

interface Fila { id: string; para: string; assunto: string; status: 'pendente' | 'enviando' | 'enviado' | 'erro'; erro: string | null; tentativas: number; created_at: string; enviado_em: string | null }
interface Status {
  ativo: boolean; remetente_email: string; remetente_nome: string; responder_para: string | null; app_url: string;
  avisar_professores: boolean; envios_por_minuto: number; tem_chave: boolean; contagem: Record<string, number>; recentes: Fila[]; updated_at: string;
}
const COR: Record<Fila['status'], string> = {
  pendente: 'bg-muted text-muted-foreground', enviando: 'bg-blue-100 text-blue-900 dark:bg-blue-950 dark:text-blue-200',
  enviado: 'bg-emerald-100 text-emerald-900 dark:bg-emerald-950 dark:text-emerald-200', erro: 'bg-red-100 text-red-900 dark:bg-red-950 dark:text-red-200',
};

/** Admin: envio de e-mails do SIGEP Conecta pelo Resend (chave guardada no cofre do banco, só de escrita). */
export default function AdminEmail() {
  const { toast } = useToast();
  const { user } = useAuth();
  const qc = useQueryClient();
  const st = useQuery({ queryKey: ['email_config'], queryFn: () => rpc<Status>('email_config_status'), refetchInterval: 15_000 });
  const [f, setF] = useState({ ativo: false, remetente_email: '', remetente_nome: '', responder_para: '', app_url: '', avisar_professores: true, envios_por_minuto: 10 });
  const [chave, setChave] = useState('');
  const [teste, setTeste] = useState('');
  const [salvando, setSalvando] = useState(false);

  useEffect(() => {
    if (!st.data) return;
    const d = st.data;
    setF({ ativo: d.ativo, remetente_email: d.remetente_email, remetente_nome: d.remetente_nome, responder_para: d.responder_para ?? '', app_url: d.app_url, avisar_professores: d.avisar_professores, envios_por_minuto: d.envios_por_minuto });
  }, [st.data?.updated_at]); // eslint-disable-line react-hooks/exhaustive-deps
  useEffect(() => { if (user?.email && !teste) setTeste(user.email); }, [user?.email, teste]);

  async function salvar() {
    setSalvando(true);
    try {
      const r = await rpc<Status>('email_config_salvar', { p: f, p_api_key: chave || null });
      qc.setQueryData(['email_config'], r);
      setChave('');
      toast({ title: 'Configuração salva', description: chave ? 'A chave foi guardada no cofre do banco.' : undefined });
    } catch (x) { toast({ title: 'Não foi possível salvar', description: (x as Error).message, variant: 'destructive' }); }
    finally { setSalvando(false); }
  }
  async function testar() {
    try { await rpc('email_testar', { p_para: teste }); toast({ title: 'E-mail de teste enviado para a fila', description: 'Confira a caixa de entrada (e o spam) em 1 minuto.' }); void st.refetch(); }
    catch (x) { toast({ title: (x as Error).message, variant: 'destructive' }); }
  }

  if (st.isLoading) return <Carregando />;
  if (st.error || !st.data) return <Erro erro={st.error} />;
  const d = st.data;
  const pronto = d.ativo && d.tem_chave;

  return (
    <div className="space-y-6">
      <div className={cn('flex items-start gap-3 rounded-md border p-4', pronto ? 'border-emerald-300 bg-emerald-50 dark:border-emerald-800 dark:bg-emerald-950/40' : 'border-amber-300 bg-amber-50 dark:border-amber-800 dark:bg-amber-950/40')}>
        {pronto ? <CheckCircle2 className="h-5 w-5 shrink-0 text-emerald-600" /> : <CircleAlert className="h-5 w-5 shrink-0 text-amber-600" />}
        <div className="text-sm">
          <p className="font-semibold">{pronto ? 'Envio de e-mails ativo' : !d.tem_chave ? 'Falta a chave do Resend' : 'Envio desativado'}</p>
          <p className="text-muted-foreground">{pronto
            ? `Remetente ${d.remetente_nome} <${d.remetente_email}>. A fila é processada a cada minuto (até ${d.envios_por_minuto} por minuto).`
            : 'Enquanto estiver desligado, os avisos continuam aparecendo no sino do SIGEP Conecta, mas nenhum e-mail é enviado.'}</p>
          <p className="mt-1 text-xs text-muted-foreground">Últimos 7 dias: {['enviado', 'pendente', 'enviando', 'erro'].map((k) => `${d.contagem[k] ?? 0} ${k}`).join(' · ')}</p>
        </div>
      </div>

      <div className="grid grid-cols-1 gap-6 lg:grid-cols-[minmax(0,1fr)_22rem]">
        <div className="space-y-6">
          <Secao titulo="Remetente e envio" acao={<label className="flex items-center gap-2 text-sm">Enviar e-mails <Switch checked={f.ativo} onCheckedChange={(v) => setF({ ...f, ativo: v })} /></label>}>
            <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
              <div className="space-y-1.5"><Label>Nome do remetente</Label><Input className="inst-field" value={f.remetente_nome} onChange={(x) => setF({ ...f, remetente_nome: x.target.value })} /></div>
              <div className="space-y-1.5"><Label>E-mail do remetente</Label><Input className="inst-field" type="email" value={f.remetente_email} onChange={(x) => setF({ ...f, remetente_email: x.target.value })} placeholder="conecta@seudominio.edu.br" /></div>
              <div className="space-y-1.5"><Label>Responder para (opcional)</Label><Input className="inst-field" type="email" value={f.responder_para} onChange={(x) => setF({ ...f, responder_para: x.target.value })} placeholder="secretaria@…" /></div>
              <div className="space-y-1.5"><Label>Endereço do sistema (links nos e-mails)</Label><Input className="inst-field" value={f.app_url} onChange={(x) => setF({ ...f, app_url: x.target.value })} /></div>
              <div className="space-y-1.5"><Label>Envios por minuto</Label><Input className="inst-field" type="number" min={1} max={60} value={f.envios_por_minuto} onChange={(x) => setF({ ...f, envios_por_minuto: Number(x.target.value) })} /></div>
              <label className="flex items-center justify-between gap-3 self-end rounded-md border border-border px-3 py-2.5 text-sm">Avisar professores por e-mail <Switch checked={f.avisar_professores} onCheckedChange={(v) => setF({ ...f, avisar_professores: v })} /></label>
            </div>
          </Secao>
          <Secao titulo="Chave da API do Resend">
            <div className="space-y-2">
              <div className="relative">
                <KeyRound className="pointer-events-none absolute left-3 top-1/2 h-4 w-4 -translate-y-1/2 text-muted-foreground" />
                <Input className="inst-field pl-9 font-mono" type="password" autoComplete="off" value={chave} onChange={(x) => setChave(x.target.value)}
                  placeholder={d.tem_chave ? '•••••••• chave salva — cole outra para trocar' : 're_…'} />
              </div>
              <p className="text-xs text-muted-foreground">A chave fica no cofre criptografado do banco (Vault) e nunca é exibida de volta nem enviada ao navegador.</p>
            </div>
          </Secao>
          <div className="flex justify-end"><Button className="rounded-md" onClick={() => void salvar()} disabled={salvando}>{salvando ? 'Salvando…' : 'Salvar configuração'}</Button></div>

          <Secao titulo="Últimos envios" semCorpo>
            {d.recentes.length === 0 ? <p className="px-5 py-8 text-sm text-muted-foreground">Nenhum e-mail na fila ainda.</p> : (
              <ul className="inst-list">
                {d.recentes.map((r) => (
                  <li key={r.id} className="flex flex-wrap items-center gap-3 px-4 py-3 text-sm sm:px-5">
                    <span className={cn('rounded-sm px-2 py-0.5 text-[11px] font-semibold uppercase tracking-wide', COR[r.status])}>{r.status}</span>
                    <span className="min-w-0 flex-1">
                      <span className="block truncate font-medium">{r.assunto}</span>
                      <span className="block truncate text-xs text-muted-foreground">{r.para} · {new Date(r.created_at).toLocaleString('pt-BR', { dateStyle: 'short', timeStyle: 'short' })}{r.erro ? ` · ${r.erro}` : ''}</span>
                    </span>
                    {r.status === 'erro' && <Button size="sm" variant="ghost" className="rounded-md" onClick={async () => { await rpc('email_reenviar', { p_id: r.id }); void st.refetch(); }}><RotateCcw className="h-4 w-4" /> Reenviar</Button>}
                  </li>
                ))}
              </ul>
            )}
          </Secao>
        </div>

        <div className="space-y-6">
          <Secao titulo="Enviar teste">
            <div className="space-y-2">
              <Input className="inst-field" type="email" value={teste} onChange={(x) => setTeste(x.target.value)} />
              <Button variant="outline" className="w-full rounded-md" onClick={() => void testar()} disabled={!d.tem_chave || !d.ativo}><Send className="h-4 w-4" /> Enviar e-mail de teste</Button>
              {(!d.tem_chave || !d.ativo) && <p className="text-xs text-muted-foreground">Salve a chave e ligue o envio para testar.</p>}
            </div>
          </Secao>
          <Secao titulo="Como configurar o Resend">
            <ol className="list-decimal space-y-2 pl-4 text-sm text-foreground/85">
              <li>Crie a conta em <a className="inst-link inline-flex items-center gap-0.5" href="https://resend.com/signup" target="_blank" rel="noreferrer">resend.com <ExternalLink className="h-3 w-3" /></a>.</li>
              <li>Em <b>Domains</b>, adicione o domínio da SIGEP e cadastre no DNS os registros que o Resend mostrar (SPF, DKIM). Aguarde ficar “Verified”.</li>
              <li>Em <b>API Keys</b>, crie uma chave com permissão <b>Sending access</b> e cole aqui.</li>
              <li>Use um remetente do domínio verificado (ex.: <code className="text-xs">conecta@…</code>), ligue o envio e mande um teste.</li>
            </ol>
            <p className="mt-3 text-xs text-muted-foreground">Sem domínio verificado, o Resend só entrega para o e-mail da própria conta (remetente onboarding@resend.dev). Plano gratuito: 3.000 e-mails/mês e 100/dia.</p>
          </Secao>
        </div>
      </div>
    </div>
  );
}
