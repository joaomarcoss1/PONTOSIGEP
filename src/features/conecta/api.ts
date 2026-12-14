import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { rpc } from '@/features/protocolos/api/db';
import { useAuth } from '@/contexts/AuthContext';

export interface NotificacaoConecta { id: string; tipo: string; titulo: string; mensagem: string; link: string; lida: boolean; created_at: string }

/** Notificações do usuário logado (aluno ou equipe), atualizadas a cada minuto. */
export function useMinhasNotificacoes() {
  const { user } = useAuth();
  return useQuery({
    queryKey: ['minhas_notificacoes', user?.id],
    enabled: !!user,
    queryFn: () => rpc<NotificacaoConecta[]>('minhas_notificacoes', { p_limite: 30 }),
    refetchInterval: 60_000,
    refetchOnWindowFocus: true,
  });
}

export function useMarcarLidas() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (ids: string[]) => rpc('notificacoes_minhas_marcar_lidas', { p_ids: ids }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['minhas_notificacoes'] }),
  });
}

export function usePreferencias() {
  const { user } = useAuth();
  return useQuery({ queryKey: ['minhas_preferencias', user?.id], enabled: !!user, queryFn: () => rpc<{ email_notificacoes: boolean }>('minhas_preferencias') });
}

export function useSalvarPreferencias() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (email: boolean) => rpc<{ email_notificacoes: boolean }>('minhas_preferencias_salvar', { p_email_notificacoes: email }),
    onSuccess: (d) => qc.setQueryData(['minhas_preferencias'], d),
    onSettled: () => void qc.invalidateQueries({ queryKey: ['minhas_preferencias'] }),
  });
}
