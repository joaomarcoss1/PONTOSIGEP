import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { supabase } from '@/integrations/supabase/client';
import { rpc } from '@/features/protocolos/api/db';

export type StatusEvento = 'rascunho' | 'publicado' | 'encerrado' | 'cancelado';
export type StatusPagamento = 'nao_requer' | 'aguardando' | 'em_analise' | 'aprovado' | 'recusado';
export interface MinhaInscricao {
  id: string; status: 'inscrito' | 'cancelado'; presente: boolean; checkin_em: string | null; documento_id: string | null; horas_lancadas: number | null;
  pagamento_status: StatusPagamento; pagamento_valor: number | null; pagamento_obs: string | null; comprovante_enviado_em: string | null; pagamento_analisado_em: string | null;
}
export interface Evento {
  id: string; titulo: string; resumo: string | null; descricao: string | null; local: string | null;
  inicio: string; fim: string; carga_horaria: number; banner_path: string | null; cursos: string[]; vagas: number | null;
  inscricao_aberta: boolean; permite_sem_inscricao: boolean; checkin_qr_evento: boolean; checkin_equipe: boolean;
  checkin_abre_min: number; checkin_fecha_min: number; status: StatusEvento; certificado_modelo: string;
  certificados_liberados_em: string | null; ac_categoria_id: string | null; criado_por: string | null; valor: number;
  pagamentos_em_analise: number; inscritos: number; presentes: number; checkin_aberto: boolean; minha: MinhaInscricao | null;
  pode_editar?: boolean; eh_equipe?: boolean; certificado_disponivel?: boolean;
}
export interface LinhaChamada {
  inscricao_id: string; aluno_id: string; nome: string; matricula: string; curso: string; turma: string | null;
  status: string; presente: boolean; checkin_em: string | null; checkin_modo: 'equipe' | 'qr_evento' | 'manual' | null; inscrito_em: string; certificado: boolean;
  pagamento_status: StatusPagamento; pagamento_valor: number | null; comprovante_path: string | null; comprovante_enviado_em: string | null;
  pagamento_obs: string | null; pagamento_analisado_em: string | null;
}
export interface ResultadoCheckin { ok: boolean; ja_presente?: boolean; motivo?: string; mensagem: string; aluno?: { nome: string; matricula: string; curso: string } }

export const bannerUrl = (path: string | null | undefined) =>
  path ? supabase.storage.from('eventos').getPublicUrl(path).data.publicUrl : null;

export const useEventos = () => useQuery({ queryKey: ['eventos'], queryFn: () => rpc<Evento[]>('eventos_listar') });
export const useEvento = (id: string | undefined) =>
  useQuery({ queryKey: ['evento', id], enabled: !!id, queryFn: () => rpc<Evento>('evento_detalhe', { p_id: id }) });

function useAtualizarEvento() {
  const qc = useQueryClient();
  return (e: Evento) => { qc.setQueryData(['evento', e.id], e); void qc.invalidateQueries({ queryKey: ['eventos'] }); };
}

export function useInscrever() {
  const atualizar = useAtualizarEvento();
  return useMutation({ mutationFn: (id: string) => rpc<Evento>('evento_inscrever', { p_id: id }), onSuccess: atualizar });
}
export function useCancelarInscricao() {
  const atualizar = useAtualizarEvento();
  return useMutation({ mutationFn: (id: string) => rpc<Evento>('evento_cancelar_inscricao', { p_id: id }), onSuccess: atualizar });
}
export function useCheckinQr() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { id: string; codigo: string }) => rpc<ResultadoCheckin>('evento_checkin_qr', { p_id: v.id, p_codigo: v.codigo }),
    onSuccess: (_r, v) => { void qc.invalidateQueries({ queryKey: ['evento', v.id] }); void qc.invalidateQueries({ queryKey: ['eventos'] }); },
  });
}
export function useEmitirCertificado() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (id: string) => rpc<{ documento_id: string; novo: boolean; horas_lancadas: number | null }>('evento_certificado', { p_id: id }),
    onSuccess: (_r, id) => { void qc.invalidateQueries({ queryKey: ['evento', id] }); void qc.invalidateQueries({ queryKey: ['documentos'] }); },
  });
}

export interface CredencialQr { aluno_id: string; segredo: string; nome: string; matricula: string; curso: string }
export const useCredencialQr = (ativo = true) =>
  useQuery({ queryKey: ['aluno_qr_credencial'], enabled: ativo, staleTime: Infinity, gcTime: Infinity, queryFn: () => rpc<CredencialQr>('aluno_qr_credencial') });

// ── Equipe ──
export function useSalvarEvento() {
  const atualizar = useAtualizarEvento();
  return useMutation({ mutationFn: (p: Record<string, unknown>) => rpc<Evento>('evento_salvar', { p }), onSuccess: atualizar });
}
export function useStatusEvento() {
  const atualizar = useAtualizarEvento();
  return useMutation({
    mutationFn: (v: { id: string; status: StatusEvento; avisar?: boolean }) => rpc<Evento>('evento_status', { p_id: v.id, p_status: v.status, p_avisar: !!v.avisar }),
    onSuccess: atualizar,
  });
}
export function useLiberarCertificados() {
  const atualizar = useAtualizarEvento();
  return useMutation({ mutationFn: (id: string) => rpc<Evento>('evento_liberar_certificados', { p_id: id }), onSuccess: atualizar });
}
export const useChamada = (id: string | undefined) =>
  useQuery({ queryKey: ['evento_chamada', id], enabled: !!id, queryFn: () => rpc<LinhaChamada[]>('evento_chamada', { p_id: id }), refetchInterval: 8_000 });
