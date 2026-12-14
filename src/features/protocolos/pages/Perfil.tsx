import { useEffect, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { useToast } from '@/hooks/use-toast';
import { useAuth } from '@/contexts/AuthContext';
import { useAppSettings } from '@/hooks/useAppSettings';
import CentralLayout from '../layouts/CentralLayout';
import { academicoDb, rpc } from '../api/db';
import { Carregando, Erro } from '../components/Estados';
import { Campos, Secao } from '../components/Secao';
import { Switch } from '@/components/ui/switch';
import { usePreferencias, useSalvarPreferencias } from '@/features/conecta/api';
import { InstalarApp } from '@/features/conecta/components/InstalarApp';

const EMAIL_TECNICO = /@aluno\.conecta\.sigep\.edu\.br$/i;

function Contato({ email, telefone }: { email: string | null; telefone: string | null }) {
  const qc = useQueryClient();
  const { toast } = useToast();
  const [f, setF] = useState({ email: email ?? '', telefone: telefone ?? '' });
  const [salvando, setSalvando] = useState(false);
  useEffect(() => setF({ email: email ?? '', telefone: telefone ?? '' }), [email, telefone]);
  const mudou = f.email !== (email ?? '') || f.telefone !== (telefone ?? '');
  async function salvar(e: React.FormEvent) {
    e.preventDefault();
    setSalvando(true);
    try {
      await rpc('meu_contato_salvar', { p_email: f.email, p_telefone: f.telefone });
      await qc.invalidateQueries({ queryKey: ['meu_cadastro'] });
      toast({ title: 'Contato atualizado' });
    } catch (x) { toast({ title: (x as Error).message, variant: 'destructive' }); }
    finally { setSalvando(false); }
  }
  return (
    <form onSubmit={salvar} className="grid gap-4 sm:grid-cols-[1fr_14rem_auto] sm:items-end">
      <div className="space-y-1.5"><Label htmlFor="ct-email">E-mail para avisos</Label>
        <Input id="ct-email" type="email" className="inst-field" placeholder="seuemail@exemplo.com" value={f.email} onChange={(x) => setF({ ...f, email: x.target.value })} /></div>
      <div className="space-y-1.5"><Label htmlFor="ct-tel">Telefone / WhatsApp</Label>
        <Input id="ct-tel" inputMode="tel" className="inst-field" placeholder="(99) 99999-9999" value={f.telefone} onChange={(x) => setF({ ...f, telefone: x.target.value })} /></div>
      <Button type="submit" className="h-11 rounded-md" disabled={!mudou || salvando}>{salvando ? 'Salvando…' : 'Salvar'}</Button>
    </form>
  );
}

const SITUACAO: Record<string, string> = { ativo: 'Ativa', trancado: 'Trancada', formado: 'Concluída', cancelado: 'Cancelada' };

export default function Perfil() {
  const { user, alunoId } = useAuth();
  const settings = useAppSettings();
  const { data, isLoading, error } = useQuery({
    queryKey: ['meu_cadastro', alunoId],
    enabled: !!alunoId,
    queryFn: async () => {
      const { data, error } = await academicoDb.from('alunos').select('nome, matricula, curso_id, situacao, email, telefone, turmas(nome)').eq('id', alunoId).single();
      if (error) throw new Error(error.message);
      return data as unknown as { nome: string; matricula: string; curso_id: string; situacao: string; email: string | null; telefone: string | null; turmas: { nome: string } | null };
    },
  });
  const curso = settings.cursos.find((c) => c.id === data?.curso_id)?.nome ?? data?.curso_id;
  const prefs = usePreferencias();
  const salvarPrefs = useSalvarPreferencias();
  return (
    <CentralLayout titulo="Meus dados" subtitulo="Seu vínculo acadêmico e seus contatos. Para corrigir nome, curso ou matrícula, procure a Secretaria.">
      {isLoading ? <Carregando rows={1} /> : error ? <Erro erro={error} /> : data && (
        <div className="space-y-6">
          <Secao titulo="Vínculo acadêmico">
            <Campos colunas={3} itens={[['Nome', data.nome], ['Matrícula', data.matricula], ['Situação da matrícula', SITUACAO[data.situacao] ?? data.situacao],
              ['Curso', curso], ['Turma', data.turmas?.nome]]} />
          </Secao>
          <Secao titulo="Contato">
            <Contato email={data.email} telefone={data.telefone} />
            {user?.email && !EMAIL_TECNICO.test(user.email) && <p className="mt-3 text-xs text-muted-foreground">Conta vinculada: {user.email}</p>}
          </Secao>
          <Secao titulo="Avisos">
            <label className="flex items-start justify-between gap-4">
              <span>
                <span className="block font-medium">Receber avisos por e-mail</span>
                <span className="block text-sm text-muted-foreground">Andamento dos protocolos, documentos assinados, eventos e certificados, {data.email ? <>enviados para <b>{data.email}</b>.</> : 'assim que você informar um e-mail acima.'}</span>
              </span>
              <Switch checked={prefs.data?.email_notificacoes ?? true} disabled={prefs.isLoading || salvarPrefs.isPending}
                onCheckedChange={(v) => salvarPrefs.mutate(v)} aria-label="Receber avisos por e-mail" />
            </label>
          </Secao>
          <InstalarApp variante="bloco" />
        </div>
      )}
    </CentralLayout>
  );
}