export const useQrEvento = (id: string | undefined) =>
  useQuery({
    queryKey: ['evento_qr', id], enabled: !!id, refetchInterval: 5_000, refetchIntervalInBackground: true,
    queryFn: () => rpc<{ codigo: string; expira_em_s: number; checkin_aberto: boolean; titulo: string; presentes: number }>('evento_qr_atual', { p_id: id }),
  });
export function useCheckinEquipe(id: string | undefined) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (codigo: string) => rpc<ResultadoCheckin>('evento_checkin_equipe', { p_id: id, p_codigo: codigo }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['evento_chamada', id] }),
  });
}
export function useMarcarPresenca(id: string | undefined) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { aluno: string; presente: boolean }) => rpc<ResultadoCheckin>('evento_marcar_presenca', { p_id: id, p_aluno: v.aluno, p_presente: v.presente }),
    onSuccess: () => void qc.invalidateQueries({ queryKey: ['evento_chamada', id] }),
  });
}
export const buscarAluno = (termo: string) =>
  rpc<{ id: string; nome: string; matricula: string; curso: string }[]>('evento_buscar_aluno', { p_termo: termo });

export async function enviarBanner(arquivo: File): Promise<string> {
  if (!/^image\/(jpeg|png|webp)$/.test(arquivo.type)) throw new Error('Use uma imagem JPG, PNG ou WebP.');
  if (arquivo.size > 5 * 1024 * 1024) throw new Error('A imagem passa de 5 MB.');
  const ext = arquivo.type.split('/')[1].replace('jpeg', 'jpg');
  const path = `banners/${crypto.randomUUID()}.${ext}`;
  const { error } = await supabase.storage.from('eventos').upload(path, arquivo, { contentType: arquivo.type, cacheControl: '31536000', upsert: false });
  if (error) throw new Error(error.message);
  return path;
}

// ── Pagamentos (eventos pagos) ──
export interface PagamentoConfig { pix_payload: string | null; favorecido: string | null; documento: string | null; instrucoes: string | null; updated_at: string }
export const usePagamentoConfig = (ativo = true) =>
  useQuery({ queryKey: ['pagamento_config'], enabled: ativo, staleTime: 5 * 60_000, queryFn: () => rpc<PagamentoConfig | null>('pagamento_config_obter') });
export function useSalvarPagamentoConfig() {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (p: Partial<PagamentoConfig>) => rpc<PagamentoConfig>('pagamento_config_salvar', { p }),
    onSuccess: (d) => qc.setQueryData(['pagamento_config'], d),
  });
}

const TIPOS_COMPROVANTE = /^(image\/(jpeg|png|webp|heic)|application\/pdf)$/;
export function useEnviarComprovante() {
  const atualizar = useAtualizarEvento();
  return useMutation({
    mutationFn: async (v: { eventoId: string; alunoId: string; arquivo: File }) => {
      if (!TIPOS_COMPROVANTE.test(v.arquivo.type)) throw new Error('Envie uma foto (JPG, PNG) ou o PDF do comprovante.');
      if (v.arquivo.size > 5 * 1024 * 1024) throw new Error('O arquivo passa de 5 MB.');
      const ext = v.arquivo.type === 'application/pdf' ? 'pdf' : v.arquivo.type.split('/')[1].replace('jpeg', 'jpg');
      const path = `${v.alunoId}/${v.eventoId}/${Date.now()}.${ext}`;
      const { error } = await supabase.storage.from('comprovantes').upload(path, v.arquivo, { contentType: v.arquivo.type, upsert: false });
      if (error) throw new Error(error.message);
      return rpc<Evento>('evento_enviar_comprovante', { p_id: v.eventoId, p_path: path });
    },
    onSuccess: atualizar,
  });
}
export async function urlComprovante(path: string): Promise<string> {
  const { data, error } = await supabase.storage.from('comprovantes').createSignedUrl(path, 60 * 10);
  if (error || !data) throw new Error(error?.message ?? 'Não foi possível abrir o comprovante.');
  return data.signedUrl;
}
export function useAnalisarPagamento(id: string | undefined) {
  const qc = useQueryClient();
  return useMutation({
    mutationFn: (v: { aluno: string; aprovar: boolean; obs?: string }) =>
      rpc<{ ok: boolean }>('evento_analisar_pagamento', { p_id: id, p_aluno: v.aluno, p_aprovar: v.aprovar, p_obs: v.obs ?? null }),
    onSuccess: () => { void qc.invalidateQueries({ queryKey: ['evento_chamada', id] }); void qc.invalidateQueries({ queryKey: ['evento', id] }); },
  });
}
export const brl = (v: number | null | undefined) =>
  (v ?? 0).toLocaleString('pt-BR', { style: 'currency', currency: 'BRL' });
