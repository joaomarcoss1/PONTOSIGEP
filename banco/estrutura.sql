-- =====================================================================
-- Configuração
-- =====================================================================
SET check_function_bodies = false;
SET search_path = public, extensions;

-- =====================================================================
-- Extensões
-- =====================================================================
CREATE EXTENSION IF NOT EXISTS dblink WITH SCHEMA public;
CREATE EXTENSION IF NOT EXISTS pg_cron WITH SCHEMA pg_catalog;
CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA public;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp" WITH SCHEMA extensions;

-- =====================================================================
-- Tipos (enum)
-- =====================================================================
DO $e$ BEGIN CREATE TYPE public.app_role AS ENUM ('admin', 'aluno', 'secretaria', 'coordenador', 'diretor', 'setor'); EXCEPTION WHEN duplicate_object THEN NULL; END $e$;

-- =====================================================================
-- Sequências
-- =====================================================================
CREATE SEQUENCE IF NOT EXISTS public.conecta_login_falhas_id_seq;
CREATE SEQUENCE IF NOT EXISTS public.documento_consultas_id_seq;

-- =====================================================================
-- Tabelas
-- =====================================================================
CREATE TABLE IF NOT EXISTS public.ac_categorias (
  id text NOT NULL,
  nome text NOT NULL,
  limite_horas numeric(6,1) NOT NULL,
  ativo boolean DEFAULT true NOT NULL
);

CREATE TABLE IF NOT EXISTS public.academic_day_overrides (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  date date NOT NULL,
  type text NOT NULL,
  title text NOT NULL,
  description text,
  scope_type text DEFAULT 'instituicao'::text NOT NULL,
  scope_id uuid,
  is_active boolean DEFAULT true NOT NULL,
  created_by uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.academico_audit_logs (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid,
  acao text NOT NULL,
  entidade text NOT NULL,
  entidade_id text,
  old_data jsonb,
  new_data jsonb,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.acesso_tentativas (
  chave text NOT NULL,
  tentativas integer DEFAULT 0 NOT NULL,
  janela_inicio timestamp with time zone DEFAULT now() NOT NULL,
  bloqueado_ate timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.ajustes_folha_administrativo (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  funcionario_id uuid NOT NULL,
  folha_id uuid,
  tipo text NOT NULL,
  valor numeric(12,2) DEFAULT 0 NOT NULL,
  quantidade_horas numeric(8,2),
  motivo text,
  observacao text,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  periodo_inicio date NOT NULL,
  periodo_fim date NOT NULL
);

CREATE TABLE IF NOT EXISTS public.aluno_horas_complementares (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  aluno_id uuid NOT NULL,
  protocolo_id uuid,
  categoria_id text NOT NULL,
  descricao text NOT NULL,
  emissor text,
  data_atividade date,
  horas_declaradas numeric(6,1) NOT NULL,
  horas_deferidas numeric(6,1) NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.aluno_qr (
  aluno_id uuid NOT NULL,
  segredo text DEFAULT encode(gen_random_bytes(20), 'hex'::text) NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.aluno_tcc (
  aluno_id uuid NOT NULL,
  titulo text,
  orientador_id uuid,
  situacao text DEFAULT 'projeto_aceito'::text NOT NULL,
  nota_final numeric(5,2),
  protocolo_projeto_id uuid,
  protocolo_final_id uuid,
  homologado_em timestamp with time zone,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.alunos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid,
  matricula text NOT NULL,
  nome text NOT NULL,
  cpf text,
  data_nascimento date,
  email text,
  telefone text,
  curso_id text NOT NULL,
  turma_id uuid,
  situacao text DEFAULT 'ativo'::text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.app_settings (
  id text DEFAULT 'global'::text NOT NULL,
  data jsonb DEFAULT '{}'::jsonb NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.calendario_academico (
  data date NOT NULL,
  tipo text NOT NULL,
  descricao text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.conecta_login_falhas (
  id bigint DEFAULT nextval('conecta_login_falhas_id_seq'::regclass) NOT NULL,
  matricula text NOT NULL,
  ip text,
  em timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.coordenadores (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  professor_id uuid NOT NULL,
  cursos text[] DEFAULT '{}'::text[] NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  valor_quinzenal numeric DEFAULT 0 NOT NULL
);

CREATE TABLE IF NOT EXISTS public.documento_assinaturas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  documento_id uuid NOT NULL,
  ordem integer NOT NULL,
  papel text NOT NULL,
  cargo text,
  signatario_user_id uuid,
  nome_signatario text,
  status text DEFAULT 'pendente'::text NOT NULL,
  assinado_em timestamp with time zone,
  ip_informado text,
  user_agent text,
  sha256_snapshot text,
  motivo_recusa text
);

CREATE TABLE IF NOT EXISTS public.documento_consultas (
  id bigint DEFAULT nextval('documento_consultas_id_seq'::regclass) NOT NULL,
  codigo text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.documento_modelos (
  id text NOT NULL,
  nome text NOT NULL,
  tipo text NOT NULL,
  signatarios jsonb DEFAULT '[]'::jsonb NOT NULL,
  layout jsonb DEFAULT '{}'::jsonb NOT NULL,
  ativo boolean DEFAULT true NOT NULL,
  descricao text,
  atualizado_em timestamp with time zone,
  atualizado_por uuid
);

CREATE TABLE IF NOT EXISTS public.documentos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  codigo text NOT NULL,
  modelo_id text NOT NULL,
  titulo text NOT NULL,
  aluno_id uuid,
  protocolo_id uuid,
  snapshot jsonb NOT NULL,
  storage_path text,
  sha256 text,
  status text DEFAULT 'aguardando_assinatura'::text NOT NULL,
  emitido_por uuid,
  emitido_em timestamp with time zone DEFAULT now() NOT NULL,
  cancelado_por uuid,
  cancelado_motivo text,
  cancelado_em timestamp with time zone,
  ultimo_lembrete_em timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.email_config (
  id integer DEFAULT 1 NOT NULL,
  ativo boolean DEFAULT false NOT NULL,
  remetente_email text DEFAULT 'onboarding@resend.dev'::text NOT NULL,
  remetente_nome text DEFAULT 'SIGEP Conecta'::text NOT NULL,
  responder_para text,
  app_url text DEFAULT 'https://pontosigep.vercel.app'::text NOT NULL,
  avisar_professores boolean DEFAULT true NOT NULL,
  envios_por_minuto integer DEFAULT 10 NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid
);

CREATE TABLE IF NOT EXISTS public.email_fila (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  para text NOT NULL,
  assunto text NOT NULL,
  html text NOT NULL,
  texto text NOT NULL,
  origem text DEFAULT 'notificacao'::text NOT NULL,
  ref_id text,
  status text DEFAULT 'pendente'::text NOT NULL,
  tentativas integer DEFAULT 0 NOT NULL,
  request_id bigint,
  erro text,
  proxima_tentativa_em timestamp with time zone DEFAULT now() NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  enviado_em timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.escalas_administrativas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  dias_semana integer[] DEFAULT '{1,2,3,4,5}'::integer[] NOT NULL,
  entrada_prevista time without time zone,
  saida_intervalo_prevista time without time zone,
  retorno_intervalo_previsto time without time zone,
  saida_prevista time without time zone,
  intervalo_minutos integer DEFAULT 60 NOT NULL,
  ativo boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.evento_inscricoes (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  evento_id uuid NOT NULL,
  aluno_id uuid NOT NULL,
  status text DEFAULT 'inscrito'::text NOT NULL,
  inscrito_em timestamp with time zone DEFAULT now() NOT NULL,
  presente boolean DEFAULT false NOT NULL,
  checkin_em timestamp with time zone,
  checkin_por uuid,
  checkin_modo text,
  documento_id uuid,
  horas_lancadas numeric(5,1),
  pagamento_status text DEFAULT 'nao_requer'::text NOT NULL,
  pagamento_valor numeric(10,2),
  comprovante_path text,
  comprovante_enviado_em timestamp with time zone,
  pagamento_analisado_em timestamp with time zone,
  pagamento_analisado_por uuid,
  pagamento_obs text
);

CREATE TABLE IF NOT EXISTS public.eventos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  titulo text NOT NULL,
  resumo text,
  descricao text,
  local text,
  inicio timestamp with time zone NOT NULL,
  fim timestamp with time zone NOT NULL,
  carga_horaria numeric(5,1) DEFAULT 0 NOT NULL,
  banner_path text,
  cursos text[] DEFAULT '{}'::text[] NOT NULL,
  vagas integer,
  inscricao_aberta boolean DEFAULT true NOT NULL,
  permite_sem_inscricao boolean DEFAULT true NOT NULL,
  checkin_qr_evento boolean DEFAULT true NOT NULL,
  checkin_equipe boolean DEFAULT true NOT NULL,
  checkin_abre_min integer DEFAULT 60 NOT NULL,
  checkin_fecha_min integer DEFAULT 60 NOT NULL,
  status text DEFAULT 'rascunho'::text NOT NULL,
  certificado_modelo text DEFAULT 'certificado_evento'::text NOT NULL,
  certificados_liberados_em timestamp with time zone,
  certificados_liberados_por uuid,
  ac_categoria_id text,
  lembrete_enviado_em timestamp with time zone,
  segredo text DEFAULT encode(gen_random_bytes(16), 'hex'::text) NOT NULL,
  criado_por uuid DEFAULT auth.uid(),
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  valor numeric(10,2) DEFAULT 0 NOT NULL
);

CREATE TABLE IF NOT EXISTS public.folha_administrativo_apoio (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  funcionario_id uuid NOT NULL,
  periodo_inicio date NOT NULL,
  periodo_fim date NOT NULL,
  salario_quinzenal numeric(12,2) DEFAULT 0 NOT NULL,
  dias_previstos integer DEFAULT 0 NOT NULL,
  dias_presentes integer DEFAULT 0 NOT NULL,
  faltas integer DEFAULT 0 NOT NULL,
  atrasos integer DEFAULT 0 NOT NULL,
  saidas_antecipadas integer DEFAULT 0 NOT NULL,
  horas_extras numeric(8,2) DEFAULT 0 NOT NULL,
  adicionais numeric(12,2) DEFAULT 0 NOT NULL,
  descontos numeric(12,2) DEFAULT 0 NOT NULL,
  valor_final numeric(12,2) DEFAULT 0 NOT NULL,
  observacoes text,
  status text DEFAULT 'aberta'::text NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.funcionarios_administrativos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome_completo text NOT NULL,
  funcao_id uuid,
  tipo_funcionario text DEFAULT 'administrativo'::text NOT NULL,
  salario_quinzenal numeric(12,2) DEFAULT 0 NOT NULL,
  pin text,
  pix text,
  banco text,
  agencia text,
  conta text,
  tipo_conta text,
  escala_id uuid,
  ativo boolean DEFAULT true NOT NULL,
  observacoes text,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  pin_tentativas integer DEFAULT 0 NOT NULL,
  pin_bloqueado_ate timestamp with time zone,
  tem_pin boolean GENERATED ALWAYS AS ((pin IS NOT NULL)) STORED,
  cpf text
);

CREATE TABLE IF NOT EXISTS public.funcoes_administrativas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  tipo text NOT NULL,
  descricao text,
  ativo boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.generated_class_records (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  source_type text NOT NULL,
  source_date date NOT NULL,
  source_title text,
  professor_id uuid NOT NULL,
  turma_id uuid,
  materia_id uuid,
  horario_id integer,
  hours_quantity numeric DEFAULT 0 NOT NULL,
  registro_ponto_id uuid,
  vinculo_processamento uuid,
  generated_by uuid,
  generated_at timestamp with time zone DEFAULT now() NOT NULL,
  notes text
);

CREATE TABLE IF NOT EXISTS public.horarios_aula (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  professor_id uuid NOT NULL,
  materia_id uuid NOT NULL,
  turma_id uuid NOT NULL,
  dia_semana integer NOT NULL,
  horario_id integer NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.materia_juncoes (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  materia_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
  ativo boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.materias (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  carga_horaria_total integer DEFAULT 0,
  curso_id text NOT NULL,
  created_at timestamp with time zone DEFAULT now(),
  turno text,
  pagamento_tipo text DEFAULT 'hora_aula'::text NOT NULL,
  pagamento_inicio date,
  pagamento_fim date,
  valor_fixo_semestral numeric DEFAULT 0 NOT NULL,
  horas_fixas_quinzenais numeric DEFAULT 0 NOT NULL
);

CREATE TABLE IF NOT EXISTS public.notificacoes (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  destino_role text DEFAULT 'professor'::text NOT NULL,
  professor_id uuid,
  user_id uuid,
  tipo text NOT NULL,
  titulo text NOT NULL,
  mensagem text NOT NULL,
  link text,
  lida boolean DEFAULT false NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.pagamento_config (
  id integer DEFAULT 1 NOT NULL,
  pix_payload text,
  favorecido text,
  documento text,
  instrucoes text,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_by uuid
);

CREATE TABLE IF NOT EXISTS public.payroll_adjustment_audit_logs (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid,
  action text NOT NULL,
  entity_type text,
  entity_id uuid,
  description text,
  old_data jsonb,
  new_data jsonb,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.permutas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  professor_a_id uuid NOT NULL,
  professor_b_id uuid NOT NULL,
  data_a date NOT NULL,
  horarios_a integer[] NOT NULL,
  materia_a_id uuid NOT NULL,
  turma_a_id uuid NOT NULL,
  data_b date NOT NULL,
  horarios_b integer[] NOT NULL,
  materia_b_id uuid NOT NULL,
  turma_b_id uuid NOT NULL,
  observacao text,
  status text DEFAULT 'pendente_b'::text NOT NULL,
  aceito_b_em timestamp with time zone,
  aprovado_admin_em timestamp with time zone,
  aprovado_por uuid,
  motivo_rejeicao text,
  registro_a_id uuid,
  registro_b_id uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.professor_materias (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  professor_id uuid NOT NULL,
  materia_id uuid NOT NULL
);

CREATE TABLE IF NOT EXISTS public.professores (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  cpf text,
  email text,
  telefone text,
  valor_hora_aula numeric(10,2) DEFAULT 0,
  chave_pix text,
  status text DEFAULT 'ativo'::text,
  pin text,
  created_at timestamp with time zone DEFAULT now(),
  agencia_bb text,
  conta_bb text,
  pin_tentativas integer DEFAULT 0 NOT NULL,
  pin_bloqueado_ate timestamp with time zone,
  tem_pin boolean GENERATED ALWAYS AS ((pin IS NOT NULL)) STORED,
  user_id uuid
);

CREATE TABLE IF NOT EXISTS public.protocolo_anexos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  protocolo_id uuid NOT NULL,
  tramite_id uuid,
  tipo_anexo text NOT NULL,
  nome_arquivo text NOT NULL,
  storage_path text NOT NULL,
  mime text,
  tamanho bigint,
  sha256 text,
  enviado_por uuid,
  sensivel boolean DEFAULT false NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.protocolo_tipos (
  id text NOT NULL,
  nome text NOT NULL,
  descricao text DEFAULT ''::text NOT NULL,
  instrucoes_aluno text DEFAULT ''::text NOT NULL,
  campos jsonb DEFAULT '[]'::jsonb NOT NULL,
  anexos jsonb DEFAULT '[]'::jsonb NOT NULL,
  etapas jsonb DEFAULT '[]'::jsonb NOT NULL,
  prazo_regimental jsonb,
  prazo_resposta_dias_uteis integer DEFAULT 5 NOT NULL,
  gera_documento text,
  ativo boolean DEFAULT true NOT NULL,
  ordem integer DEFAULT 0 NOT NULL,
  prazo_analise_dias_uteis integer DEFAULT 5 NOT NULL,
  lembrete_dias_antes integer DEFAULT 1 NOT NULL,
  lembrete_repetir_dias integer DEFAULT 2 NOT NULL,
  escalar_apos_dias integer DEFAULT 3 NOT NULL,
  copia_secretaria boolean DEFAULT true NOT NULL
);

CREATE TABLE IF NOT EXISTS public.protocolo_tramites (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  protocolo_id uuid NOT NULL,
  etapa integer NOT NULL,
  setor_id text,
  acao text NOT NULL,
  parecer text,
  dados jsonb DEFAULT '{}'::jsonb NOT NULL,
  visivel_aluno boolean DEFAULT true NOT NULL,
  user_id uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.protocolos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  numero text NOT NULL,
  tipo_id text NOT NULL,
  aluno_id uuid NOT NULL,
  curso_id text NOT NULL,
  turma_id uuid,
  dados jsonb DEFAULT '{}'::jsonb NOT NULL,
  status text DEFAULT 'aberto'::text NOT NULL,
  etapa_atual integer DEFAULT 1 NOT NULL,
  setor_atual text,
  fora_do_prazo boolean DEFAULT false NOT NULL,
  prazo_resposta_em date,
  aberto_em timestamp with time zone DEFAULT now() NOT NULL,
  concluido_em timestamp with time zone,
  decisao text,
  parecer_final text,
  cancelado_em timestamp with time zone,
  updated_at timestamp with time zone DEFAULT now() NOT NULL,
  etapa_desde timestamp with time zone DEFAULT now() NOT NULL,
  ultimo_lembrete_em timestamp with time zone,
  lembretes_enviados integer DEFAULT 0 NOT NULL,
  escalado_em timestamp with time zone
);

CREATE TABLE IF NOT EXISTS public.prova_geracao_arquivos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  prova_geracao_id uuid NOT NULL,
  aluno_id uuid,
  aluno_nome text NOT NULL,
  arquivo_url text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.prova_geracoes (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  prova_id uuid NOT NULL,
  pdf_lote_url text,
  quantidade_alunos integer DEFAULT 0 NOT NULL,
  gerado_por uuid,
  gerado_em timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.prova_modelos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  descricao text,
  arquivo_url text,
  ativo boolean DEFAULT true NOT NULL,
  checklist jsonb DEFAULT '[]'::jsonb NOT NULL,
  campos jsonb DEFAULT '{}'::jsonb NOT NULL,
  created_by uuid,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.provas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  professor_id uuid NOT NULL,
  titulo text NOT NULL,
  materia_id uuid NOT NULL,
  turma_id uuid NOT NULL,
  modelo_id uuid,
  data_prova date NOT NULL,
  arquivo_original_url text NOT NULL,
  status text DEFAULT 'aprovada'::text NOT NULL,
  checklist_resultado jsonb DEFAULT '[]'::jsonb NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.provas_audit_logs (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  prova_id uuid,
  actor text NOT NULL,
  action text NOT NULL,
  detalhe jsonb,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.push_subscriptions (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  endpoint text NOT NULL,
  p256dh text NOT NULL,
  auth text NOT NULL,
  professor_id uuid,
  user_id uuid,
  role text DEFAULT 'professor'::text NOT NULL,
  user_agent text,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.registros_ponto (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  professor_id uuid NOT NULL,
  materia_id uuid NOT NULL,
  turma_id uuid NOT NULL,
  data date NOT NULL,
  horarios integer[] NOT NULL,
  quantidade_horarios integer NOT NULL,
  carga_horaria integer NOT NULL,
  valor_total numeric(10,2) NOT NULL,
  observacao text,
  created_at timestamp with time zone DEFAULT now(),
  updated_at timestamp with time zone,
  latitude double precision,
  longitude double precision,
  retroativo boolean DEFAULT false NOT NULL,
  justificativa text,
  anexo_url text,
  status_aprovacao text DEFAULT 'aprovado'::text NOT NULL,
  aprovado_por uuid,
  aprovado_em timestamp with time zone,
  motivo_rejeicao text,
  substituicao boolean DEFAULT false NOT NULL,
  professor_substituido_id uuid,
  tipo_registro text DEFAULT 'normal'::text,
  origem text,
  competencia_pagamento date,
  gerado_por uuid,
  gerado_em timestamp with time zone,
  vinculo_processamento uuid
);

CREATE TABLE IF NOT EXISTS public.registros_ponto_administrativo (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  funcionario_id uuid NOT NULL,
  data date NOT NULL,
  tipo_marcacao text NOT NULL,
  horario_previsto time without time zone,
  horario_real timestamp with time zone DEFAULT now() NOT NULL,
  diferenca_minutos integer,
  status text,
  justificativa text,
  latitude double precision,
  longitude double precision,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  status_aprovacao text DEFAULT 'aprovado'::text NOT NULL,
  retroativo boolean DEFAULT false NOT NULL,
  motivo_rejeicao text,
  aprovado_em timestamp with time zone,
  aprovado_por uuid,
  justificativa_retroativa text
);

CREATE TABLE IF NOT EXISTS public.setor_membros (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  setor_id text NOT NULL,
  user_id uuid NOT NULL,
  curso_id text,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.setores (
  id text NOT NULL,
  nome text NOT NULL,
  ativo boolean DEFAULT true NOT NULL
);

CREATE TABLE IF NOT EXISTS public.turma_alunos (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  turma_id uuid NOT NULL,
  nome text NOT NULL,
  matricula text,
  ativo boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.turma_juncoes (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  turma_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
  ativo boolean DEFAULT true NOT NULL,
  created_at timestamp with time zone DEFAULT now() NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.turma_materias (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  turma_id uuid NOT NULL,
  materia_id uuid NOT NULL
);

CREATE TABLE IF NOT EXISTS public.turmas (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nome text NOT NULL,
  curso_id text NOT NULL,
  periodo text,
  turno text DEFAULT 'Noturno'::text,
  created_at timestamp with time zone DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.user_roles (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  user_id uuid NOT NULL,
  role app_role NOT NULL
);

CREATE TABLE IF NOT EXISTS public.usuario_preferencias (
  user_id uuid NOT NULL,
  email_notificacoes boolean DEFAULT true NOT NULL,
  updated_at timestamp with time zone DEFAULT now() NOT NULL
);

-- =====================================================================
-- Funções
-- =====================================================================
CREATE OR REPLACE FUNCTION public._aluno_qr_segredo(_aluno uuid)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v text;
BEGIN
SELECT segredo INTO v FROM public.aluno_qr WHERE aluno_id = _aluno;
IF v IS NULL THEN
INSERT INTO public.aluno_qr (aluno_id) VALUES (_aluno) ON CONFLICT (aluno_id) DO NOTHING;
SELECT segredo INTO v FROM public.aluno_qr WHERE aluno_id = _aluno;
END IF;
RETURN v;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._carga_horaria(p_qtd integer)
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT COALESCE(p_qtd, 0) * public._minutos_por_horario();
$function$
;

CREATE OR REPLACE FUNCTION public._conecta_email_tecnico(_email text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT coalesce(_email, '') ILIKE '%@aluno.sigep.com.br';
$function$
;

CREATE OR REPLACE FUNCTION public._coord_validate(p_prof_id uuid, p_pin text)
 RETURNS text[]
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE v_row RECORD;
BEGIN
  SELECT p.id, p.pin, p.status, p.pin_tentativas, p.pin_bloqueado_ate, c.cursos
    INTO v_row
  FROM public.professores p
  JOIN public.coordenadores c ON c.professor_id = p.id
  WHERE p.id = p_prof_id;

  IF v_row.id IS NULL OR v_row.status <> 'ativo' OR v_row.pin IS NULL THEN
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  IF v_row.pin_bloqueado_ate IS NOT NULL AND v_row.pin_bloqueado_ate > now() THEN
    RAISE EXCEPTION 'Muitas tentativas. Tente novamente em alguns minutos.' USING ERRCODE = '28000';
  END IF;

  IF v_row.pin <> crypt(p_pin, v_row.pin) THEN
    PERFORM public._registrar_falha_pin('professores', p_prof_id);
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  UPDATE public.professores SET pin_tentativas = 0, pin_bloqueado_ate = NULL WHERE id = p_prof_id;
  RETURN v_row.cursos;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._curso_nome(_curso text)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT coalesce((SELECT c->>'nome' FROM public.app_settings s, jsonb_array_elements(s.data->'cursos') c
WHERE c->>'id' = _curso LIMIT 1), _curso);
$function$
;

CREATE OR REPLACE FUNCTION public._documento_codigo()
 RETURNS text
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
alfa constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
b bytea;
corpo text;
soma int;
i int;
v text;
BEGIN
LOOP
b := uuid_send(gen_random_uuid());
corpo := '';
soma := 0;
FOR i IN 0..6 LOOP
corpo := corpo || substr(alfa, (get_byte(b, i) % 32) + 1, 1);
soma := soma + (get_byte(b, i) % 32) * (2 * i + 1);
END LOOP;
corpo := corpo || substr(alfa, (soma % 32) + 1, 1);
v := 'IPD-' || substr(corpo, 1, 4) || '-' || substr(corpo, 5, 4);
EXIT WHEN NOT EXISTS (SELECT 1 FROM public.documentos WHERE codigo = v);
END LOOP;
RETURN v;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._documento_criar(p_modelo text, p_protocolo uuid, p_dados jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_modelo public.documento_modelos;
v_p public.protocolos;
v_aluno public.alunos;
v_ev public.eventos;
v_tipo_nome text;
v_snap jsonb;
v_doc public.documentos;
v_sig jsonb;
v_uid uuid;
v_titulo text;
v_extra jsonb := '{}';
v_hash text;
BEGIN
SELECT * INTO v_modelo FROM public.documento_modelos WHERE id = p_modelo AND ativo;
IF v_modelo.id IS NULL THEN
RETURN NULL;
END IF;
p_dados := coalesce(p_dados, '{}');
IF p_protocolo IS NOT NULL THEN
SELECT * INTO v_p FROM public.protocolos WHERE id = p_protocolo;
SELECT nome INTO v_tipo_nome FROM public.protocolo_tipos WHERE id = v_p.tipo_id;
SELECT * INTO v_aluno FROM public.alunos WHERE id = v_p.aluno_id;
ELSIF p_dados ? 'aluno_id' THEN
SELECT * INTO v_aluno FROM public.alunos WHERE id = (p_dados->>'aluno_id')::uuid;
END IF;
IF p_modelo = 'extrato_horas' THEN
v_extra := jsonb_build_object('horas', coalesce((
SELECT jsonb_agg(jsonb_build_object('categoria', c.nome, 'descricao', h.descricao, 'emissor', h.emissor,
'data', h.data_atividade, 'horas_declaradas', h.horas_declaradas,
'horas_deferidas', h.horas_deferidas, 'deste_protocolo', h.protocolo_id = v_p.id)
ORDER BY h.data_atividade NULLS LAST, h.created_at)
FROM public.aluno_horas_complementares h JOIN public.ac_categorias c ON c.id = h.categoria_id
WHERE h.aluno_id = v_aluno.id), '[]'::jsonb),
'total_horas', (SELECT coalesce(sum(horas_deferidas), 0) FROM public.aluno_horas_complementares WHERE aluno_id = v_aluno.id));
ELSIF p_modelo IN ('termo_aceite_tcc', 'homologacao_tcc') THEN
v_extra := jsonb_build_object('tcc', (
SELECT jsonb_build_object('titulo', t.titulo, 'situacao', t.situacao, 'nota_final', t.nota_final,
'orientador', (SELECT nome FROM public.professores WHERE id = t.orientador_id),
'homologado_em', t.homologado_em)
FROM public.aluno_tcc t WHERE t.aluno_id = v_aluno.id));
ELSIF p_modelo = 'deferimento_segunda_chamada' THEN
v_extra := jsonb_build_object(
'disciplina', (SELECT nome FROM public.materias WHERE id = nullif(v_p.dados->>'materia_id', '')::uuid),
'professor', (SELECT nome FROM public.professores WHERE id = nullif(v_p.dados->>'professor_id', '')::uuid));
END IF;
IF p_dados ? 'evento_id' THEN
SELECT * INTO v_ev FROM public.eventos WHERE id = (p_dados->>'evento_id')::uuid;
v_extra := v_extra || jsonb_build_object('evento', jsonb_build_object(
'id', v_ev.id, 'titulo', v_ev.titulo, 'local', v_ev.local,
'local_frase', CASE WHEN coalesce(v_ev.local, '') = '' THEN '' ELSE ', em ' || v_ev.local END,
'carga_horaria', rtrim(rtrim(to_char(v_ev.carga_horaria, 'FM999990.0'), '0'), '.'),
'data', CASE WHEN (v_ev.inicio AT TIME ZONE 'America/Fortaleza')::date = (v_ev.fim AT TIME ZONE 'America/Fortaleza')::date
THEN to_char(v_ev.inicio AT TIME ZONE 'America/Fortaleza', 'DD/MM/YYYY')
ELSE to_char(v_ev.inicio AT TIME ZONE 'America/Fortaleza', 'DD/MM/YYYY') || ' a ' || to_char(v_ev.fim AT TIME ZONE 'America/Fortaleza', 'DD/MM/YYYY') END,
'inicio', to_char(v_ev.inicio AT TIME ZONE 'America/Fortaleza', 'YYYY-MM-DD"T"HH24:MI:SS'),
'fim', to_char(v_ev.fim AT TIME ZONE 'America/Fortaleza', 'YYYY-MM-DD"T"HH24:MI:SS')));
END IF;
v_titulo := coalesce(nullif(p_dados->>'titulo', ''),
CASE WHEN v_ev.id IS NOT NULL THEN coalesce(v_modelo.layout->>'titulo', v_modelo.nome) || ' — ' || v_ev.titulo END,
v_modelo.nome || coalesce(' — ' || v_p.numero, ''));
v_snap := jsonb_build_object(
'modelo', v_modelo.id,
'modelo_nome', v_modelo.nome,
'titulo', v_titulo,
'emitido_em', to_char(now() AT TIME ZONE 'America/Fortaleza', 'YYYY-MM-DD"T"HH24:MI:SS'),
'aluno', CASE WHEN v_aluno.id IS NULL THEN NULL ELSE jsonb_build_object(
'nome', v_aluno.nome, 'matricula', v_aluno.matricula, 'cpf', v_aluno.cpf,
'curso_id', v_aluno.curso_id, 'curso_nome', public._curso_nome(v_aluno.curso_id),
'turma', (SELECT nome FROM public.turmas WHERE id = v_aluno.turma_id)) END,
'protocolo', CASE WHEN v_p.id IS NULL THEN NULL ELSE jsonb_build_object(
'numero', v_p.numero, 'tipo_id', v_p.tipo_id, 'tipo_nome', v_tipo_nome,
'aberto_em', to_char(v_p.aberto_em AT TIME ZONE 'America/Fortaleza', 'YYYY-MM-DD"T"HH24:MI:SS'),
'status', v_p.status, 'decisao', v_p.decisao, 'parecer_final', v_p.parecer_final,
'fora_do_prazo', v_p.fora_do_prazo, 'dados', v_p.dados) END,
'texto', p_dados->>'texto',
'layout', CASE WHEN v_modelo.layout = '{}'::jsonb THEN NULL ELSE v_modelo.layout END
) || v_extra;
v_snap := jsonb_strip_nulls(v_snap) || jsonb_build_object('aluno', v_snap->'aluno', 'protocolo', v_snap->'protocolo');
v_hash := encode(sha256(convert_to(v_snap::text, 'UTF8')), 'hex');
INSERT INTO public.documentos (codigo, modelo_id, titulo, aluno_id, protocolo_id, snapshot, emitido_por)
VALUES (public._documento_codigo(), v_modelo.id, v_titulo, v_aluno.id, v_p.id, v_snap, auth.uid())
RETURNING * INTO v_doc;
FOR v_sig IN SELECT * FROM jsonb_array_elements(v_modelo.signatarios) ORDER BY (value->>'ordem')::int LOOP
IF v_sig->>'papel' = 'institucional' THEN
INSERT INTO public.documento_assinaturas (documento_id, ordem, papel, cargo, nome_signatario, status, assinado_em, sha256_snapshot)
VALUES (v_doc.id, (v_sig->>'ordem')::int, 'institucional', v_sig->>'cargo', v_sig->>'nome', 'assinado', now(), v_hash);
CONTINUE;
END IF;
v_uid := CASE v_sig->>'papel'
WHEN 'aluno' THEN v_aluno.user_id
WHEN 'decisor' THEN auth.uid()
WHEN 'usuario' THEN nullif(v_sig->>'user_id', '')::uuid
WHEN 'coordenador' THEN (SELECT t.user_id FROM public.protocolo_tramites t
WHERE t.protocolo_id = v_p.id AND t.setor_id IN ('coordenacao','comissao_tcc')
AND t.acao IN ('deferir','concluir') ORDER BY t.created_at DESC LIMIT 1)
WHEN 'secretaria' THEN CASE WHEN public.is_secretaria() THEN auth.uid() END
ELSE NULL END;
INSERT INTO public.documento_assinaturas (documento_id, ordem, papel, cargo, signatario_user_id)
VALUES (v_doc.id, (v_sig->>'ordem')::int, v_sig->>'papel', v_sig->>'cargo', v_uid);
END LOOP;
IF p_modelo = 'comprovante_protocolo' AND v_aluno.user_id = auth.uid() THEN
UPDATE public.documento_assinaturas
SET status = 'assinado', assinado_em = now(), nome_signatario = v_aluno.nome, sha256_snapshot = v_hash,
ip_informado = split_part(coalesce(current_setting('request.headers', true)::json->>'x-forwarded-for', ''), ',', 1)
WHERE documento_id = v_doc.id AND papel = 'aluno';
END IF;
IF NOT EXISTS (SELECT 1 FROM public.documento_assinaturas WHERE documento_id = v_doc.id AND status = 'pendente') THEN
UPDATE public.documentos SET status = 'assinado' WHERE id = v_doc.id;
ELSE
PERFORM public._notificar_signatario(v_doc.id);
END IF;
RETURN v_doc.id;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._documento_pode_ver(d documentos)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT (d.aluno_id IS NOT NULL AND d.aluno_id = public.current_aluno_id())
OR public.is_secretaria()
OR EXISTS (SELECT 1 FROM public.documento_assinaturas a WHERE a.documento_id = d.id AND a.signatario_user_id = auth.uid())
OR EXISTS (SELECT 1 FROM public.protocolos p WHERE p.id = d.protocolo_id AND public._protocolo_pode_ver(p));
$function$
;

CREATE OR REPLACE FUNCTION public._email_chave()
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT decrypted_secret FROM vault.decrypted_secrets WHERE name = 'conecta_resend_api_key' LIMIT 1;
$function$
;

CREATE OR REPLACE FUNCTION public._email_enfileirar(_para text, _assunto text, _titulo text, _mensagem text, _url text, _origem text, _ref text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF coalesce(trim(_para), '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN RETURN; END IF;
INSERT INTO public.email_fila (para, assunto, html, texto, origem, ref_id)
VALUES (lower(trim(_para)), left(_assunto, 200), public._email_html(_titulo, _mensagem, NULL, _url),
_titulo || E'\n\n' || coalesce(_mensagem, '') || CASE WHEN coalesce(_url, '') = '' THEN '' ELSE E'\n\n' || _url END,
coalesce(_origem, 'notificacao'), _ref);
END;
$function$
;

CREATE OR REPLACE FUNCTION public._email_html(_titulo text, _mensagem text, _botao text, _url text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT
'<!doctype html><html lang="pt-BR"><body style="margin:0;padding:0;background:#f6f5f1;font-family:Arial,Helvetica,sans-serif;color:#17251d">'
|| '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f6f5f1;padding:24px 12px"><tr><td align="center">'
|| '<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:560px;background:#ffffff;border:1px solid #e3e6e1;border-radius:8px;overflow:hidden">'
|| '<tr><td style="background:#0b1f3f;padding:18px 24px"><span style="font-family:Georgia,serif;font-size:19px;font-weight:bold;color:#ffffff">SIGEP Conecta</span>'
|| '<br><span style="font-size:11px;letter-spacing:2px;color:#a9bcd6;text-transform:uppercase">SIGEP</span></td></tr>'
|| '<tr><td style="height:3px;background:#d9a227;line-height:3px;font-size:0">&nbsp;</td></tr>'
|| '<tr><td style="padding:28px 24px 8px"><h1 style="margin:0 0 12px;font-family:Georgia,serif;font-size:21px;color:#0b1f3f">' || public._html(_titulo) || '</h1>'
|| '<p style="margin:0;font-size:15px;line-height:1.6;color:#35463c;white-space:pre-line">' || public._html(_mensagem) || '</p></td></tr>'
|| CASE WHEN coalesce(_url, '') = '' THEN '' ELSE
'<tr><td style="padding:20px 24px 8px"><a href="' || public._html(_url) || '" style="display:inline-block;background:#174d36;color:#ffffff;text-decoration:none;font-weight:bold;font-size:14px;padding:12px 22px;border-radius:6px">'
|| public._html(coalesce(nullif(_botao, ''), 'Abrir no SIGEP Conecta')) || '</a></td></tr>' END
|| '<tr><td style="padding:24px;font-size:12px;color:#7a8494;border-top:1px solid #eceff3">Mensagem automática do SIGEP Conecta — Secretaria Acadêmica — SIGEP. '
|| 'Para deixar de receber avisos por e-mail, desative em Meus dados.</td></tr>'
|| '</table></td></tr></table></body></html>';
$function$
;

CREATE OR REPLACE FUNCTION public._evento_checkin_aberto(e eventos)
 RETURNS boolean
 LANGUAGE sql
 STABLE
AS $function$
SELECT e.status = 'publicado'
AND now() BETWEEN e.inicio - make_interval(mins => e.checkin_abre_min) AND e.fim + make_interval(mins => e.checkin_fecha_min);
$function$
;

CREATE OR REPLACE FUNCTION public._evento_json(e eventos, _aluno uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT (to_jsonb(e) - 'segredo') || jsonb_build_object(
'inscritos', (SELECT count(*) FROM public.evento_inscricoes i WHERE i.evento_id = e.id AND i.status = 'inscrito' AND i.pagamento_status <> 'recusado'),
'presentes', (SELECT count(*) FROM public.evento_inscricoes i WHERE i.evento_id = e.id AND i.presente),
'pagamentos_em_analise', (SELECT count(*) FROM public.evento_inscricoes i WHERE i.evento_id = e.id AND i.status = 'inscrito' AND i.pagamento_status = 'em_analise'),
'checkin_aberto', e.status = 'publicado' AND now() BETWEEN e.inicio - make_interval(mins => e.checkin_abre_min) AND e.fim + make_interval(mins => e.checkin_fecha_min),
'minha', (SELECT jsonb_build_object('id', i.id, 'status', i.status, 'presente', i.presente, 'checkin_em', i.checkin_em,
'documento_id', i.documento_id, 'horas_lancadas', i.horas_lancadas,
'pagamento_status', i.pagamento_status, 'pagamento_valor', i.pagamento_valor,
'pagamento_obs', i.pagamento_obs, 'comprovante_enviado_em', i.comprovante_enviado_em,
'pagamento_analisado_em', i.pagamento_analisado_em)
FROM public.evento_inscricoes i WHERE i.evento_id = e.id AND i.aluno_id = _aluno));
$function$
;

CREATE OR REPLACE FUNCTION public._evento_pode_editar(e eventos)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT public.is_secretaria() OR (public.is_equipe() AND e.criado_por = auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public._evento_registrar_presenca(e eventos, _aluno uuid, _modo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_i public.evento_inscricoes;
v_al public.alunos;
v_info jsonb;
BEGIN
SELECT * INTO v_al FROM public.alunos WHERE id = _aluno;
v_info := jsonb_build_object('nome', v_al.nome, 'matricula', v_al.matricula, 'curso', public._curso_nome(v_al.curso_id), 'aluno_id', v_al.id);
SELECT * INTO v_i FROM public.evento_inscricoes WHERE evento_id = e.id AND aluno_id = _aluno FOR UPDATE;
IF e.valor > 0 THEN
IF v_i.id IS NULL OR v_i.status = 'cancelado' OR v_i.pagamento_status <> 'aprovado' THEN
RETURN jsonb_build_object('ok', false, 'motivo', 'pagamento', 'aluno', v_info,
'mensagem', v_al.nome || CASE
WHEN v_i.id IS NULL OR v_i.status = 'cancelado' THEN ' não tem ingresso para este evento.'
WHEN v_i.pagamento_status = 'em_analise' THEN ': comprovante enviado, mas o pagamento ainda não foi confirmado.'
ELSE ': pagamento não confirmado.' END);
END IF;
ELSIF v_i.id IS NULL OR v_i.status = 'cancelado' THEN
IF NOT e.permite_sem_inscricao AND _modo <> 'manual' THEN
RETURN jsonb_build_object('ok', false, 'motivo', 'nao_inscrito', 'mensagem', v_al.nome || ' não está inscrito(a) neste evento.', 'aluno', v_info);
END IF;
INSERT INTO public.evento_inscricoes (evento_id, aluno_id) VALUES (e.id, _aluno)
ON CONFLICT (evento_id, aluno_id) DO UPDATE SET status = 'inscrito'
RETURNING * INTO v_i;
END IF;
IF v_i.presente THEN
RETURN jsonb_build_object('ok', true, 'ja_presente', true, 'mensagem', 'Presença já registrada às ' ||
to_char(v_i.checkin_em AT TIME ZONE 'America/Fortaleza', 'HH24:MI') || '.', 'aluno', v_info);
END IF;
UPDATE public.evento_inscricoes SET presente = true, checkin_em = now(), checkin_por = auth.uid(), checkin_modo = _modo
WHERE id = v_i.id;
RETURN jsonb_build_object('ok', true, 'ja_presente', false, 'mensagem', 'Presença confirmada.', 'aluno', v_info);
END;
$function$
;

CREATE OR REPLACE FUNCTION public._evento_visivel_aluno(e eventos, _curso text)
 RETURNS boolean
 LANGUAGE sql
 STABLE
AS $function$
SELECT e.status IN ('publicado','encerrado') AND (cardinality(e.cursos) = 0 OR _curso = ANY(e.cursos));
$function$
;

CREATE OR REPLACE FUNCTION public._eventos_rotina()
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
r public.eventos;
n int := 0;
BEGIN
FOR r IN SELECT * FROM public.eventos
WHERE status = 'publicado' AND lembrete_enviado_em IS NULL
AND inicio BETWEEN now() AND now() + interval '30 hours' LOOP
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'aluno', a.user_id, 'evento', 'Lembrete: ' || r.titulo,
to_char(r.inicio AT TIME ZONE 'America/Fortaleza', 'DD/MM "às" HH24:MI') || coalesce(' — ' || r.local, '') ||
E'.\nNa entrada, abra seu QR no SIGEP Conecta para registrar presença.', '/conecta/eventos/' || r.id
FROM public.evento_inscricoes i JOIN public.alunos a ON a.id = i.aluno_id
WHERE i.evento_id = r.id AND i.status = 'inscrito' AND a.user_id IS NOT NULL;
UPDATE public.eventos SET lembrete_enviado_em = now() WHERE id = r.id;
n := n + 1;
END LOOP;
UPDATE public.eventos SET status = 'encerrado', updated_at = now()
WHERE status = 'publicado' AND fim + make_interval(mins => checkin_fecha_min) < now() - interval '1 day';
RETURN n;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._func_adm_validate(p_id uuid, p_pin text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE v_row RECORD;
BEGIN
  SELECT id, pin, ativo, pin_tentativas, pin_bloqueado_ate
    INTO v_row
  FROM public.funcionarios_administrativos
  WHERE id = p_id;

  IF v_row.id IS NULL OR v_row.ativo <> true OR v_row.pin IS NULL THEN
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  IF v_row.pin_bloqueado_ate IS NOT NULL AND v_row.pin_bloqueado_ate > now() THEN
    RAISE EXCEPTION 'Muitas tentativas. Tente novamente em alguns minutos.' USING ERRCODE = '28000';
  END IF;

  IF v_row.pin <> crypt(p_pin, v_row.pin) THEN
    PERFORM public._registrar_falha_pin('funcionarios_administrativos', p_id);
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  UPDATE public.funcionarios_administrativos SET pin_tentativas = 0, pin_bloqueado_ate = NULL WHERE id = p_id;
  RETURN true;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._hash_pin_trigger()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
BEGIN
  IF NEW.pin IS NOT NULL AND NEW.pin !~ '^\$2[aby]\$' THEN
    NEW.pin := crypt(NEW.pin, gen_salt('bf'));
  END IF;
  NEW.pin_tentativas := 0;
  NEW.pin_bloqueado_ate := NULL;
  RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._haversine_m(lat1 double precision, lon1 double precision, lat2 double precision, lon2 double precision)
 RETURNS double precision
 LANGUAGE plpgsql
 IMMUTABLE
 SET search_path TO ''
AS $function$
DECLARE r constant double precision := 6371000;
        dlat double precision; dlon double precision; a double precision;
BEGIN
  dlat := radians(lat2 - lat1); dlon := radians(lon2 - lon1);
  a := sin(dlat/2)^2 + cos(radians(lat1))*cos(radians(lat2))*sin(dlon/2)^2;
  RETURN r * 2 * atan2(sqrt(a), sqrt(1-a));
END $function$
;

CREATE OR REPLACE FUNCTION public._hmac_curto(_msg text, _segredo_hex text, _tam integer)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'public', 'extensions'
AS $function$
SELECT left(encode(extensions.hmac(convert_to(_msg, 'UTF8'), decode(_segredo_hex, 'hex'), 'sha256'), 'hex'), _tam);
$function$
;

CREATE OR REPLACE FUNCTION public._hoje()
 RETURNS date
 LANGUAGE sql
 STABLE
AS $function$
SELECT (now() AT TIME ZONE 'America/Fortaleza')::date;
$function$
;

CREATE OR REPLACE FUNCTION public._html(_t text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT replace(replace(replace(replace(coalesce(_t, ''), '&', '&amp;'), '<', '&lt;'), '>', '&gt;'), '"', '&quot;');
$function$
;

CREATE OR REPLACE FUNCTION public._janela_qr()
 RETURNS bigint
 LANGUAGE sql
 STABLE
AS $function$
SELECT floor(extract(epoch FROM now()) / 30)::bigint;
$function$
;

CREATE OR REPLACE FUNCTION public._mascarar_nome(_nome text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT string_agg(CASE WHEN t.n = 1 THEN t.w ELSE upper(left(t.w, 1)) || '***' END, ' ' ORDER BY t.n)
FROM regexp_split_to_table(trim(coalesce(_nome, '')), '\s+') WITH ORDINALITY AS t(w, n)
WHERE t.w <> '' AND (t.n = 1 OR lower(t.w) NOT IN ('de','da','do','das','dos','e'));
$function$
;

CREATE OR REPLACE FUNCTION public._matricula_norm(t text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT upper(regexp_replace(coalesce(t, ''), '[^0-9A-Za-z]', '', 'g'));
$function$
;

CREATE OR REPLACE FUNCTION public._minutos_pagamento_hora_aula()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT COALESCE((
    SELECT GREATEST(COALESCE((data->>'minutos_pagamento_hora_aula')::int, 60), 1)
    FROM public.app_settings
    WHERE id = 'global'
  ), 60)
$function$
;

CREATE OR REPLACE FUNCTION public._minutos_por_horario()
 RETURNS integer
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT 60;
$function$
;

CREATE OR REPLACE FUNCTION public._nome_confere(p_digitado text, p_nome text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
WITH d AS (SELECT array(SELECT x FROM unnest(string_to_array(public._nome_norm(p_digitado), ' ')) x
WHERE length(x) >= 2 AND x NOT IN ('DE', 'DA', 'DO', 'DAS', 'DOS')) AS t),
n AS (SELECT string_to_array(public._nome_norm(p_nome), ' ') AS t)
SELECT coalesce(cardinality(d.t) >= 1 AND d.t[1] = n.t[1] AND d.t <@ n.t, false) FROM d, n;
$function$
;

CREATE OR REPLACE FUNCTION public._nome_norm(t text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT btrim(regexp_replace(regexp_replace(upper(translate(coalesce(t, ''),
'áàâãäåéèêëíìîïóòôõöúùûüçñýÁÀÂÃÄÅÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑÝ',
'aaaaaaeeeeiiiiooooouuuucnyAAAAAAEEEEIIIIOOOOOUUUUCNY')), '[^A-Z ]', ' ', 'g'), '\s+', ' ', 'g'));
$function$
;

CREATE OR REPLACE FUNCTION public._nome_usuario(_uid uuid)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT coalesce(
(SELECT nome FROM public.professores WHERE user_id = _uid LIMIT 1),
(SELECT nome FROM public.alunos WHERE user_id = _uid LIMIT 1),
(SELECT nullif(raw_user_meta_data->>'nome', '') FROM auth.users WHERE id = _uid),
(SELECT email::text FROM auth.users WHERE id = _uid));
$function$
;

CREATE OR REPLACE FUNCTION public._notificacao_para_email()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_cfg public.email_config;
v_para text;
v_link text;
BEGIN
SELECT * INTO v_cfg FROM public.email_config WHERE id = 1;
IF v_cfg.id IS NULL OR NOT v_cfg.ativo THEN RETURN NEW; END IF;
IF NEW.user_id IS NOT NULL THEN
IF EXISTS (SELECT 1 FROM public.usuario_preferencias WHERE user_id = NEW.user_id AND NOT email_notificacoes) THEN RETURN NEW; END IF;
SELECT coalesce(nullif(a.email, ''), u.email::text) INTO v_para
FROM auth.users u LEFT JOIN public.alunos a ON a.user_id = u.id WHERE u.id = NEW.user_id;
ELSIF NEW.professor_id IS NOT NULL AND v_cfg.avisar_professores THEN
SELECT email INTO v_para FROM public.professores WHERE id = NEW.professor_id;
END IF;
IF v_para IS NULL OR public._conecta_email_tecnico(v_para) THEN RETURN NEW; END IF;
v_link := regexp_replace(coalesce(NEW.link, ''), '^/central', '/conecta');
PERFORM public._email_enfileirar(v_para, NEW.titulo, NEW.titulo, NEW.mensagem,
CASE WHEN v_link = '' THEN NULL ELSE rtrim(v_cfg.app_url, '/') || v_link END, 'notificacao', NEW.id::text);
RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._notificar_aluno(p protocolos, _titulo text, _mensagem text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'aluno', a.user_id, 'protocolo', _titulo, _mensagem, '/conecta/protocolos/' || p.id
FROM public.alunos a WHERE a.id = p.aluno_id AND a.user_id IS NOT NULL;
$function$
;

CREATE OR REPLACE FUNCTION public._notificar_secretaria(p protocolos, _titulo text, _mensagem text)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT DISTINCT 'equipe', u.uid, 'protocolo', _titulo, _mensagem, '/conecta/equipe/protocolos/' || p.id
FROM (SELECT r.user_id AS uid FROM public.user_roles r WHERE r.role = 'secretaria'
UNION SELECT m.user_id FROM public.setor_membros m WHERE m.setor_id = 'secretaria') u
WHERE u.uid IS NOT NULL;
$function$
;

CREATE OR REPLACE FUNCTION public._notificar_setor(p protocolos, _titulo text, _mensagem text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_qtd int;
BEGIN
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT DISTINCT 'equipe', u.uid, 'protocolo', _titulo, _mensagem, '/conecta/equipe/protocolos/' || p.id
FROM (
SELECT m.user_id AS uid FROM public.setor_membros m
WHERE m.setor_id = p.setor_atual AND (m.curso_id IS NULL OR m.curso_id = p.curso_id)
UNION
SELECT pr.user_id FROM public.coordenadores c JOIN public.professores pr ON pr.id = c.professor_id
WHERE p.setor_atual IN ('coordenacao','comissao_tcc') AND pr.user_id IS NOT NULL AND p.curso_id = ANY(c.cursos)
UNION
SELECT r.user_id FROM public.user_roles r WHERE p.setor_atual = 'secretaria' AND r.role = 'secretaria'
) u
WHERE u.uid IS NOT NULL;
GET DIAGNOSTICS v_qtd = ROW_COUNT;
IF v_qtd = 0 THEN
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT DISTINCT 'admin', r.user_id, 'protocolo', _titulo,
_mensagem || ' — Atenção: nenhum responsável cadastrado para ' ||
coalesce((SELECT nome FROM public.setores WHERE id = p.setor_atual), p.setor_atual) ||
' (' || public._curso_nome(p.curso_id) || '). Configure em Admin › Equipe e setores.',
'/admin/protocolos/' || p.id
FROM public.user_roles r WHERE r.role = 'admin';
END IF;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._notificar_signatario(_doc uuid)
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'equipe', a.signatario_user_id, 'assinatura', 'Documento aguardando sua assinatura', d.titulo, '/conecta/assinaturas'
FROM public.documento_assinaturas a JOIN public.documentos d ON d.id = a.documento_id
WHERE a.documento_id = _doc AND a.status = 'pendente' AND d.status = 'aguardando_assinatura'
AND a.signatario_user_id IS NOT NULL AND a.signatario_user_id IS DISTINCT FROM auth.uid()
AND a.ordem = (SELECT min(ordem) FROM public.documento_assinaturas WHERE documento_id = _doc AND status = 'pendente');
$function$
;

CREATE OR REPLACE FUNCTION public._pode_assinar(a documento_assinaturas, d documentos)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT a.status = 'pendente' AND d.status = 'aguardando_assinatura' AND auth.uid() IS NOT NULL AND (
a.signatario_user_id = auth.uid()
OR (a.signatario_user_id IS NULL AND CASE a.papel
WHEN 'coordenador' THEN public.coordena_curso(d.snapshot#>>'{aluno,curso_id}')
OR public.pode_atuar_setor('comissao_tcc', d.snapshot#>>'{aluno,curso_id}')
WHEN 'secretaria' THEN public.is_secretaria()
WHEN 'diretor' THEN public.has_any_role(ARRAY['diretor','admin']::public.app_role[]) OR public.membro_setor('direcao')
ELSE false END))
AND NOT EXISTS (SELECT 1 FROM public.documento_assinaturas o
WHERE o.documento_id = a.documento_id AND o.status = 'pendente' AND o.ordem < a.ordem);
$function$
;

CREATE OR REPLACE FUNCTION public._prof_validate(p_prof_id uuid, p_pin text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE v_row RECORD;
BEGIN
  SELECT id, pin, status, pin_tentativas, pin_bloqueado_ate
    INTO v_row
  FROM public.professores
  WHERE id = p_prof_id;

  IF v_row.id IS NULL OR v_row.status <> 'ativo' OR v_row.pin IS NULL THEN
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  IF v_row.pin_bloqueado_ate IS NOT NULL AND v_row.pin_bloqueado_ate > now() THEN
    RAISE EXCEPTION 'Muitas tentativas. Tente novamente em alguns minutos.' USING ERRCODE = '28000';
  END IF;

  IF v_row.pin <> crypt(p_pin, v_row.pin) THEN
    PERFORM public._registrar_falha_pin('professores', p_prof_id);
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  UPDATE public.professores SET pin_tentativas = 0, pin_bloqueado_ate = NULL WHERE id = p_prof_id;
  RETURN true;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._protocolo_copia_secretaria()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NEW.setor_atual IS DISTINCT FROM 'secretaria'
AND coalesce((SELECT copia_secretaria FROM public.protocolo_tipos WHERE id = NEW.tipo_id), true) THEN
PERFORM public._notificar_secretaria(NEW, 'Novo protocolo ' || NEW.numero || ' (acompanhamento)',
(SELECT nome FROM public.protocolo_tipos WHERE id = NEW.tipo_id) || ' — ' ||
(SELECT nome FROM public.alunos WHERE id = NEW.aluno_id) || '. Em análise por ' ||
coalesce((SELECT nome FROM public.setores WHERE id = NEW.setor_atual), NEW.setor_atual) || '.');
END IF;
RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._protocolo_gravar_anexos(p protocolos, t protocolo_tipos, _anexos jsonb, _tramite uuid, _livre boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
a jsonb;
def jsonb;
obj record;
v_path text;
v_tipo text;
v_cont jsonb := '{}';
BEGIN
FOR a IN SELECT * FROM jsonb_array_elements(coalesce(_anexos, '[]')) LOOP
v_path := a->>'storage_path';
v_tipo := coalesce(a->>'tipo_anexo', '');
def := NULL;
IF v_path IS NULL OR v_path NOT LIKE p.aluno_id::text || '/' || p.id::text || '/%' THEN
RAISE EXCEPTION 'Anexo em local inválido' USING ERRCODE = '22023';
END IF;
SELECT d INTO def FROM jsonb_array_elements(t.anexos) d WHERE d->>'id' = v_tipo;
IF def IS NULL AND NOT (_livre AND v_tipo = 'complemento') THEN
RAISE EXCEPTION 'Tipo de anexo inválido: %', v_tipo USING ERRCODE = '22023';
END IF;
SELECT o.name, o.metadata INTO obj FROM storage.objects o WHERE o.bucket_id = 'protocolos' AND o.name = v_path;
IF NOT FOUND THEN
RAISE EXCEPTION 'Arquivo não encontrado: %', coalesce(a->>'nome_arquivo', v_path) USING ERRCODE = '22023';
END IF;
IF coalesce((obj.metadata->>'size')::bigint, 0) > coalesce((def->>'max_mb')::numeric, 10) * 1024 * 1024 THEN
RAISE EXCEPTION 'Arquivo acima do tamanho permitido: %', a->>'nome_arquivo' USING ERRCODE = '22023';
END IF;
IF def IS NOT NULL AND NOT (def->'mimes' ? coalesce(obj.metadata->>'mimetype', '')) THEN
RAISE EXCEPTION 'Formato não aceito para %: %', def->>'rotulo', a->>'nome_arquivo' USING ERRCODE = '22023';
END IF;
INSERT INTO public.protocolo_anexos (protocolo_id, tramite_id, tipo_anexo, nome_arquivo, storage_path, mime, tamanho, sha256, enviado_por, sensivel)
VALUES (p.id, _tramite, v_tipo, coalesce(nullif(a->>'nome_arquivo', ''), 'arquivo'), v_path,
obj.metadata->>'mimetype', (obj.metadata->>'size')::bigint, a->>'sha256', auth.uid(),
coalesce((def->>'sensivel')::boolean, false));
v_cont := jsonb_set(v_cont, ARRAY[v_tipo], to_jsonb(coalesce((v_cont->>v_tipo)::int, 0) + 1));
END LOOP;
RETURN v_cont;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._protocolo_pode_ver(p protocolos)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT p.aluno_id = public.current_aluno_id()
OR public.is_secretaria()
OR public.pode_atuar_setor(p.setor_atual, p.curso_id)
OR EXISTS (SELECT 1 FROM public.protocolo_tramites t
WHERE t.protocolo_id = p.id AND t.setor_id IS NOT NULL
AND public.pode_atuar_setor(t.setor_id, p.curso_id));
$function$
;

CREATE OR REPLACE FUNCTION public._protocolo_pode_ver_sensivel(p protocolos)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT p.aluno_id = public.current_aluno_id() OR public.is_secretaria() OR public.coordena_curso(p.curso_id);
$function$
;

CREATE OR REPLACE FUNCTION public._protocolo_prazos()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_dias int;
BEGIN
SELECT prazo_analise_dias_uteis INTO v_dias FROM public.protocolo_tipos WHERE id = NEW.tipo_id;
IF TG_OP = 'INSERT' THEN
NEW.prazo_resposta_em := public.dias_uteis_apos(public._hoje(), coalesce(v_dias, 5));
NEW.etapa_desde := now();
ELSIF NEW.status IN ('aberto','em_analise')
AND (NEW.etapa_atual <> OLD.etapa_atual OR NEW.setor_atual IS DISTINCT FROM OLD.setor_atual OR OLD.status = 'aguardando_aluno') THEN
NEW.prazo_resposta_em := public.dias_uteis_apos(public._hoje(), coalesce(v_dias, 5));
NEW.etapa_desde := now();
NEW.ultimo_lembrete_em := NULL; NEW.lembretes_enviados := 0; NEW.escalado_em := NULL;
ELSIF NEW.status = 'aguardando_aluno' AND OLD.status <> 'aguardando_aluno' THEN
NEW.etapa_desde := now();
NEW.ultimo_lembrete_em := NULL; NEW.lembretes_enviados := 0; NEW.escalado_em := NULL;
END IF;
RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._registrar_falha_pin(p_tabela text, p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM dblink_exec(
    'dbname=' || current_database() || ' user=' || current_user,
    format(
      'UPDATE public.%I SET pin_tentativas = pin_tentativas + 1,
         pin_bloqueado_ate = CASE WHEN pin_tentativas + 1 >= 5 THEN now() + interval ''15 minutes'' ELSE pin_bloqueado_ate END
       WHERE id = %L',
      p_tabela, p_id
    )
  );
EXCEPTION WHEN OTHERS THEN
  NULL;
END;
$function$
;

CREATE OR REPLACE FUNCTION public._valor_total(p_qtd integer, p_valor_hora_aula numeric)
 RETURNS numeric
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT ROUND(COALESCE(p_qtd, 0) * COALESCE(p_valor_hora_aula, 0), 2);
$function$
;

CREATE OR REPLACE FUNCTION public._valor_vazio(v jsonb)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
AS $function$
SELECT v IS NULL OR v = 'null'::jsonb OR v = '""'::jsonb OR v = '[]'::jsonb
OR (jsonb_typeof(v) = 'string' AND trim(v #>> '{}') = '');
$function$
;

CREATE OR REPLACE FUNCTION public.aluno_disciplinas()
 RETURNS TABLE(materia_id uuid, nome text, professor_id uuid, professor_nome text, dias_semana integer[])
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT m.id, m.nome, h1.professor_id, pr.nome,
coalesce((SELECT array_agg(DISTINCT h.dia_semana) FROM public.horarios_aula h
WHERE h.turma_id = a.turma_id AND h.materia_id = m.id), '{}')
FROM public.alunos a
JOIN public.turma_materias tm ON tm.turma_id = a.turma_id
JOIN public.materias m ON m.id = tm.materia_id
LEFT JOIN LATERAL (SELECT h.professor_id FROM public.horarios_aula h
WHERE h.turma_id = a.turma_id AND h.materia_id = m.id
ORDER BY h.dia_semana, h.horario_id LIMIT 1) h1 ON true
LEFT JOIN public.professores pr ON pr.id = h1.professor_id
WHERE a.user_id = auth.uid() AND auth.uid() IS NOT NULL
ORDER BY m.nome;
$function$
;

CREATE OR REPLACE FUNCTION public.aluno_pre_validar(p_matricula text, p_cpf text, p_nascimento date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_chave text := 'vinc:' || lower(trim(coalesce(p_matricula, '')));
v_t public.acesso_tentativas;
v_aluno public.alunos;
BEGIN
INSERT INTO public.acesso_tentativas (chave) VALUES (v_chave) ON CONFLICT (chave) DO NOTHING;
SELECT * INTO v_t FROM public.acesso_tentativas WHERE chave = v_chave FOR UPDATE;
IF v_t.bloqueado_ate IS NOT NULL AND v_t.bloqueado_ate > now() THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Muitas tentativas. Aguarde 15 minutos e tente de novo.');
END IF;
IF v_t.janela_inicio < now() - interval '15 minutes' THEN
UPDATE public.acesso_tentativas SET tentativas = 0, janela_inicio = now(), bloqueado_ate = NULL WHERE chave = v_chave;
v_t.tentativas := 0;
END IF;
SELECT * INTO v_aluno FROM public.alunos
WHERE lower(matricula) = lower(trim(p_matricula))
AND cpf = regexp_replace(coalesce(p_cpf, ''), '\D', '', 'g')
AND data_nascimento = p_nascimento
AND situacao <> 'cancelado';
IF v_aluno.id IS NULL THEN
UPDATE public.acesso_tentativas
SET tentativas = v_t.tentativas + 1,
bloqueado_ate = CASE WHEN v_t.tentativas + 1 >= 5 THEN now() + interval '15 minutes' END
WHERE chave = v_chave;
RETURN jsonb_build_object('ok', false, 'erro', 'Não foi possível confirmar seus dados. Confira matrícula, CPF e data de nascimento ou procure a secretaria.');
END IF;
IF v_aluno.user_id IS NOT NULL THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Esta matrícula já tem conta. Entre pela tela inicial ou use "Esqueci minha senha".');
END IF;
RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.aluno_qr_credencial()
 RETURNS jsonb
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT jsonb_build_object('aluno_id', a.id, 'segredo', public._aluno_qr_segredo(a.id), 'nome', a.nome, 'matricula', a.matricula,
'curso', public._curso_nome(a.curso_id))
FROM public.alunos a WHERE a.user_id = auth.uid() AND auth.uid() IS NOT NULL;
$function$
;

CREATE OR REPLACE FUNCTION public.aluno_vincular_conta(p_matricula text, p_cpf text, p_nascimento date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_uid uuid := auth.uid();
v_chave text := 'vinc:' || lower(trim(coalesce(p_matricula, '')));
v_t public.acesso_tentativas;
v_aluno public.alunos;
v_erro constant jsonb := jsonb_build_object('ok', false, 'erro', 'Não foi possível confirmar seus dados. Confira matrícula, CPF e data de nascimento ou procure a secretaria.');
BEGIN
IF v_uid IS NULL THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Sessão expirada. Entre novamente.');
END IF;
IF EXISTS (SELECT 1 FROM public.alunos WHERE user_id = v_uid) THEN
RETURN jsonb_build_object('ok', true, 'ja_vinculado', true);
END IF;
INSERT INTO public.acesso_tentativas (chave) VALUES (v_chave) ON CONFLICT (chave) DO NOTHING;
SELECT * INTO v_t FROM public.acesso_tentativas WHERE chave = v_chave FOR UPDATE;
IF v_t.bloqueado_ate IS NOT NULL AND v_t.bloqueado_ate > now() THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Muitas tentativas. Aguarde 15 minutos e tente de novo.');
END IF;
IF v_t.janela_inicio < now() - interval '15 minutes' THEN
UPDATE public.acesso_tentativas SET tentativas = 0, janela_inicio = now(), bloqueado_ate = NULL WHERE chave = v_chave;
v_t.tentativas := 0;
END IF;
SELECT * INTO v_aluno FROM public.alunos
WHERE lower(matricula) = lower(trim(p_matricula))
AND cpf = regexp_replace(coalesce(p_cpf, ''), '\D', '', 'g')
AND data_nascimento = p_nascimento
AND user_id IS NULL
AND situacao <> 'cancelado';
IF v_aluno.id IS NULL THEN
UPDATE public.acesso_tentativas
SET tentativas = v_t.tentativas + 1,
bloqueado_ate = CASE WHEN v_t.tentativas + 1 >= 5 THEN now() + interval '15 minutes' END
WHERE chave = v_chave;
RETURN v_erro;
END IF;
UPDATE public.alunos SET user_id = v_uid, updated_at = now() WHERE id = v_aluno.id;
INSERT INTO public.user_roles (user_id, role)
SELECT v_uid, 'aluno' WHERE NOT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = v_uid AND role = 'aluno');
DELETE FROM public.acesso_tentativas WHERE chave = v_chave;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id)
VALUES (v_uid, 'vincular_conta', 'alunos', v_aluno.id::text);
RETURN jsonb_build_object('ok', true, 'aluno_id', v_aluno.id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.alunos_excluir(p_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_a public.alunos;
v_exc int := 0;
v_bloq jsonb := '[]';
BEGIN
IF NOT public.is_secretaria() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
FOR v_a IN SELECT * FROM public.alunos WHERE id = ANY(coalesce(p_ids, '{}')) LOOP
IF EXISTS (SELECT 1 FROM public.protocolos WHERE aluno_id = v_a.id) OR EXISTS (SELECT 1 FROM public.documentos WHERE aluno_id = v_a.id) THEN
v_bloq := v_bloq || jsonb_build_object('id', v_a.id, 'nome', v_a.nome);
CONTINUE;
END IF;
DELETE FROM public.alunos WHERE id = v_a.id;
IF v_a.user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = v_a.user_id AND role::text <> 'aluno') THEN
DELETE FROM auth.users WHERE id = v_a.user_id;
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, old_data)
VALUES (auth.uid(), 'excluir', 'alunos', v_a.id::text, to_jsonb(v_a));
v_exc := v_exc + 1;
END LOOP;
RETURN jsonb_build_object('excluidos', v_exc, 'bloqueados', v_bloq);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.alunos_importar(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
r jsonb;
v_mat text;
v_nome text;
v_curso text;
v_per int;
v_turma uuid;
v_ins int := 0;
v_dup_mat jsonb := '[]';
v_dup_nome jsonb := '[]';
v_erros jsonb := '[]';
BEGIN
IF NOT public.is_secretaria() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
FOR r IN SELECT * FROM jsonb_array_elements(coalesce(p, '[]')) LOOP
v_mat := btrim(coalesce(r->>'matricula', ''));
v_nome := upper(regexp_replace(btrim(coalesce(r->>'nome', '')), '\s+', ' ', 'g'));
v_curso := r->>'curso_id';
v_per := nullif(r->>'periodo', '')::int;
IF v_mat = '' OR v_nome = '' OR v_curso IS NULL THEN
v_erros := v_erros || jsonb_build_object('matricula', v_mat, 'nome', v_nome, 'erro', 'dados incompletos');
CONTINUE;
END IF;
IF EXISTS (SELECT 1 FROM public.alunos WHERE public._matricula_norm(matricula) = public._matricula_norm(v_mat)) THEN
v_dup_mat := v_dup_mat || jsonb_build_object('matricula', v_mat, 'nome', v_nome);
CONTINUE;
END IF;
IF EXISTS (SELECT 1 FROM public.alunos WHERE public._nome_norm(nome) = public._nome_norm(v_nome)) THEN
v_dup_nome := v_dup_nome || jsonb_build_object('matricula', v_mat, 'nome', v_nome);
CONTINUE;
END IF;
v_turma := NULL;
IF v_per IS NOT NULL AND v_per BETWEEN 1 AND 20 THEN
SELECT id INTO v_turma FROM public.turmas WHERE curso_id = v_curso AND periodo = v_per || 'º Período' ORDER BY created_at LIMIT 1;
IF v_turma IS NULL THEN
INSERT INTO public.turmas (curso_id, nome, periodo, turno)
VALUES (v_curso, upper(v_curso) || ' ' || v_per || 'º Período', v_per || 'º Período', 'Noturno')
RETURNING id INTO v_turma;
END IF;
END IF;
INSERT INTO public.alunos (matricula, nome, curso_id, turma_id, situacao)
VALUES (v_mat, v_nome, v_curso, v_turma,
CASE WHEN r->>'situacao' IN ('ativo','trancado','formado','cancelado') THEN r->>'situacao' ELSE 'ativo' END);
v_ins := v_ins + 1;
END LOOP;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'importar', 'alunos', NULL, jsonb_build_object('inseridos', v_ins, 'matricula_repetida', jsonb_array_length(v_dup_mat),
'nome_repetido', jsonb_array_length(v_dup_nome)));
RETURN jsonb_build_object('inseridos', v_ins, 'matricula_repetida', v_dup_mat, 'nome_repetido', v_dup_nome, 'erros', v_erros);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.aprovar_ponto_admin(p_id uuid, p_acao text, p_motivo text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_user uuid := auth.uid();
BEGIN
  IF NOT public.has_role(v_user,'admin') THEN RAISE EXCEPTION 'sem permissão'; END IF;
  IF p_acao NOT IN ('aprovar','rejeitar') THEN RAISE EXCEPTION 'ação inválida'; END IF;
  IF p_acao = 'rejeitar' AND (p_motivo IS NULL OR length(trim(p_motivo)) < 3) THEN
    RAISE EXCEPTION 'motivo obrigatório';
  END IF;

  UPDATE public.registros_ponto_administrativo SET
    status_aprovacao = CASE p_acao WHEN 'aprovar' THEN 'aprovado' ELSE 'rejeitado' END,
    aprovado_em = now(), aprovado_por = v_user,
    motivo_rejeicao = CASE WHEN p_acao='rejeitar' THEN p_motivo ELSE NULL END
  WHERE id = p_id;

  RETURN jsonb_build_object('ok', true);
END $function$
;

CREATE OR REPLACE FUNCTION public.bater_ponto_admin(p_func_id uuid, p_pin text, p_tipo text, p_justificativa text DEFAULT NULL::text, p_lat double precision DEFAULT NULL::double precision, p_lng double precision DEFAULT NULL::double precision)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_escala RECORD; v_previsto time; v_real timestamptz := now();
  v_diff int; v_status text; v_id uuid; v_dup boolean;
  v_hora_real time; v_cfg jsonb; v_lat double precision; v_lng double precision; v_raio int;
  v_dist double precision;
BEGIN
  PERFORM public._func_adm_validate(p_func_id, p_pin);
  IF p_tipo NOT IN ('entrada_expediente','saida_intervalo','retorno_intervalo','saida_expediente') THEN
    RAISE EXCEPTION 'tipo de marcação inválido';
  END IF;

  -- Geofence
  SELECT data INTO v_cfg FROM public.app_settings WHERE id='global';
  v_lat := COALESCE((v_cfg->'geofence'->>'lat')::double precision, -4.4647169738555);
  v_lng := COALESCE((v_cfg->'geofence'->>'lng')::double precision, -43.87996726799305);
  v_raio := COALESCE((v_cfg->'geofence'->>'raio_m')::int, 900);
  IF p_lat IS NULL OR p_lng IS NULL THEN
    RAISE EXCEPTION 'GPS_OBRIGATORIO';
  END IF;
  v_dist := public._haversine_m(p_lat, p_lng, v_lat, v_lng);
  IF v_dist > v_raio THEN
    RAISE EXCEPTION 'FORA_DA_AREA: % m (máx %)', round(v_dist)::int, v_raio;
  END IF;

  SELECT e.* INTO v_escala
  FROM public.escalas_administrativas e
  JOIN public.funcionarios_administrativos f ON f.escala_id = e.id
  WHERE f.id = p_func_id;

  v_previsto := CASE p_tipo
    WHEN 'entrada_expediente' THEN v_escala.entrada_prevista
    WHEN 'saida_intervalo'    THEN v_escala.saida_intervalo_prevista
    WHEN 'retorno_intervalo'  THEN v_escala.retorno_intervalo_previsto
    WHEN 'saida_expediente'   THEN v_escala.saida_prevista
  END;

  v_hora_real := (v_real AT TIME ZONE 'America/Fortaleza')::time;

  IF v_previsto IS NOT NULL THEN
    v_diff := EXTRACT(EPOCH FROM (v_hora_real - v_previsto))/60;
  ELSE v_diff := 0; END IF;

  v_status := CASE
    WHEN v_previsto IS NULL THEN 'extra'
    WHEN abs(v_diff) <= 5 THEN 'no_horario'
    WHEN abs(v_diff) < 30 THEN 'tolerancia'
    WHEN v_diff >= 30 AND p_tipo IN ('entrada_expediente','retorno_intervalo') THEN 'atraso'
    WHEN v_diff <= -30 AND p_tipo IN ('saida_expediente','saida_intervalo') THEN 'saida_antecipada'
    WHEN v_diff > 0 AND p_tipo IN ('saida_expediente','saida_intervalo') THEN 'extra'
    ELSE 'tolerancia'
  END;

  IF v_status IN ('atraso','saida_antecipada') AND (p_justificativa IS NULL OR length(trim(p_justificativa)) < 3) THEN
    RAISE EXCEPTION 'JUSTIFICATIVA_OBRIGATORIA';
  END IF;

  SELECT EXISTS(
    SELECT 1 FROM public.registros_ponto_administrativo
    WHERE funcionario_id = p_func_id AND tipo_marcacao = p_tipo
      AND horario_real > now() - interval '5 minutes'
  ) INTO v_dup;
  IF v_dup THEN RAISE EXCEPTION 'Marcação duplicada recente'; END IF;

  INSERT INTO public.registros_ponto_administrativo(
    funcionario_id, data, tipo_marcacao, horario_previsto, horario_real,
    diferenca_minutos, status, justificativa, latitude, longitude,
    status_aprovacao, retroativo
  ) VALUES (
    p_func_id, (v_real AT TIME ZONE 'America/Fortaleza')::date,
    p_tipo, v_previsto, v_real, v_diff, v_status, p_justificativa, p_lat, p_lng,
    'aprovado', false
  ) RETURNING id INTO v_id;

  RETURN jsonb_build_object('ok',true,'id',v_id,'status',v_status,'diferenca_minutos',v_diff);
END $function$
;

CREATE OR REPLACE FUNCTION public.bater_ponto_admin_retroativo(p_func_id uuid, p_pin text, p_data date, p_tipo text, p_hora time without time zone, p_justificativa text, p_lat double precision DEFAULT NULL::double precision, p_lng double precision DEFAULT NULL::double precision)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_escala RECORD; v_previsto time; v_id uuid; v_diff int; v_status text;
  v_real timestamptz;
BEGIN
  PERFORM public._func_adm_validate(p_func_id, p_pin);
  IF p_tipo NOT IN ('entrada_expediente','saida_intervalo','retorno_intervalo','saida_expediente') THEN
    RAISE EXCEPTION 'tipo inválido';
  END IF;
  IF p_data >= (now() AT TIME ZONE 'America/Fortaleza')::date THEN
    RAISE EXCEPTION 'use ponto normal para hoje';
  END IF;
  IF p_justificativa IS NULL OR length(trim(p_justificativa)) < 5 THEN
    RAISE EXCEPTION 'JUSTIFICATIVA_OBRIGATORIA';
  END IF;

  SELECT e.* INTO v_escala
  FROM public.escalas_administrativas e
  JOIN public.funcionarios_administrativos f ON f.escala_id = e.id
  WHERE f.id = p_func_id;

  v_previsto := CASE p_tipo
    WHEN 'entrada_expediente' THEN v_escala.entrada_prevista
    WHEN 'saida_intervalo'    THEN v_escala.saida_intervalo_prevista
    WHEN 'retorno_intervalo'  THEN v_escala.retorno_intervalo_previsto
    WHEN 'saida_expediente'   THEN v_escala.saida_prevista
  END;

  v_real := (p_data + p_hora) AT TIME ZONE 'America/Fortaleza';
  v_diff := CASE WHEN v_previsto IS NULL THEN 0 ELSE EXTRACT(EPOCH FROM (p_hora - v_previsto))/60 END;
  v_status := 'pendente';

  INSERT INTO public.registros_ponto_administrativo(
    funcionario_id, data, tipo_marcacao, horario_previsto, horario_real,
    diferenca_minutos, status, justificativa, latitude, longitude,
    status_aprovacao, retroativo, justificativa_retroativa
  ) VALUES (
    p_func_id, p_data, p_tipo, v_previsto, v_real, v_diff,
    v_status, p_justificativa, p_lat, p_lng,
    'pendente', true, p_justificativa
  ) RETURNING id INTO v_id;

  INSERT INTO public.notificacoes(destino_role, tipo, titulo, mensagem, link)
  VALUES ('admin','retroativo_admin_pendente',
          'Ponto retroativo administrativo',
          'Há um ponto retroativo aguardando aprovação.',
          '/admin/registros');

  RETURN jsonb_build_object('ok',true,'id',v_id);
END $function$
;

CREATE OR REPLACE FUNCTION public.cancelar_ajuste(p_id uuid, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_tipo text;
  v_status text;
  v_old jsonb;
BEGIN
  IF NOT public.has_role(v_user, 'admin') THEN
    RAISE EXCEPTION 'sem permissão';
  END IF;

  IF p_id IS NULL THEN
    RAISE EXCEPTION 'id é obrigatório';
  END IF;

  IF p_motivo IS NULL OR length(trim(p_motivo)) < 3 THEN
    RAISE EXCEPTION 'motivo de cancelamento é obrigatório';
  END IF;

  SELECT
    tipo_registro,
    status_aprovacao,
    jsonb_build_object(
      'id', id,
      'professor_id', professor_id,
      'data', data,
      'quantidade_horarios', quantidade_horarios,
      'valor_total', valor_total,
      'tipo_registro', tipo_registro,
      'status_aprovacao', status_aprovacao
    )
  INTO v_tipo, v_status, v_old
  FROM public.registros_ponto
  WHERE id = p_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'registro não encontrado';
  END IF;

  IF v_tipo = 'normal' OR v_tipo IS NULL THEN
    RAISE EXCEPTION 'apenas registros de ajuste podem ser cancelados por esta função';
  END IF;

  IF v_status = 'rejeitado' THEN
    RAISE EXCEPTION 'este registro já está cancelado/rejeitado';
  END IF;

  UPDATE public.registros_ponto
  SET
    status_aprovacao = 'rejeitado',
    motivo_rejeicao = trim(p_motivo)
  WHERE id = p_id;

  INSERT INTO public.payroll_adjustment_audit_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    description,
    old_data
  )
  VALUES (
    v_user,
    'cancelar_ajuste',
    'registro_ponto',
    p_id,
    'Cancelamento de ajuste — motivo: ' || trim(p_motivo),
    v_old
  );

  RETURN jsonb_build_object(
    'ok', true,
    'id', p_id,
    'motivo', trim(p_motivo)
  );
END;
$function$
;

CREATE OR REPLACE FUNCTION public.check_horario_duplicado()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO 'public'
AS $function$
DECLARE
  h INTEGER;
  conflito RECORD;
  v_juncao_turmas uuid[];
  v_juncao_materias uuid[];
BEGIN
  IF NEW.status_aprovacao = 'rejeitado' THEN
    RETURN NEW;
  END IF;

  SELECT COALESCE(array_agg(DISTINCT t), '{}')::uuid[]
    INTO v_juncao_turmas
  FROM public.turma_juncoes j,
       LATERAL unnest(j.turma_ids) AS t
  WHERE j.ativo = true AND NEW.turma_id = ANY(j.turma_ids);

  SELECT COALESCE(array_agg(DISTINCT m), '{}')::uuid[]
    INTO v_juncao_materias
  FROM public.materia_juncoes j,
       LATERAL unnest(j.materia_ids) AS m
  WHERE j.ativo = true AND NEW.materia_id = ANY(j.materia_ids);

  FOREACH h IN ARRAY NEW.horarios LOOP
    SELECT id, turma_id, materia_id INTO conflito
    FROM public.registros_ponto
    WHERE professor_id = NEW.professor_id
      AND data = NEW.data
      AND h = ANY(horarios)
      AND status_aprovacao <> 'rejeitado'
      AND id <> COALESCE(NEW.id, '00000000-0000-0000-0000-000000000000'::uuid)
      AND NOT (turma_id = ANY(v_juncao_turmas))
      AND NOT (materia_id = ANY(v_juncao_materias))
    LIMIT 1;

    IF FOUND THEN
      RAISE EXCEPTION 'Horário % já registrado para este professor nesta data', h
        USING ERRCODE = 'unique_violation';
    END IF;
  END LOOP;
  RETURN NEW;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.conecta_entrar(p_nome text, p_matricula text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
v_mat text := public._matricula_norm(p_matricula);
v_ip text;
v_a public.alunos;
v_uid uuid;
v_email text;
v_senha text;
BEGIN
BEGIN
v_ip := nullif(btrim(split_part(coalesce(current_setting('request.headers', true)::json->>'x-forwarded-for', ''), ',', 1)), '');
EXCEPTION WHEN others THEN v_ip := NULL;
END;
IF length(v_mat) < 3 OR length(public._nome_norm(p_nome)) < 2 THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Informe seu nome e sua matrícula.');
END IF;
IF (SELECT count(*) FROM public.conecta_login_falhas WHERE matricula = v_mat AND em > now() - interval '15 minutes') >= 6
OR (v_ip IS NOT NULL AND (SELECT count(*) FROM public.conecta_login_falhas WHERE ip = v_ip AND em > now() - interval '15 minutes') >= 40) THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Muitas tentativas sem sucesso. Aguarde 15 minutos e tente de novo.');
END IF;
SELECT * INTO v_a FROM public.alunos WHERE public._matricula_norm(matricula) = v_mat;
IF v_a.id IS NULL OR NOT public._nome_confere(p_nome, v_a.nome) THEN
INSERT INTO public.conecta_login_falhas (matricula, ip) VALUES (v_mat, v_ip);
DELETE FROM public.conecta_login_falhas WHERE em < now() - interval '1 day';
RETURN jsonb_build_object('ok', false, 'erro', 'Nome ou matrícula não conferem. Digite seu primeiro nome e a matrícula como consta na Secretaria.');
END IF;
IF v_a.situacao <> 'ativo' THEN
RETURN jsonb_build_object('ok', false, 'erro', 'Sua matrícula não está ativa no momento. Procure a Secretaria Acadêmica.');
END IF;
v_senha := encode(gen_random_bytes(24), 'hex');
IF v_a.user_id IS NULL THEN
v_email := 'm' || lower(v_mat) || '@aluno.sigep.com.br';
SELECT id INTO v_uid FROM auth.users WHERE email = v_email;
IF v_uid IS NULL THEN
v_uid := gen_random_uuid();
INSERT INTO auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
confirmation_token, recovery_token, email_change_token_new, email_change,
email_change_token_current, phone_change, phone_change_token, reauthentication_token,
is_sso_user, is_anonymous)
VALUES ('00000000-0000-0000-0000-000000000000', v_uid, 'authenticated', 'authenticated', v_email,
crypt(v_senha, gen_salt('bf', 10)), now(),
'{"provider":"email","providers":["email"]}'::jsonb,
jsonb_build_object('nome', v_a.nome, 'tipo', 'aluno', 'acesso', 'matricula'), now(), now(),
'', '', '', '', '', '', '', '', false, false);
INSERT INTO auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
VALUES (v_uid::text, v_uid, jsonb_build_object('sub', v_uid::text, 'email', v_email, 'email_verified', true),
'email', now(), now(), now());
END IF;
UPDATE public.alunos SET user_id = v_uid, updated_at = now() WHERE id = v_a.id;
ELSE
v_uid := v_a.user_id;
SELECT email INTO v_email FROM auth.users WHERE id = v_uid;
END IF;
UPDATE auth.users SET encrypted_password = crypt(v_senha, gen_salt('bf', 10)), updated_at = now(), banned_until = NULL
WHERE id = v_uid;
INSERT INTO public.user_roles (user_id, role) VALUES (v_uid, 'aluno') ON CONFLICT (user_id, role) DO NOTHING;
DELETE FROM public.conecta_login_falhas WHERE matricula = v_mat;
RETURN jsonb_build_object('ok', true, 'email', v_email, 'senha', v_senha,
'nome', initcap(lower(split_part(v_a.nome, ' ', 1))));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.conecta_finalizar_entrada()
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
UPDATE auth.users SET encrypted_password = crypt(encode(gen_random_bytes(24), 'hex'), gen_salt('bf', 6))
WHERE id = auth.uid() AND auth.uid() IS NOT NULL
AND EXISTS (SELECT 1 FROM public.alunos WHERE user_id = auth.uid())
AND NOT public.is_equipe();
$function$
;

CREATE OR REPLACE FUNCTION public.conecta_lembretes()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
r record;
v_p public.protocolos;
v_hoje date := public._hoje();
v_dias int;
v_txt text;
v_prot int := 0;
v_esc int := 0;
v_doc int := 0;
v_ev int := 0;
BEGIN
FOR r IN
SELECT p.*, t.nome AS tipo_nome, t.lembrete_dias_antes, t.lembrete_repetir_dias, t.escalar_apos_dias,
a.nome AS aluno_nome
FROM public.protocolos p JOIN public.protocolo_tipos t ON t.id = p.tipo_id JOIN public.alunos a ON a.id = p.aluno_id
WHERE p.status IN ('aberto','em_analise','aguardando_aluno') AND p.prazo_resposta_em IS NOT NULL
LOOP
SELECT * INTO v_p FROM public.protocolos WHERE id = r.id;
v_dias := r.prazo_resposta_em - v_hoje;
v_txt := CASE WHEN v_dias > 1 THEN 'vence em ' || v_dias || ' dias (' || to_char(r.prazo_resposta_em, 'DD/MM') || ')'
WHEN v_dias = 1 THEN 'vence amanhã (' || to_char(r.prazo_resposta_em, 'DD/MM') || ')'
WHEN v_dias = 0 THEN 'vence hoje'
ELSE 'está atrasado há ' || abs(v_dias) || ' dia(s)' END;
IF v_dias <= r.lembrete_dias_antes
AND (r.ultimo_lembrete_em IS NULL OR (r.ultimo_lembrete_em AT TIME ZONE 'America/Fortaleza')::date <= v_hoje - r.lembrete_repetir_dias) THEN
IF r.status = 'aguardando_aluno' THEN
PERFORM public._notificar_aluno(v_p, 'Lembrete: responda à pendência do protocolo ' || r.numero,
'O prazo para responder à solicitação da ' || coalesce((SELECT nome FROM public.setores WHERE id = r.setor_atual), 'equipe') || ' ' || v_txt || '.');
ELSE
PERFORM public._notificar_setor(v_p, 'Lembrete: protocolo ' || r.numero || ' ' || v_txt,
r.tipo_nome || ' — ' || r.aluno_nome || '. Prazo da etapa: ' || to_char(r.prazo_resposta_em, 'DD/MM/YYYY') || '.');
END IF;
UPDATE public.protocolos SET ultimo_lembrete_em = now(), lembretes_enviados = lembretes_enviados + 1 WHERE id = r.id;
v_prot := v_prot + 1;
END IF;
IF v_dias < 0 AND abs(v_dias) >= r.escalar_apos_dias AND r.escalado_em IS NULL THEN
IF r.status = 'aguardando_aluno' THEN
PERFORM public._notificar_setor(v_p, 'Aluno sem resposta — protocolo ' || r.numero,
'O prazo de resposta do aluno venceu em ' || to_char(r.prazo_resposta_em, 'DD/MM/YYYY') || '. Decida se encerra (indeferir) ou aguarda.');
ELSE
PERFORM public._notificar_secretaria(v_p, 'Protocolo atrasado — ' || r.numero,
r.tipo_nome || ' — ' || r.aluno_nome || ': etapa parada desde ' || to_char(r.etapa_desde AT TIME ZONE 'America/Fortaleza', 'DD/MM/YYYY') ||
', prazo vencido em ' || to_char(r.prazo_resposta_em, 'DD/MM/YYYY') || '.');
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'admin', ur.user_id, 'protocolo', 'Protocolo atrasado — ' || r.numero,
r.tipo_nome || ' — ' || r.aluno_nome || '. Prazo vencido em ' || to_char(r.prazo_resposta_em, 'DD/MM/YYYY') || '.',
'/admin/protocolos/' || r.id
FROM public.user_roles ur WHERE ur.role = 'admin';
END IF;
UPDATE public.protocolos SET escalado_em = now() WHERE id = r.id;
v_esc := v_esc + 1;
END IF;
END LOOP;
FOR r IN
SELECT d.id, d.titulo, d.snapshot#>>'{aluno,curso_id}' AS curso, a.papel, a.signatario_user_id
FROM public.documentos d
JOIN LATERAL (SELECT * FROM public.documento_assinaturas x WHERE x.documento_id = d.id AND x.status = 'pendente' ORDER BY x.ordem LIMIT 1) a ON true
WHERE d.status = 'aguardando_assinatura' AND d.emitido_em < now() - interval '1 day'
AND (d.ultimo_lembrete_em IS NULL OR d.ultimo_lembrete_em < now() - interval '2 days')
LOOP
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT DISTINCT 'equipe', u.uid, 'assinatura', 'Lembrete: documento aguardando assinatura', r.titulo, '/conecta/assinaturas'
FROM (
SELECT r.signatario_user_id AS uid
UNION SELECT ur.user_id FROM public.user_roles ur WHERE r.signatario_user_id IS NULL AND r.papel = 'secretaria' AND ur.role = 'secretaria'
UNION SELECT ur.user_id FROM public.user_roles ur WHERE r.signatario_user_id IS NULL AND r.papel = 'diretor' AND ur.role = 'diretor'
UNION SELECT pr.user_id FROM public.coordenadores c JOIN public.professores pr ON pr.id = c.professor_id
WHERE r.signatario_user_id IS NULL AND r.papel = 'coordenador' AND r.curso = ANY(c.cursos)
UNION SELECT m.user_id FROM public.setor_membros m
WHERE r.signatario_user_id IS NULL AND r.papel = 'coordenador' AND m.setor_id IN ('coordenacao','comissao_tcc')
AND (m.curso_id IS NULL OR m.curso_id = r.curso)
) u WHERE u.uid IS NOT NULL;
UPDATE public.documentos SET ultimo_lembrete_em = now() WHERE id = r.id;
v_doc := v_doc + 1;
END LOOP;
v_ev := public._eventos_rotina();
RETURN jsonb_build_object('protocolos', v_prot, 'escalados', v_esc, 'assinaturas', v_doc, 'eventos', v_ev);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_aprovar_registro(p_prof_id uuid, p_pin text, p_registro_id uuid, p_acao text, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_cursos text[];
  v_reg RECORD;
  v_novo_status text;
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  IF p_acao NOT IN ('aprovar','rejeitar') THEN
    RAISE EXCEPTION 'ação inválida';
  END IF;
  IF p_acao = 'rejeitar' AND (p_motivo IS NULL OR length(trim(p_motivo)) < 3) THEN
    RAISE EXCEPTION 'motivo obrigatório para rejeição';
  END IF;

  SELECT r.*, t.curso_id INTO v_reg
  FROM public.registros_ponto r
  JOIN public.turmas t ON t.id = r.turma_id
  WHERE r.id = p_registro_id;

  IF v_reg.id IS NULL THEN
    RAISE EXCEPTION 'registro não encontrado';
  END IF;
  IF NOT (v_reg.curso_id = ANY(v_cursos)) THEN
    RAISE EXCEPTION 'sem permissão para este curso';
  END IF;

  v_novo_status := CASE p_acao WHEN 'aprovar' THEN 'aprovado' ELSE 'rejeitado' END;

  UPDATE public.registros_ponto SET
    status_aprovacao = v_novo_status,
    aprovado_em = now(),
    motivo_rejeicao = CASE WHEN p_acao = 'rejeitar' THEN p_motivo ELSE NULL END
  WHERE id = p_registro_id;

  RETURN jsonb_build_object('ok', true, 'status', v_novo_status);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_grade(p_prof_id uuid, p_pin text)
 RETURNS TABLE(id uuid, professor_id uuid, professor_nome text, materia_id uuid, materia_nome text, turma_id uuid, turma_nome text, curso_id text, dia_semana integer, horario_id integer)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_cursos text[];
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT h.id, h.professor_id, p.nome, h.materia_id, m.nome,
           h.turma_id, t.nome, t.curso_id, h.dia_semana, h.horario_id
    FROM public.horarios_aula h
    JOIN public.turmas t ON t.id = h.turma_id
    JOIN public.professores p ON p.id = h.professor_id
    LEFT JOIN public.materias m ON m.id = h.materia_id
    WHERE t.curso_id = ANY(v_cursos)
    ORDER BY t.nome, h.dia_semana, h.horario_id;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_horario_delete(p_prof_id uuid, p_pin text, p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_cursos text[];
  v_curso text;
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  SELECT t.curso_id INTO v_curso
  FROM public.horarios_aula h
  JOIN public.turmas t ON t.id = h.turma_id
  WHERE h.id = p_id;
  IF v_curso IS NULL OR NOT (v_curso = ANY(v_cursos)) THEN
    RAISE EXCEPTION 'sem permissão';
  END IF;
  DELETE FROM public.horarios_aula WHERE id = p_id;
  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_horario_upsert(p_prof_id uuid, p_pin text, p_id uuid, p_professor_id uuid, p_materia_id uuid, p_turma_id uuid, p_dia_semana integer, p_horario_id integer)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_cursos text[];
  v_curso text;
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  SELECT curso_id INTO v_curso FROM public.turmas WHERE id = p_turma_id;
  IF v_curso IS NULL OR NOT (v_curso = ANY(v_cursos)) THEN
    RAISE EXCEPTION 'turma fora dos cursos do coordenador';
  END IF;

  IF p_id IS NULL THEN
    INSERT INTO public.horarios_aula (professor_id, materia_id, turma_id, dia_semana, horario_id)
    VALUES (p_professor_id, p_materia_id, p_turma_id, p_dia_semana, p_horario_id);
  ELSE
    UPDATE public.horarios_aula SET
      professor_id = p_professor_id, materia_id = p_materia_id,
      turma_id = p_turma_id, dia_semana = p_dia_semana, horario_id = p_horario_id
    WHERE id = p_id;
  END IF;
  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_pendentes(p_prof_id uuid, p_pin text)
 RETURNS TABLE(id uuid, professor_id uuid, professor_nome text, materia_nome text, turma_nome text, curso_id text, data date, horarios integer[], carga_horaria integer, valor_total numeric, justificativa text, anexo_url text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_cursos text[];
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT r.id, r.professor_id, p.nome, m.nome, t.nome, t.curso_id,
           r.data, r.horarios, r.carga_horaria, r.valor_total,
           r.justificativa, r.anexo_url, r.created_at
    FROM public.registros_ponto r
    JOIN public.turmas t ON t.id = r.turma_id
    JOIN public.professores p ON p.id = r.professor_id
    LEFT JOIN public.materias m ON m.id = r.materia_id
    WHERE t.curso_id = ANY(v_cursos)
      AND r.status_aprovacao = 'pendente'
    ORDER BY r.created_at DESC;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_professor_update(p_prof_id uuid, p_pin text, p_target_id uuid, p_nome text, p_email text, p_telefone text, p_chave_pix text, p_valor_hora numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_cursos text[];
  v_ok boolean;
  v_old RECORD;
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  SELECT EXISTS (
    SELECT 1 FROM public.horarios_aula h
    JOIN public.turmas t ON t.id = h.turma_id
    WHERE h.professor_id = p_target_id AND t.curso_id = ANY(v_cursos)
  ) INTO v_ok;
  IF NOT v_ok THEN RAISE EXCEPTION 'professor fora dos cursos do coordenador'; END IF;

  SELECT nome, email, telefone, chave_pix, valor_hora_aula INTO v_old
  FROM public.professores WHERE id = p_target_id;

  UPDATE public.professores SET
    nome = COALESCE(p_nome, nome),
    email = p_email,
    telefone = p_telefone,
    chave_pix = p_chave_pix,
    valor_hora_aula = COALESCE(p_valor_hora, valor_hora_aula)
  WHERE id = p_target_id;

  IF p_valor_hora IS NOT NULL AND p_valor_hora IS DISTINCT FROM v_old.valor_hora_aula THEN
    INSERT INTO public.payroll_adjustment_audit_logs(
      user_id, action, entity_type, entity_id, description, old_data, new_data
    ) VALUES (
      p_prof_id, 'coord_altera_valor_hora', 'professor', p_target_id,
      'Coordenador alterou valor da hora-aula',
      jsonb_build_object('valor_hora_aula', v_old.valor_hora_aula),
      jsonb_build_object('valor_hora_aula', p_valor_hora)
    );
  END IF;

  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_professores(p_prof_id uuid, p_pin text)
 RETURNS TABLE(id uuid, nome text, email text, telefone text, cpf text, chave_pix text, valor_hora_aula numeric, status text, cursos text[])
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_cursos text[];
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT p.id, p.nome, p.email, p.telefone, p.cpf, p.chave_pix,
           p.valor_hora_aula, p.status,
           ARRAY(
             SELECT DISTINCT t.curso_id
             FROM public.horarios_aula h
             JOIN public.turmas t ON t.id = h.turma_id
             WHERE h.professor_id = p.id AND t.curso_id = ANY(v_cursos)
           ) AS cursos_atua
    FROM public.professores p
    WHERE EXISTS (
      SELECT 1 FROM public.horarios_aula h2
      JOIN public.turmas t2 ON t2.id = h2.turma_id
      WHERE h2.professor_id = p.id AND t2.curso_id = ANY(v_cursos)
    )
    ORDER BY p.nome;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coord_registros_periodo(p_prof_id uuid, p_pin text, p_start date, p_end date)
 RETURNS TABLE(id uuid, professor_id uuid, professor_nome text, materia_id uuid, materia_nome text, turma_id uuid, turma_nome text, curso_id text, data date, horarios integer[], quantidade_horarios integer, carga_horaria integer, valor_total numeric, valor_hora numeric, chave_pix text, cpf text, status_aprovacao text, retroativo boolean, observacao text, justificativa text, anexo_url text, motivo_rejeicao text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_cursos text[];
BEGIN
  v_cursos := public._coord_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT r.id, r.professor_id, p.nome, r.materia_id, m.nome,
           r.turma_id, t.nome, t.curso_id, r.data, r.horarios,
           r.quantidade_horarios, r.carga_horaria, r.valor_total,
           p.valor_hora_aula, p.chave_pix, p.cpf,
           r.status_aprovacao, r.retroativo,
           r.observacao, r.justificativa, r.anexo_url,
           r.motivo_rejeicao, r.created_at
    FROM public.registros_ponto r
    JOIN public.turmas t ON t.id = r.turma_id
    JOIN public.professores p ON p.id = r.professor_id
    LEFT JOIN public.materias m ON m.id = r.materia_id
    WHERE t.curso_id = ANY(v_cursos)
      AND r.data BETWEEN p_start AND p_end
    ORDER BY r.data DESC, p.nome;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.coordena_curso(_curso text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT public.has_role(auth.uid(), 'admin')
OR EXISTS (SELECT 1 FROM public.setor_membros
WHERE setor_id = 'coordenacao' AND user_id = auth.uid()
AND (curso_id IS NULL OR curso_id = _curso))
OR EXISTS (SELECT 1 FROM public.coordenadores c
JOIN public.professores p ON p.id = c.professor_id
WHERE p.user_id = auth.uid() AND _curso = ANY(c.cursos));
$function$
;

CREATE OR REPLACE FUNCTION public.coordenador_login(p_nome text, p_pin text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'extensions'
AS $function$
DECLARE
  v_prof RECORD;
  v_cursos text[];
BEGIN
  SELECT p.id, p.nome, p.pin, p.pin_tentativas, p.pin_bloqueado_ate
    INTO v_prof
  FROM public.professores p
  JOIN public.coordenadores c ON c.professor_id = p.id
  WHERE lower(trim(p.nome)) = lower(trim(p_nome))
    AND p.status = 'ativo'
  LIMIT 1;

  IF v_prof.id IS NULL THEN
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  IF v_prof.pin_bloqueado_ate IS NOT NULL AND v_prof.pin_bloqueado_ate > now() THEN
    RAISE EXCEPTION 'Muitas tentativas. Tente novamente em alguns minutos.' USING ERRCODE = '28000';
  END IF;

  IF v_prof.pin IS NULL OR v_prof.pin <> crypt(p_pin, v_prof.pin) THEN
    PERFORM public._registrar_falha_pin('professores', v_prof.id);
    RAISE EXCEPTION 'Credenciais inválidas' USING ERRCODE = '28000';
  END IF;

  UPDATE public.professores SET pin_tentativas = 0, pin_bloqueado_ate = NULL WHERE id = v_prof.id;

  SELECT cursos INTO v_cursos FROM public.coordenadores WHERE professor_id = v_prof.id;
  RETURN jsonb_build_object('id', v_prof.id, 'nome', v_prof.nome, 'cursos', v_cursos);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.current_aluno_id()
 RETURNS uuid
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT id FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
$function$
;

CREATE OR REPLACE FUNCTION public.dias_uteis_apos(d date, n integer)
 RETURNS date
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v date := d;
c int := 0;
BEGIN
WHILE c < n LOOP
v := v + 1;
IF public.is_dia_letivo(v) THEN c := c + 1; END IF;
END LOOP;
RETURN v;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_assinar(p_id uuid, p_user_agent text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_doc public.documentos;
v_a public.documento_assinaturas;
v_restantes int;
BEGIN
SELECT * INTO v_doc FROM public.documentos WHERE id = p_id FOR UPDATE;
IF v_doc.id IS NULL THEN
RAISE EXCEPTION 'Documento não encontrado' USING ERRCODE = '42501';
END IF;
SELECT * INTO v_a FROM public.documento_assinaturas
WHERE documento_id = p_id AND status = 'pendente' ORDER BY ordem LIMIT 1;
IF v_a.id IS NULL OR NOT public._pode_assinar(v_a, v_doc) THEN
RAISE EXCEPTION 'Não é a sua vez de assinar este documento' USING ERRCODE = '42501';
END IF;
UPDATE public.documento_assinaturas
SET status = 'assinado', signatario_user_id = auth.uid(), nome_signatario = public._nome_usuario(auth.uid()),
assinado_em = now(), user_agent = left(p_user_agent, 300),
ip_informado = split_part(coalesce(current_setting('request.headers', true)::json->>'x-forwarded-for', ''), ',', 1),
sha256_snapshot = encode(sha256(convert_to(v_doc.snapshot::text, 'UTF8')), 'hex')
WHERE id = v_a.id;
SELECT count(*) INTO v_restantes FROM public.documento_assinaturas WHERE documento_id = p_id AND status = 'pendente';
IF v_restantes = 0 THEN
UPDATE public.documentos SET status = 'assinado' WHERE id = p_id;
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'aluno', al.user_id, 'documento', 'Documento disponível', v_doc.titulo, '/central/documentos'
FROM public.alunos al WHERE al.id = v_doc.aluno_id AND al.user_id IS NOT NULL;
ELSE
PERFORM public._notificar_signatario(p_id);
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'assinar', 'documentos', p_id::text, jsonb_build_object('ordem', v_a.ordem, 'papel', v_a.papel));
RETURN jsonb_build_object('completo', v_restantes = 0);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_cancelar(p_id uuid, p_motivo text)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.is_secretaria() THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
IF coalesce(trim(p_motivo), '') = '' THEN
RAISE EXCEPTION 'Informe o motivo do cancelamento' USING ERRCODE = '22023';
END IF;
UPDATE public.documentos SET status = 'cancelado', cancelado_por = auth.uid(), cancelado_motivo = trim(p_motivo), cancelado_em = now()
WHERE id = p_id AND status <> 'cancelado';
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'cancelar', 'documentos', p_id::text, jsonb_build_object('motivo', trim(p_motivo)));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_criar(p_modelo text, p_protocolo uuid, p_dados jsonb)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_id uuid;
BEGIN
IF NOT public.is_secretaria() THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
IF p_modelo = 'declaracao' AND coalesce(trim(p_dados->>'texto'), '') = '' THEN
RAISE EXCEPTION 'Escreva o texto da declaração' USING ERRCODE = '22023';
END IF;
v_id := public._documento_criar(p_modelo, p_protocolo, p_dados);
IF v_id IS NULL THEN
RAISE EXCEPTION 'Modelo indisponível' USING ERRCODE = '22023';
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'emitir', 'documentos', v_id::text, jsonb_build_object('modelo', p_modelo));
RETURN v_id;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_modelo_salvar(p_id text, p_nome text, p_layout jsonb, p_signatarios jsonb, p_ativo boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
s jsonb;
v_ordens int[] := '{}';
BEGIN
IF NOT public.is_secretaria() THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
IF NOT EXISTS (SELECT 1 FROM public.documento_modelos WHERE id = p_id) THEN
RAISE EXCEPTION 'Modelo não encontrado' USING ERRCODE = '22023';
END IF;
IF coalesce(trim(p_nome), '') = '' THEN RAISE EXCEPTION 'Informe o nome do modelo' USING ERRCODE = '22023'; END IF;
IF jsonb_typeof(p_layout->'paragrafos') <> 'array' OR jsonb_array_length(p_layout->'paragrafos') = 0 THEN
RAISE EXCEPTION 'Escreva ao menos um parágrafo' USING ERRCODE = '22023';
END IF;
IF coalesce(p_layout->>'orientacao', 'retrato') NOT IN ('retrato','paisagem') THEN
RAISE EXCEPTION 'Orientação inválida' USING ERRCODE = '22023';
END IF;
IF jsonb_typeof(p_signatarios) <> 'array' OR jsonb_array_length(p_signatarios) = 0 THEN
RAISE EXCEPTION 'O documento precisa de ao menos um signatário' USING ERRCODE = '22023';
END IF;
FOR s IN SELECT * FROM jsonb_array_elements(p_signatarios) LOOP
IF coalesce(s->>'papel', '') NOT IN ('aluno','decisor','coordenador','secretaria','diretor','institucional','usuario') THEN
RAISE EXCEPTION 'Papel de signatário inválido: %', s->>'papel' USING ERRCODE = '22023';
END IF;
IF (s->>'ordem') IS NULL OR (s->>'ordem')::int = ANY(v_ordens) THEN
RAISE EXCEPTION 'Cada signatário precisa de uma ordem única' USING ERRCODE = '22023';
END IF;
v_ordens := v_ordens || (s->>'ordem')::int;
IF s->>'papel' = 'institucional' AND coalesce(trim(s->>'nome'), '') = '' THEN
RAISE EXCEPTION 'Informe o nome que aparece na assinatura institucional' USING ERRCODE = '22023';
END IF;
IF s->>'papel' = 'usuario' AND NOT EXISTS (SELECT 1 FROM auth.users WHERE id::text = s->>'user_id') THEN
RAISE EXCEPTION 'Escolha a pessoa que assina' USING ERRCODE = '22023';
END IF;
END LOOP;
UPDATE public.documento_modelos SET nome = trim(p_nome), layout = p_layout, signatarios = p_signatarios,
ativo = coalesce(p_ativo, ativo), atualizado_em = now(), atualizado_por = auth.uid()
WHERE id = p_id;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'editar_modelo', 'documento_modelos', p_id, jsonb_build_object('layout', p_layout, 'signatarios', p_signatarios));
RETURN (SELECT to_jsonb(m) FROM public.documento_modelos m WHERE id = p_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_obter(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_doc public.documentos;
BEGIN
SELECT * INTO v_doc FROM public.documentos WHERE id = p_id;
IF v_doc.id IS NULL OR NOT (public._documento_pode_ver(v_doc)
OR EXISTS (SELECT 1 FROM public.documento_assinaturas a WHERE a.documento_id = p_id AND public._pode_assinar(a, v_doc))) THEN
RAISE EXCEPTION 'Documento não encontrado' USING ERRCODE = '42501';
END IF;
RETURN to_jsonb(v_doc) || jsonb_build_object(
'pode_assinar', EXISTS (SELECT 1 FROM public.documento_assinaturas a WHERE a.documento_id = p_id AND public._pode_assinar(a, v_doc)),
'assinaturas', coalesce((SELECT jsonb_agg(jsonb_build_object(
'id', a.id, 'ordem', a.ordem, 'papel', a.papel, 'cargo', a.cargo, 'nome_signatario', a.nome_signatario,
'status', a.status, 'assinado_em', a.assinado_em, 'sha256_snapshot', a.sha256_snapshot) ORDER BY a.ordem)
FROM public.documento_assinaturas a WHERE a.documento_id = p_id), '[]'::jsonb));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_registrar_arquivo(p_id uuid, p_sha256 text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_doc public.documentos;
BEGIN
SELECT * INTO v_doc FROM public.documentos WHERE id = p_id FOR UPDATE;
IF v_doc.id IS NULL OR NOT public._documento_pode_ver(v_doc) OR NOT public.is_equipe() THEN
RAISE EXCEPTION 'Documento não encontrado' USING ERRCODE = '42501';
END IF;
IF v_doc.storage_path IS NOT NULL THEN
RETURN jsonb_build_object('storage_path', v_doc.storage_path, 'sha256', v_doc.sha256, 'ja_registrado', true);
END IF;
IF v_doc.status <> 'assinado' THEN
RAISE EXCEPTION 'Documento ainda não foi assinado por todos' USING ERRCODE = '22023';
END IF;
IF p_sha256 !~ '^[0-9a-f]{64}$' THEN
RAISE EXCEPTION 'Hash inválido' USING ERRCODE = '22023';
END IF;
IF NOT EXISTS (SELECT 1 FROM storage.objects WHERE bucket_id = 'documentos' AND name = p_id::text || '.pdf') THEN
RAISE EXCEPTION 'Arquivo não enviado' USING ERRCODE = '22023';
END IF;
UPDATE public.documentos SET storage_path = p_id::text || '.pdf', sha256 = p_sha256 WHERE id = p_id;
RETURN jsonb_build_object('storage_path', p_id::text || '.pdf', 'sha256', p_sha256, 'ja_registrado', false);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documento_validar(p_codigo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_cod text := upper(regexp_replace(coalesce(p_codigo, ''), '\s', '', 'g'));
v_doc public.documentos;
v_mat text;
BEGIN
IF v_cod !~ '^IPD-[A-Z2-9]{4}-[A-Z2-9]{4}$' THEN
RETURN jsonb_build_object('encontrado', false);
END IF;
IF (SELECT count(*) FROM public.documento_consultas WHERE codigo = v_cod AND created_at > now() - interval '10 minutes') >= 30 THEN
RETURN jsonb_build_object('encontrado', false, 'erro', 'Muitas consultas para este código. Tente novamente em alguns minutos.');
END IF;
INSERT INTO public.documento_consultas (codigo) VALUES (v_cod);
SELECT * INTO v_doc FROM public.documentos WHERE codigo = v_cod;
IF v_doc.id IS NULL THEN
RETURN jsonb_build_object('encontrado', false);
END IF;
v_mat := v_doc.snapshot#>>'{aluno,matricula}';
RETURN jsonb_build_object(
'encontrado', true,
'codigo', v_doc.codigo,
'tipo', (SELECT nome FROM public.documento_modelos WHERE id = v_doc.modelo_id),
'titulo', v_doc.titulo,
'status', v_doc.status,
'titular', public._mascarar_nome(v_doc.snapshot#>>'{aluno,nome}'),
'matricula', CASE WHEN v_mat IS NULL THEN NULL ELSE repeat('*', greatest(length(v_mat) - 3, 1)) || right(v_mat, 3) END,
'emitido_em', v_doc.emitido_em,
'cancelado_em', v_doc.cancelado_em,
'sha256', v_doc.sha256,
'signatarios', coalesce((SELECT jsonb_agg(jsonb_build_object(
'nome', CASE WHEN a.papel = 'aluno' THEN public._mascarar_nome(a.nome_signatario) ELSE a.nome_signatario END,
'cargo', a.cargo, 'status', a.status, 'assinado_em', a.assinado_em) ORDER BY a.ordem)
FROM public.documento_assinaturas a WHERE a.documento_id = v_doc.id), '[]'::jsonb));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.documentos_para_assinar()
 RETURNS TABLE(id uuid, codigo text, titulo text, modelo_id text, emitido_em timestamp with time zone, aluno_nome text, papel text, cargo text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT d.id, d.codigo, d.titulo, d.modelo_id, d.emitido_em, d.snapshot#>>'{aluno,nome}', a.papel, a.cargo
FROM public.documentos d
JOIN public.documento_assinaturas a ON a.documento_id = d.id
WHERE public._pode_assinar(a, d)
ORDER BY d.emitido_em;
$function$
;

CREATE OR REPLACE FUNCTION public.documentos_pendentes_protocolo(p_protocolo uuid)
 RETURNS TABLE(id uuid, codigo text, titulo text, papel text, cargo text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT d.id, d.codigo, d.titulo, a.papel, a.cargo
FROM public.documentos d JOIN public.documento_assinaturas a ON a.documento_id = d.id
WHERE d.protocolo_id = p_protocolo AND public._pode_assinar(a, d)
ORDER BY d.emitido_em;
$function$
;

CREATE OR REPLACE FUNCTION public.email_config_salvar(p jsonb, p_api_key text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_id uuid;
BEGIN
IF NOT public.has_role(auth.uid(), 'admin') THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
IF coalesce(p->>'remetente_email', 'x@x.x') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
RAISE EXCEPTION 'E-mail do remetente inválido' USING ERRCODE = '22023';
END IF;
UPDATE public.email_config SET
ativo = coalesce((p->>'ativo')::boolean, ativo),
remetente_email = coalesce(nullif(trim(p->>'remetente_email'), ''), remetente_email),
remetente_nome = coalesce(nullif(trim(p->>'remetente_nome'), ''), remetente_nome),
responder_para = CASE WHEN p ? 'responder_para' THEN nullif(trim(p->>'responder_para'), '') ELSE responder_para END,
app_url = coalesce(nullif(rtrim(trim(p->>'app_url'), '/'), ''), app_url),
avisar_professores = coalesce((p->>'avisar_professores')::boolean, avisar_professores),
envios_por_minuto = coalesce((p->>'envios_por_minuto')::int, envios_por_minuto),
updated_at = now(), updated_by = auth.uid()
WHERE id = 1;
IF coalesce(trim(p_api_key), '') <> '' THEN
IF trim(p_api_key) !~ '^re_[A-Za-z0-9_]{10,}$' THEN
RAISE EXCEPTION 'A chave do Resend começa com "re_". Confira e cole novamente.' USING ERRCODE = '22023';
END IF;
SELECT id INTO v_id FROM vault.secrets WHERE name = 'conecta_resend_api_key';
IF v_id IS NULL THEN
PERFORM vault.create_secret(trim(p_api_key), 'conecta_resend_api_key', 'Chave do Resend usada pelo SIGEP Conecta');
ELSE
PERFORM vault.update_secret(v_id, trim(p_api_key));
END IF;
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'configurar_email', 'email_config', '1', p - 'api_key');
RETURN public.email_config_status();
END;
$function$
;

CREATE OR REPLACE FUNCTION public.email_config_status()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.has_role(auth.uid(), 'admin') THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
RETURN (SELECT to_jsonb(c) - 'updated_by' FROM public.email_config c WHERE id = 1)
|| jsonb_build_object(
'tem_chave', public._email_chave() IS NOT NULL,
'contagem', (SELECT coalesce(jsonb_object_agg(status, n), '{}') FROM
(SELECT status, count(*) n FROM public.email_fila WHERE created_at > now() - interval '7 days' GROUP BY status) x),
'recentes', coalesce((SELECT jsonb_agg(jsonb_build_object('id', id, 'para', para, 'assunto', assunto, 'status', status,
'erro', erro, 'tentativas', tentativas, 'created_at', created_at, 'enviado_em', enviado_em) ORDER BY created_at DESC)
FROM (SELECT * FROM public.email_fila ORDER BY created_at DESC LIMIT 30) f), '[]'::jsonb));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.email_processar_fila()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_cfg public.email_config;
v_chave text;
r record;
v_resp record;
v_req bigint;
v_enviados int := 0;
v_conferidos int := 0;
BEGIN
FOR r IN SELECT * FROM public.email_fila WHERE status = 'enviando' AND request_id IS NOT NULL FOR UPDATE SKIP LOCKED LOOP
SELECT status_code, error_msg, left(content::text, 300) AS conteudo, timed_out INTO v_resp
FROM net._http_response WHERE id = r.request_id;
IF FOUND THEN
v_conferidos := v_conferidos + 1;
IF v_resp.status_code BETWEEN 200 AND 299 THEN
UPDATE public.email_fila SET status = 'enviado', enviado_em = now(), erro = NULL WHERE id = r.id;
ELSE
UPDATE public.email_fila
SET status = CASE WHEN r.tentativas >= 4 OR v_resp.status_code IN (401, 403, 422) THEN 'erro' ELSE 'pendente' END,
erro = coalesce(v_resp.status_code::text, 'sem resposta') || ': ' || coalesce(v_resp.error_msg, v_resp.conteudo, ''),
proxima_tentativa_em = now() + make_interval(mins => 2 * r.tentativas), request_id = NULL
WHERE id = r.id;
END IF;
ELSIF r.proxima_tentativa_em < now() - interval '15 minutes' THEN
UPDATE public.email_fila SET status = 'pendente', request_id = NULL, erro = 'sem resposta do provedor' WHERE id = r.id;
END IF;
END LOOP;
SELECT * INTO v_cfg FROM public.email_config WHERE id = 1;
v_chave := public._email_chave();
IF NOT v_cfg.ativo OR v_chave IS NULL THEN
RETURN jsonb_build_object('enviados', 0, 'conferidos', v_conferidos, 'motivo', 'envio desativado ou sem chave');
END IF;
FOR r IN SELECT * FROM public.email_fila WHERE status = 'pendente' AND proxima_tentativa_em <= now()
ORDER BY created_at LIMIT v_cfg.envios_por_minuto FOR UPDATE SKIP LOCKED LOOP
v_req := net.http_post(
url := 'https://api.resend.com/emails',
body := jsonb_strip_nulls(jsonb_build_object(
'from', v_cfg.remetente_nome || ' <' || v_cfg.remetente_email || '>',
'to', jsonb_build_array(r.para),
'subject', r.assunto,
'html', r.html,
'text', r.texto,
'reply_to', nullif(v_cfg.responder_para, ''))),
headers := jsonb_build_object('Authorization', 'Bearer ' || v_chave, 'Content-Type', 'application/json'),
timeout_milliseconds := 10000);
UPDATE public.email_fila SET status = 'enviando', request_id = v_req, tentativas = tentativas + 1,
proxima_tentativa_em = now() WHERE id = r.id;
v_enviados := v_enviados + 1;
END LOOP;
RETURN jsonb_build_object('enviados', v_enviados, 'conferidos', v_conferidos);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.email_reenviar(p_id uuid)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.has_role(auth.uid(), 'admin') THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
UPDATE public.email_fila SET status = 'pendente', tentativas = 0, erro = NULL, request_id = NULL, proxima_tentativa_em = now()
WHERE id = p_id AND status = 'erro';
END;
$function$
;

CREATE OR REPLACE FUNCTION public.email_testar(p_para text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.has_role(auth.uid(), 'admin') THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
IF coalesce(trim(p_para), '') !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
RAISE EXCEPTION 'Informe um e-mail válido' USING ERRCODE = '22023';
END IF;
PERFORM public._email_enfileirar(p_para, 'Teste de envio — SIGEP Conecta', 'Teste de envio',
'Se você recebeu esta mensagem, o envio de e-mails do SIGEP Conecta está funcionando.',
(SELECT app_url FROM public.email_config WHERE id = 1) || '/conecta', 'teste', NULL);
RETURN public.email_processar_fila();
END;
$function$
;

CREATE OR REPLACE FUNCTION public.equipe_signatarios()
 RETURNS TABLE(user_id uuid, nome text, email text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT u.id, coalesce(public._nome_usuario(u.id), u.email::text), u.email::text
FROM auth.users u
WHERE public.is_secretaria()
AND (EXISTS (SELECT 1 FROM public.user_roles r WHERE r.user_id = u.id AND r.role <> 'aluno')
OR EXISTS (SELECT 1 FROM public.setor_membros m WHERE m.user_id = u.id))
ORDER BY 2;
$function$
;

CREATE OR REPLACE FUNCTION public.equipe_usuarios()
 RETURNS TABLE(user_id uuid, email text, nome text, created_at timestamp with time zone, roles text[], setores jsonb, professor_id uuid)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.has_role(auth.uid(), 'admin') THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
RETURN QUERY
SELECT u.id, u.email::text, coalesce(u.raw_user_meta_data->>'nome', '')::text, u.created_at,
coalesce((SELECT array_agg(r.role::text ORDER BY r.role::text) FROM public.user_roles r WHERE r.user_id = u.id), '{}'),
coalesce((SELECT jsonb_agg(jsonb_build_object('id', m.id, 'setor_id', m.setor_id, 'curso_id', m.curso_id))
FROM public.setor_membros m WHERE m.user_id = u.id), '[]'::jsonb),
(SELECT p.id FROM public.professores p WHERE p.user_id = u.id LIMIT 1)
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM public.alunos a WHERE a.user_id = u.id)
AND coalesce(u.raw_user_meta_data->>'tipo', '') <> 'aluno'
ORDER BY u.created_at DESC;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.escala_admin_detalhe(p_escala_id uuid)
 RETURNS TABLE(id uuid, nome text, dias_semana integer[], entrada_prevista time without time zone, saida_intervalo_prevista time without time zone, retorno_intervalo_previsto time without time zone, saida_prevista time without time zone, intervalo_minutos integer)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT id, nome, dias_semana, entrada_prevista, saida_intervalo_prevista,
         retorno_intervalo_previsto, saida_prevista, intervalo_minutos
  FROM public.escalas_administrativas WHERE id = p_escala_id AND ativo = true;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_analisar_pagamento(p_id uuid, p_aluno uuid, p_aprovar boolean, p_obs text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
v_i public.evento_inscricoes;
v_al public.alunos;
BEGIN
IF NOT public.pode_gerir_eventos() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
SELECT * INTO v_al FROM public.alunos WHERE id = p_aluno;
IF v_e.id IS NULL OR v_al.id IS NULL THEN RAISE EXCEPTION 'Evento ou aluno não encontrado' USING ERRCODE = '42501'; END IF;
IF v_e.valor <= 0 THEN RAISE EXCEPTION 'Este evento é gratuito' USING ERRCODE = '22023'; END IF;
IF NOT coalesce(p_aprovar, false) AND coalesce(btrim(p_obs), '') = '' THEN
RAISE EXCEPTION 'Diga ao aluno o motivo da recusa' USING ERRCODE = '22023';
END IF;
SELECT * INTO v_i FROM public.evento_inscricoes WHERE evento_id = p_id AND aluno_id = p_aluno FOR UPDATE;
IF v_i.id IS NULL THEN
IF NOT p_aprovar THEN RAISE EXCEPTION 'Aluno sem inscrição neste evento' USING ERRCODE = '22023'; END IF;
INSERT INTO public.evento_inscricoes (evento_id, aluno_id, pagamento_status, pagamento_valor)
VALUES (p_id, p_aluno, 'aguardando', v_e.valor) RETURNING * INTO v_i;
END IF;
UPDATE public.evento_inscricoes
SET status = CASE WHEN p_aprovar THEN 'inscrito' ELSE status END,
pagamento_status = CASE WHEN p_aprovar THEN 'aprovado' ELSE 'recusado' END,
pagamento_valor = coalesce(pagamento_valor, v_e.valor),
pagamento_obs = nullif(btrim(coalesce(p_obs, '')), ''),
pagamento_analisado_em = now(), pagamento_analisado_por = auth.uid()
WHERE id = v_i.id;
IF v_al.user_id IS NOT NULL THEN
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
VALUES ('aluno', v_al.user_id, 'evento',
CASE WHEN p_aprovar THEN 'Ingresso confirmado: ' ELSE 'Pagamento não confirmado: ' END || v_e.titulo,
CASE WHEN p_aprovar THEN 'Seu pagamento foi confirmado. No dia, mostre seu QR do SIGEP Conecta na entrada.'
ELSE 'Motivo: ' || btrim(p_obs) || E'\nEnvie um novo comprovante pelo app.' END,
'/conecta/eventos/' || v_e.id);
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), CASE WHEN p_aprovar THEN 'pagamento_aprovado' ELSE 'pagamento_recusado' END, 'evento_inscricoes', v_i.id::text,
jsonb_build_object('evento_id', p_id, 'aluno_id', p_aluno, 'obs', p_obs));
RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_buscar_aluno(p_termo text)
 RETURNS TABLE(id uuid, nome text, matricula text, curso text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT a.id, a.nome, a.matricula, public._curso_nome(a.curso_id)
FROM public.alunos a
WHERE public.pode_gerir_eventos() AND length(trim(coalesce(p_termo, ''))) >= 2 AND a.situacao = 'ativo'
AND (a.nome ILIKE '%' || trim(p_termo) || '%' OR a.matricula ILIKE trim(p_termo) || '%')
ORDER BY a.nome LIMIT 15;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_cancelar_inscricao(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF EXISTS (SELECT 1 FROM public.evento_inscricoes WHERE evento_id = p_id AND aluno_id = public.current_aluno_id()
AND pagamento_status IN ('aprovado','em_analise')) THEN
RAISE EXCEPTION 'Seu pagamento já foi enviado. Para cancelar, fale com a organização do evento.' USING ERRCODE = '22023';
END IF;
UPDATE public.evento_inscricoes SET status = 'cancelado'
WHERE evento_id = p_id AND aluno_id = public.current_aluno_id() AND NOT presente;
RETURN public.evento_detalhe(p_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_certificado(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
v_e public.eventos;
v_i public.evento_inscricoes;
v_doc uuid;
v_cat public.ac_categorias;
v_usado numeric;
v_horas numeric;
BEGIN
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
SELECT * INTO v_i FROM public.evento_inscricoes WHERE evento_id = p_id AND aluno_id = v_aluno.id FOR UPDATE;
IF v_aluno.id IS NULL OR v_e.id IS NULL OR v_i.id IS NULL OR NOT v_i.presente THEN
RAISE EXCEPTION 'Certificado disponível apenas para quem teve presença registrada' USING ERRCODE = '42501';
END IF;
IF v_e.certificados_liberados_em IS NULL THEN
RAISE EXCEPTION 'Os certificados deste evento ainda não foram liberados' USING ERRCODE = '22023';
END IF;
IF v_i.documento_id IS NOT NULL THEN
RETURN jsonb_build_object('documento_id', v_i.documento_id, 'novo', false);
END IF;
v_doc := public._documento_criar(v_e.certificado_modelo, NULL, jsonb_build_object('aluno_id', v_aluno.id, 'evento_id', v_e.id));
IF v_doc IS NULL THEN
RAISE EXCEPTION 'O modelo de certificado está desativado. Procure a secretaria.' USING ERRCODE = '22023';
END IF;
IF v_e.ac_categoria_id IS NOT NULL AND v_e.carga_horaria > 0 THEN
SELECT * INTO v_cat FROM public.ac_categorias WHERE id = v_e.ac_categoria_id AND ativo;
IF v_cat.id IS NOT NULL THEN
SELECT coalesce(sum(horas_deferidas), 0) INTO v_usado FROM public.aluno_horas_complementares
WHERE aluno_id = v_aluno.id AND categoria_id = v_cat.id;
v_horas := least(v_e.carga_horaria, greatest(v_cat.limite_horas - v_usado, 0));
IF v_horas > 0 THEN
INSERT INTO public.aluno_horas_complementares (aluno_id, categoria_id, descricao, emissor, data_atividade, horas_declaradas, horas_deferidas)
VALUES (v_aluno.id, v_cat.id, 'Evento: ' || v_e.titulo, 'SIGEP', (v_e.inicio AT TIME ZONE 'America/Fortaleza')::date, v_e.carga_horaria, v_horas);
END IF;
END IF;
END IF;
UPDATE public.evento_inscricoes SET documento_id = v_doc, horas_lancadas = v_horas WHERE id = v_i.id;
RETURN jsonb_build_object('documento_id', v_doc, 'novo', true, 'horas_lancadas', v_horas);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_chamada(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.pode_gerir_eventos() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
RETURN coalesce((
SELECT jsonb_agg(jsonb_build_object('inscricao_id', i.id, 'aluno_id', a.id, 'nome', a.nome, 'matricula', a.matricula,
'curso', public._curso_nome(a.curso_id), 'turma', (SELECT nome FROM public.turmas WHERE id = a.turma_id),
'status', i.status, 'presente', i.presente, 'checkin_em', i.checkin_em, 'checkin_modo', i.checkin_modo,
'inscrito_em', i.inscrito_em, 'certificado', i.documento_id IS NOT NULL,
'pagamento_status', i.pagamento_status, 'pagamento_valor', i.pagamento_valor, 'comprovante_path', i.comprovante_path,
'comprovante_enviado_em', i.comprovante_enviado_em, 'pagamento_obs', i.pagamento_obs,
'pagamento_analisado_em', i.pagamento_analisado_em) ORDER BY a.nome)
FROM public.evento_inscricoes i JOIN public.alunos a ON a.id = i.aluno_id
WHERE i.evento_id = p_id AND (i.status = 'inscrito' OR i.presente)), '[]'::jsonb);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_checkin_equipe(p_id uuid, p_codigo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
v_partes text[];
v_al public.alunos;
v_j bigint;
BEGIN
IF NOT public.pode_gerir_eventos() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
IF v_e.id IS NULL THEN RAISE EXCEPTION 'Evento não encontrado' USING ERRCODE = '42501'; END IF;
IF NOT v_e.checkin_equipe THEN RETURN jsonb_build_object('ok', false, 'motivo', 'modo', 'mensagem', 'Este evento usa só o QR do telão.'); END IF;
IF NOT public._evento_checkin_aberto(v_e) THEN RETURN jsonb_build_object('ok', false, 'motivo', 'fechado', 'mensagem', 'A lista de presença não está aberta agora.'); END IF;
v_partes := string_to_array(trim(coalesce(p_codigo, '')), '.');
IF array_length(v_partes, 1) <> 4 OR v_partes[1] <> 'IPDC1' OR v_partes[3] !~ '^\d+$' THEN
RETURN jsonb_build_object('ok', false, 'motivo', 'invalido', 'mensagem', 'QR não reconhecido. Peça ao aluno para abrir o QR no SIGEP Conecta.');
END IF;
SELECT * INTO v_al FROM public.alunos WHERE id::text = v_partes[2];
v_j := v_partes[3]::bigint;
IF v_al.id IS NULL OR abs(v_j - public._janela_qr()) > 2
OR public._hmac_curto(v_al.id || '.' || v_j, public._aluno_qr_segredo(v_al.id), 12) <> lower(v_partes[4]) THEN
RETURN jsonb_build_object('ok', false, 'motivo', 'expirado', 'mensagem', 'QR expirado ou inválido. O QR do aluno muda a cada 30 s: peça para reabrir.');
END IF;
IF v_al.situacao <> 'ativo' THEN
RETURN jsonb_build_object('ok', false, 'motivo', 'situacao', 'mensagem', v_al.nome || ': matrícula não está ativa.');
END IF;
RETURN public._evento_registrar_presenca(v_e, v_al.id, 'equipe');
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_checkin_qr(p_id uuid, p_codigo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
v_e public.eventos;
v_j bigint := public._janela_qr();
BEGIN
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
IF v_aluno.id IS NULL OR v_e.id IS NULL OR NOT public._evento_visivel_aluno(v_e, v_aluno.curso_id) THEN
RAISE EXCEPTION 'Evento não encontrado' USING ERRCODE = '42501';
END IF;
IF NOT v_e.checkin_qr_evento THEN
RAISE EXCEPTION 'A presença deste evento é registrada pela equipe na entrada' USING ERRCODE = '22023';
END IF;
IF NOT public._evento_checkin_aberto(v_e) THEN
RAISE EXCEPTION 'A lista de presença não está aberta agora' USING ERRCODE = '22023';
END IF;
IF lower(coalesce(p_codigo, '')) NOT IN (public._hmac_curto(v_e.id || '.' || v_j, v_e.segredo, 10),
public._hmac_curto(v_e.id || '.' || (v_j - 1), v_e.segredo, 10),
public._hmac_curto(v_e.id || '.' || (v_j - 2), v_e.segredo, 10)) THEN
RAISE EXCEPTION 'Este QR expirou. Leia novamente o código exibido no telão.' USING ERRCODE = '22023';
END IF;
RETURN public._evento_registrar_presenca(v_e, v_aluno.id, 'qr_evento');
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_detalhe(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
v_e public.eventos;
BEGIN
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
IF v_e.id IS NULL
OR NOT (public.is_equipe() OR (v_aluno.id IS NOT NULL AND public._evento_visivel_aluno(v_e, v_aluno.curso_id))) THEN
RAISE EXCEPTION 'Evento não encontrado' USING ERRCODE = '42501';
END IF;
RETURN public._evento_json(v_e, v_aluno.id) || jsonb_build_object(
'pode_editar', public._evento_pode_editar(v_e),
'eh_equipe', public.is_equipe(),
'certificado_disponivel', v_e.certificados_liberados_em IS NOT NULL);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_enviar_comprovante(p_id uuid, p_path text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
v_e public.eventos;
v_i public.evento_inscricoes;
BEGIN
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
SELECT * INTO v_i FROM public.evento_inscricoes WHERE evento_id = p_id AND aluno_id = v_aluno.id FOR UPDATE;
IF v_aluno.id IS NULL OR v_e.id IS NULL OR v_i.id IS NULL OR v_i.status <> 'inscrito' THEN
RAISE EXCEPTION 'Faça a inscrição antes de enviar o comprovante' USING ERRCODE = '42501';
END IF;
IF v_e.valor <= 0 OR v_i.pagamento_status IN ('nao_requer','aprovado') THEN
RAISE EXCEPTION 'Não há pagamento pendente nesta inscrição' USING ERRCODE = '22023';
END IF;
IF p_path IS NULL OR p_path NOT LIKE v_aluno.id || '/' || p_id || '/%' THEN
RAISE EXCEPTION 'Arquivo de comprovante inválido' USING ERRCODE = '22023';
END IF;
UPDATE public.evento_inscricoes SET comprovante_path = p_path, comprovante_enviado_em = now(), pagamento_status = 'em_analise',
pagamento_obs = NULL, pagamento_analisado_em = NULL, pagamento_analisado_por = NULL
WHERE id = v_i.id;
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'equipe', u, 'evento', 'Comprovante para conferir: ' || v_e.titulo,
v_aluno.nome || ' (' || v_aluno.matricula || ') enviou o comprovante de pagamento.', '/conecta/equipe/eventos/' || v_e.id
FROM (SELECT v_e.criado_por AS u) x WHERE u IS NOT NULL;
RETURN public.evento_detalhe(p_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_inscrever(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
v_e public.eventos;
v_pago boolean;
BEGIN
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id FOR UPDATE;
IF v_aluno.id IS NULL OR v_e.id IS NULL OR NOT public._evento_visivel_aluno(v_e, v_aluno.curso_id) THEN
RAISE EXCEPTION 'Evento não encontrado' USING ERRCODE = '42501';
END IF;
IF v_e.status <> 'publicado' OR NOT v_e.inscricao_aberta OR now() > v_e.fim THEN
RAISE EXCEPTION 'As inscrições deste evento estão encerradas' USING ERRCODE = '22023';
END IF;
IF v_e.vagas IS NOT NULL AND (SELECT count(*) FROM public.evento_inscricoes WHERE evento_id = p_id AND status = 'inscrito'
AND pagamento_status <> 'recusado' AND aluno_id <> v_aluno.id) >= v_e.vagas THEN
RAISE EXCEPTION 'As vagas deste evento esgotaram' USING ERRCODE = '22023';
END IF;
v_pago := v_e.valor > 0;
INSERT INTO public.evento_inscricoes (evento_id, aluno_id, pagamento_status, pagamento_valor)
VALUES (p_id, v_aluno.id, CASE WHEN v_pago THEN 'aguardando' ELSE 'nao_requer' END, CASE WHEN v_pago THEN v_e.valor END)
ON CONFLICT (evento_id, aluno_id) DO UPDATE SET status = 'inscrito', inscrito_em = now(),
pagamento_status = CASE WHEN evento_inscricoes.pagamento_status IN ('aprovado','em_analise') THEN evento_inscricoes.pagamento_status
WHEN v_pago THEN 'aguardando' ELSE 'nao_requer' END,
pagamento_valor = coalesce(evento_inscricoes.pagamento_valor, CASE WHEN v_pago THEN v_e.valor END);
RETURN public.evento_detalhe(p_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_liberar_certificados(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
BEGIN
SELECT * INTO v_e FROM public.eventos WHERE id = p_id FOR UPDATE;
IF v_e.id IS NULL OR NOT public._evento_pode_editar(v_e) THEN RAISE EXCEPTION 'Sem permissão' USING ERRCODE = '42501'; END IF;
IF now() < v_e.inicio THEN RAISE EXCEPTION 'O evento ainda não aconteceu' USING ERRCODE = '22023'; END IF;
IF v_e.certificados_liberados_em IS NULL THEN
UPDATE public.eventos SET certificados_liberados_em = now(), certificados_liberados_por = auth.uid(),
status = CASE WHEN status = 'publicado' AND now() > fim THEN 'encerrado' ELSE status END, updated_at = now()
WHERE id = p_id;
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'aluno', a.user_id, 'evento', 'Certificado disponível: ' || v_e.titulo,
'Seu certificado de participação já pode ser baixado no SIGEP Conecta.', '/conecta/eventos/' || v_e.id
FROM public.evento_inscricoes i JOIN public.alunos a ON a.id = i.aluno_id
WHERE i.evento_id = p_id AND i.presente AND a.user_id IS NOT NULL;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id)
VALUES (auth.uid(), 'liberar_certificados', 'eventos', p_id::text);
END IF;
RETURN public.evento_detalhe(p_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_marcar_presenca(p_id uuid, p_aluno uuid, p_presente boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
BEGIN
IF NOT public.pode_gerir_eventos() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
IF v_e.id IS NULL THEN RAISE EXCEPTION 'Evento não encontrado' USING ERRCODE = '42501'; END IF;
IF p_presente THEN
RETURN public._evento_registrar_presenca(v_e, p_aluno, 'manual');
END IF;
UPDATE public.evento_inscricoes SET presente = false, checkin_em = NULL, checkin_por = NULL, checkin_modo = NULL
WHERE evento_id = p_id AND aluno_id = p_aluno AND documento_id IS NULL;
IF NOT FOUND THEN
RETURN jsonb_build_object('ok', false, 'mensagem', 'Não é possível desmarcar: o certificado já foi emitido.');
END IF;
RETURN jsonb_build_object('ok', true, 'mensagem', 'Presença removida.');
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_qr_atual(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
v_j bigint := public._janela_qr();
BEGIN
IF NOT public.pode_gerir_eventos() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
SELECT * INTO v_e FROM public.eventos WHERE id = p_id;
IF v_e.id IS NULL THEN RAISE EXCEPTION 'Evento não encontrado' USING ERRCODE = '42501'; END IF;
RETURN jsonb_build_object('codigo', public._hmac_curto(v_e.id || '.' || v_j, v_e.segredo, 10),
'expira_em_s', 30 - (floor(extract(epoch FROM now()))::bigint % 30),
'checkin_aberto', public._evento_checkin_aberto(v_e), 'titulo', v_e.titulo,
'presentes', (SELECT count(*) FROM public.evento_inscricoes WHERE evento_id = p_id AND presente));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_salvar(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
v_id uuid := nullif(p->>'id', '')::uuid;
v_valor numeric := round(coalesce(nullif(p->>'valor', '')::numeric, 0), 2);
BEGIN
IF NOT public.pode_gerir_eventos() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
IF coalesce(trim(p->>'titulo'), '') = '' THEN RAISE EXCEPTION 'Informe o título do evento' USING ERRCODE = '22023'; END IF;
IF (p->>'inicio') IS NULL OR (p->>'fim') IS NULL OR (p->>'fim')::timestamptz <= (p->>'inicio')::timestamptz THEN
RAISE EXCEPTION 'Confira data e horário: o término precisa ser depois do início' USING ERRCODE = '22023';
END IF;
IF v_valor < 0 THEN RAISE EXCEPTION 'Valor inválido' USING ERRCODE = '22023'; END IF;
IF v_id IS NOT NULL THEN
SELECT * INTO v_e FROM public.eventos WHERE id = v_id FOR UPDATE;
IF v_e.id IS NULL OR NOT public._evento_pode_editar(v_e) THEN RAISE EXCEPTION 'Sem permissão para editar este evento' USING ERRCODE = '42501'; END IF;
IF v_e.valor <> v_valor AND EXISTS (SELECT 1 FROM public.evento_inscricoes WHERE evento_id = v_id AND pagamento_status IN ('em_analise','aprovado')) THEN
RAISE EXCEPTION 'Já há pagamentos enviados: o valor do evento não pode mais mudar' USING ERRCODE = '22023';
END IF;
END IF;
INSERT INTO public.eventos AS e (id, titulo, resumo, descricao, local, inicio, fim, carga_horaria, banner_path, cursos, vagas,
inscricao_aberta, permite_sem_inscricao, checkin_qr_evento, checkin_equipe,
checkin_abre_min, checkin_fecha_min, certificado_modelo, ac_categoria_id, valor)
VALUES (coalesce(v_id, gen_random_uuid()), trim(p->>'titulo'), nullif(trim(p->>'resumo'), ''), nullif(p->>'descricao', ''),
nullif(trim(p->>'local'), ''), (p->>'inicio')::timestamptz, (p->>'fim')::timestamptz,
coalesce((p->>'carga_horaria')::numeric, 0), nullif(p->>'banner_path', ''),
coalesce((SELECT array_agg(x) FROM jsonb_array_elements_text(coalesce(p->'cursos', '[]')) x), '{}'),
nullif(p->>'vagas', '')::int, coalesce((p->>'inscricao_aberta')::boolean, true),
CASE WHEN v_valor > 0 THEN false ELSE coalesce((p->>'permite_sem_inscricao')::boolean, true) END,
coalesce((p->>'checkin_qr_evento')::boolean, true),
coalesce((p->>'checkin_equipe')::boolean, true), coalesce((p->>'checkin_abre_min')::int, 60),
coalesce((p->>'checkin_fecha_min')::int, 60), coalesce(nullif(p->>'certificado_modelo', ''), 'certificado_evento'),
nullif(p->>'ac_categoria_id', ''), v_valor)
ON CONFLICT (id) DO UPDATE SET titulo = EXCLUDED.titulo, resumo = EXCLUDED.resumo, descricao = EXCLUDED.descricao,
local = EXCLUDED.local, inicio = EXCLUDED.inicio, fim = EXCLUDED.fim, carga_horaria = EXCLUDED.carga_horaria,
banner_path = EXCLUDED.banner_path, cursos = EXCLUDED.cursos, vagas = EXCLUDED.vagas,
inscricao_aberta = EXCLUDED.inscricao_aberta, permite_sem_inscricao = EXCLUDED.permite_sem_inscricao,
checkin_qr_evento = EXCLUDED.checkin_qr_evento, checkin_equipe = EXCLUDED.checkin_equipe,
checkin_abre_min = EXCLUDED.checkin_abre_min, checkin_fecha_min = EXCLUDED.checkin_fecha_min,
certificado_modelo = EXCLUDED.certificado_modelo, ac_categoria_id = EXCLUDED.ac_categoria_id,
valor = EXCLUDED.valor, updated_at = now()
RETURNING * INTO v_e;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), CASE WHEN v_id IS NULL THEN 'criar' ELSE 'editar' END, 'eventos', v_e.id::text, to_jsonb(v_e) - 'segredo');
RETURN public.evento_detalhe(v_e.id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.evento_status(p_id uuid, p_status text, p_avisar boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_e public.eventos;
v_quando text;
BEGIN
SELECT * INTO v_e FROM public.eventos WHERE id = p_id FOR UPDATE;
IF v_e.id IS NULL OR NOT public._evento_pode_editar(v_e) THEN RAISE EXCEPTION 'Sem permissão' USING ERRCODE = '42501'; END IF;
IF p_status NOT IN ('rascunho','publicado','encerrado','cancelado') THEN RAISE EXCEPTION 'Situação inválida' USING ERRCODE = '22023'; END IF;
UPDATE public.eventos SET status = p_status, updated_at = now() WHERE id = p_id RETURNING * INTO v_e;
v_quando := to_char(v_e.inicio AT TIME ZONE 'America/Fortaleza', 'DD/MM "às" HH24:MI') || coalesce(' — ' || v_e.local, '');
IF p_status = 'publicado' AND coalesce(p_avisar, false) THEN
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'aluno', a.user_id, 'evento', 'Novo evento: ' || v_e.titulo, v_quando || coalesce(E'\n' || v_e.resumo, ''), '/conecta/eventos/' || v_e.id
FROM public.alunos a
WHERE a.user_id IS NOT NULL AND a.situacao = 'ativo' AND (cardinality(v_e.cursos) = 0 OR a.curso_id = ANY(v_e.cursos));
ELSIF p_status = 'cancelado' THEN
INSERT INTO public.notificacoes (destino_role, user_id, tipo, titulo, mensagem, link)
SELECT 'aluno', a.user_id, 'evento', 'Evento cancelado: ' || v_e.titulo, 'O evento de ' || v_quando || ' foi cancelado.', '/conecta/eventos/' || v_e.id
FROM public.evento_inscricoes i JOIN public.alunos a ON a.id = i.aluno_id
WHERE i.evento_id = p_id AND i.status = 'inscrito' AND a.user_id IS NOT NULL;
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'status_' || p_status, 'eventos', p_id::text, jsonb_build_object('avisar', p_avisar));
RETURN public.evento_detalhe(p_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.eventos_listar()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Sessão expirada' USING ERRCODE = '42501'; END IF;
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid();
IF v_aluno.id IS NULL AND NOT public.is_equipe() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
RETURN coalesce((
SELECT jsonb_agg(public._evento_json(e, v_aluno.id) ORDER BY e.inicio DESC)
FROM public.eventos e
WHERE CASE WHEN v_aluno.id IS NOT NULL THEN public._evento_visivel_aluno(e, v_aluno.curso_id)
ELSE e.status <> 'rascunho' OR public._evento_pode_editar(e) END), '[]'::jsonb);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.gerar_folha_admin(p_periodo_inicio date, p_periodo_fim date, p_funcionario_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  f RECORD; d date; dow int; v_dias_prev int; v_dias_pres int;
  v_faltas int; v_atrasos int; v_saidas int; v_extras numeric;
  v_adic numeric; v_desc numeric; v_final numeric;
  v_count int := 0; v_escala RECORD;
BEGIN
  IF NOT public.has_role(auth.uid(),'admin') THEN RAISE EXCEPTION 'sem permissão'; END IF;
  IF p_periodo_fim < p_periodo_inicio THEN RAISE EXCEPTION 'período inválido'; END IF;

  FOR f IN SELECT * FROM public.funcionarios_administrativos
           WHERE ativo = true AND (p_funcionario_id IS NULL OR id = p_funcionario_id)
  LOOP
    SELECT * INTO v_escala FROM public.escalas_administrativas WHERE id = f.escala_id;
    v_dias_prev := 0;
    d := p_periodo_inicio;
    WHILE d <= p_periodo_fim LOOP
      dow := EXTRACT(DOW FROM d);
      IF v_escala.dias_semana IS NULL THEN
        IF dow BETWEEN 1 AND 5 THEN v_dias_prev := v_dias_prev + 1; END IF;
      ELSIF dow = ANY(v_escala.dias_semana) THEN
        v_dias_prev := v_dias_prev + 1;
      END IF;
      d := d + 1;
    END LOOP;

    SELECT COUNT(DISTINCT data) INTO v_dias_pres
    FROM public.registros_ponto_administrativo
    WHERE funcionario_id = f.id AND data BETWEEN p_periodo_inicio AND p_periodo_fim
      AND tipo_marcacao = 'entrada_expediente';

    v_faltas := GREATEST(v_dias_prev - v_dias_pres, 0);

    SELECT COUNT(*) INTO v_atrasos FROM public.registros_ponto_administrativo
    WHERE funcionario_id = f.id AND data BETWEEN p_periodo_inicio AND p_periodo_fim
      AND status = 'atraso';

    SELECT COUNT(*) INTO v_saidas FROM public.registros_ponto_administrativo
    WHERE funcionario_id = f.id AND data BETWEEN p_periodo_inicio AND p_periodo_fim
      AND status = 'saida_antecipada';

    SELECT COALESCE(SUM(quantidade_horas),0) INTO v_extras
    FROM public.ajustes_folha_administrativo
    WHERE funcionario_id = f.id AND tipo='hora_extra'
      AND periodo_inicio = p_periodo_inicio AND periodo_fim = p_periodo_fim;

    SELECT COALESCE(SUM(valor),0) INTO v_adic
    FROM public.ajustes_folha_administrativo
    WHERE funcionario_id = f.id AND tipo IN ('adicional','hora_extra')
      AND periodo_inicio = p_periodo_inicio AND periodo_fim = p_periodo_fim;

    SELECT COALESCE(SUM(valor),0) INTO v_desc
    FROM public.ajustes_folha_administrativo
    WHERE funcionario_id = f.id AND tipo='desconto'
      AND periodo_inicio = p_periodo_inicio AND periodo_fim = p_periodo_fim;

    v_final := f.salario_quinzenal + v_adic - v_desc;

    INSERT INTO public.folha_administrativo_apoio(
      funcionario_id, periodo_inicio, periodo_fim, salario_quinzenal,
      dias_previstos, dias_presentes, faltas, atrasos, saidas_antecipadas,
      horas_extras, adicionais, descontos, valor_final
    ) VALUES (
      f.id, p_periodo_inicio, p_periodo_fim, f.salario_quinzenal,
      v_dias_prev, v_dias_pres, v_faltas, v_atrasos, v_saidas,
      v_extras, v_adic, v_desc, v_final
    )
    ON CONFLICT (funcionario_id, periodo_inicio, periodo_fim) DO UPDATE SET
      salario_quinzenal = EXCLUDED.salario_quinzenal,
      dias_previstos = EXCLUDED.dias_previstos,
      dias_presentes = EXCLUDED.dias_presentes,
      faltas = EXCLUDED.faltas,
      atrasos = EXCLUDED.atrasos,
      saidas_antecipadas = EXCLUDED.saidas_antecipadas,
      horas_extras = EXCLUDED.horas_extras,
      adicionais = EXCLUDED.adicionais,
      descontos = EXCLUDED.descontos,
      valor_final = EXCLUDED.valor_final,
      updated_at = now();

    v_count := v_count + 1;
  END LOOP;

  RETURN jsonb_build_object('ok',true,'processados',v_count);
END $function$
;

CREATE OR REPLACE FUNCTION public.get_historico_professor(p_prof_id uuid, p_pin text, p_limite integer DEFAULT 5)
 RETURNS TABLE(id uuid, professor_id uuid, materia_id uuid, turma_id uuid, data date, horarios integer[], quantidade_horarios integer, carga_horaria integer, valor_total numeric, observacao text, status_aprovacao text, retroativo boolean, substituicao boolean, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT
      r.id, r.professor_id, r.materia_id, r.turma_id, r.data,
      r.horarios, r.quantidade_horarios, r.carga_horaria, r.valor_total,
      r.observacao, r.status_aprovacao, r.retroativo, r.substituicao, r.created_at
    FROM public.registros_ponto r
    WHERE r.professor_id = p_prof_id
    ORDER BY r.created_at DESC
    LIMIT GREATEST(LEAST(p_limite, 100), 1);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.get_historico_professor_seguro(p_prof_id uuid, p_pin text, p_limite integer DEFAULT 5)
 RETURNS TABLE(id uuid, professor_id uuid, materia_id uuid, turma_id uuid, data date, horarios integer[], quantidade_horarios integer, carga_horaria integer, valor_total numeric, observacao text, status_aprovacao text, retroativo boolean, substituicao boolean, created_at timestamp with time zone)
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT * FROM public.get_historico_professor(p_prof_id, p_pin, p_limite);
$function$
;

CREATE OR REPLACE FUNCTION public.has_any_role(_roles app_role[])
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT EXISTS (SELECT 1 FROM public.user_roles WHERE user_id = auth.uid() AND role = ANY(_roles));
$function$
;

CREATE OR REPLACE FUNCTION public.has_role(_user_id uuid, _role app_role)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT EXISTS (
    SELECT 1 FROM public.user_roles WHERE user_id = _user_id AND role = _role
  )
$function$
;

CREATE OR REPLACE FUNCTION public.historico_ponto_admin(p_func_id uuid, p_pin text, p_limite integer DEFAULT 10)
 RETURNS TABLE(id uuid, data date, tipo_marcacao text, horario_previsto time without time zone, horario_real timestamp with time zone, diferenca_minutos integer, status text, justificativa text)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._func_adm_validate(p_func_id, p_pin);
  RETURN QUERY
  SELECT r.id, r.data, r.tipo_marcacao, r.horario_previsto, r.horario_real,
         r.diferenca_minutos, r.status, r.justificativa
  FROM public.registros_ponto_administrativo r
  WHERE r.funcionario_id = p_func_id
  ORDER BY r.horario_real DESC
  LIMIT GREATEST(LEAST(p_limite,50),1);
END $function$
;

CREATE OR REPLACE FUNCTION public.is_dia_letivo(d date)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  t text;
  dow int;
BEGIN
  SELECT tipo INTO t FROM public.calendario_academico WHERE data = d;
  IF t IN ('feriado','recesso') THEN
    RETURN false;
  END IF;
  IF t IN ('sabado_letivo','reposicao','evento','prova') THEN
    RETURN true;
  END IF;
  dow := EXTRACT(DOW FROM d);
  IF dow = 0 THEN RETURN false; END IF; -- domingo
  IF dow = 6 THEN RETURN false; END IF; -- sábado sem marcação
  RETURN true;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.is_equipe()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT public.has_any_role(ARRAY['admin','secretaria','coordenador','diretor','setor']::public.app_role[])
OR EXISTS (SELECT 1 FROM public.setor_membros WHERE user_id = auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.is_secretaria()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT public.has_any_role(ARRAY['secretaria','admin']::public.app_role[]) OR public.membro_setor('secretaria');
$function$
;

CREATE OR REPLACE FUNCTION public.lancar_hora_aula_extra(p_professor_id uuid, p_materia_id uuid, p_turma_id uuid, p_data date, p_horarios integer[], p_motivo text, p_competencia_origem date, p_competencia_pagamento date, p_observacao text, p_tipo text DEFAULT 'hora_aula_extra'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_minutos int;
  v_valor numeric;
  v_qtd int;
  v_carga int;
  v_total numeric;
  v_reg uuid;
  v_curso_materia text;
  v_curso_turma text;
BEGIN
  IF NOT public.has_role(v_user,'admin') THEN
    RAISE EXCEPTION 'sem permissão';
  END IF;
  IF p_motivo IS NULL OR length(trim(p_motivo)) < 3 THEN
    RAISE EXCEPTION 'motivo obrigatório';
  END IF;
  IF p_horarios IS NULL OR array_length(p_horarios,1) IS NULL THEN
    RAISE EXCEPTION 'horários obrigatórios';
  END IF;
  IF p_tipo NOT IN ('hora_aula_extra','ajuste_retroativo') THEN
    RAISE EXCEPTION 'tipo inválido';
  END IF;
  IF p_materia_id IS NULL THEN
    RAISE EXCEPTION 'disciplina obrigatória';
  END IF;
  IF p_turma_id IS NULL THEN
    RAISE EXCEPTION 'turma obrigatória';
  END IF;
  SELECT curso_id INTO v_curso_materia FROM public.materias WHERE id = p_materia_id;
  SELECT curso_id INTO v_curso_turma FROM public.turmas WHERE id = p_turma_id;
  IF NOT EXISTS (SELECT 1 FROM public.turma_materias WHERE turma_id = p_turma_id AND materia_id = p_materia_id)
     AND NOT EXISTS (SELECT 1 FROM public.horarios_aula WHERE turma_id = p_turma_id AND materia_id = p_materia_id)
     AND v_curso_materia IS DISTINCT FROM v_curso_turma THEN
    RAISE EXCEPTION 'turma não corresponde à disciplina: escolha uma turma do curso da disciplina';
  END IF;
  v_minutos := public._minutos_pagamento_hora_aula();
  v_qtd := array_length(p_horarios,1);
  v_carga := v_qtd * v_minutos;
  SELECT COALESCE(valor_hora_aula,0) INTO v_valor FROM public.professores WHERE id = p_professor_id;
  v_total := ROUND((v_qtd * v_valor), 2);
  INSERT INTO public.registros_ponto(
    professor_id, materia_id, turma_id, data, horarios,
    quantidade_horarios, carga_horaria, valor_total,
    observacao, status_aprovacao, retroativo,
    tipo_registro, origem, gerado_por, gerado_em, competencia_pagamento
  ) VALUES (
    p_professor_id, p_materia_id, p_turma_id, p_data, p_horarios,
    v_qtd, v_carga, v_total,
    COALESCE(p_observacao,'') || E'\nMotivo: ' || p_motivo, 'aprovado', true,
    p_tipo, 'ajuste_admin', v_user, now(), p_competencia_pagamento
  ) RETURNING id INTO v_reg;
  INSERT INTO public.payroll_adjustment_audit_logs(user_id, action, entity_type, entity_id, description, new_data)
  VALUES (v_user, 'lancar_extra', 'registro_ponto', v_reg,
          'Lançamento de ' || p_tipo,
          jsonb_build_object('professor', p_professor_id, 'data', p_data,
                             'horarios', p_horarios, 'competencia_pagamento', p_competencia_pagamento,
                             'motivo', p_motivo, 'materia', p_materia_id, 'turma', p_turma_id,
                             'curso', v_curso_turma));
  RETURN jsonb_build_object('ok', true, 'id', v_reg, 'valor_total', v_total);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.list_funcionarios_admin_ativos()
 RETURNS TABLE(id uuid, nome_completo text, tipo_funcionario text, funcao_nome text, escala_id uuid)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT f.id, f.nome_completo, f.tipo_funcionario, fn.nome, f.escala_id
  FROM public.funcionarios_administrativos f
  LEFT JOIN public.funcoes_administrativas fn ON fn.id = f.funcao_id
  WHERE f.ativo = true
  ORDER BY f.nome_completo;
$function$
;

CREATE OR REPLACE FUNCTION public.list_professores_ativos()
 RETURNS TABLE(id uuid, nome text, valor_hora_aula numeric)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
  SELECT p.id, p.nome, p.valor_hora_aula
  FROM public.professores p
  WHERE p.status = 'ativo'
  ORDER BY p.nome;
$function$
;

CREATE OR REPLACE FUNCTION public.listar_registros_admin_full(p_inicio date DEFAULT NULL::date, p_fim date DEFAULT NULL::date)
 RETURNS TABLE(id uuid, funcionario_id uuid, funcionario_nome text, funcao_nome text, data date, tipo_marcacao text, horario_previsto time without time zone, horario_real timestamp with time zone, diferenca_minutos integer, status text, justificativa text, latitude double precision, longitude double precision, status_aprovacao text, retroativo boolean, motivo_rejeicao text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  IF NOT public.has_role(auth.uid(),'admin') THEN RAISE EXCEPTION 'sem permissão'; END IF;
  RETURN QUERY
    SELECT r.id, r.funcionario_id, f.nome_completo, fn.nome,
           r.data, r.tipo_marcacao, r.horario_previsto, r.horario_real,
           r.diferenca_minutos, r.status, r.justificativa,
           r.latitude, r.longitude,
           r.status_aprovacao, r.retroativo, r.motivo_rejeicao, r.created_at
    FROM public.registros_ponto_administrativo r
    JOIN public.funcionarios_administrativos f ON f.id = r.funcionario_id
    LEFT JOIN public.funcoes_administrativas fn ON fn.id = f.funcao_id
    WHERE (p_inicio IS NULL OR r.data >= p_inicio)
      AND (p_fim IS NULL OR r.data <= p_fim)
    ORDER BY r.horario_real DESC;
END $function$
;

CREATE OR REPLACE FUNCTION public.membro_setor(_setor text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT public.has_role(auth.uid(), 'admin')
OR EXISTS (SELECT 1 FROM public.setor_membros WHERE setor_id = _setor AND user_id = auth.uid());
$function$
;

CREATE OR REPLACE FUNCTION public.meu_contato_salvar(p_email text, p_telefone text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
v_tel text := nullif(btrim(coalesce(p_telefone, '')), '');
BEGIN
IF v_email IS NOT NULL AND v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' THEN
RAISE EXCEPTION 'E-mail inválido' USING ERRCODE = '22023';
END IF;
UPDATE public.alunos SET email = v_email, telefone = v_tel, updated_at = now()
WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
IF NOT FOUND THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
RETURN jsonb_build_object('email', v_email, 'telefone', v_tel);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.minhas_notificacoes(p_limite integer DEFAULT 30)
 RETURNS TABLE(id uuid, tipo text, titulo text, mensagem text, link text, lida boolean, created_at timestamp with time zone)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT n.id, n.tipo, n.titulo, n.mensagem, regexp_replace(coalesce(n.link, ''), '^/central', '/conecta'), n.lida, n.created_at
FROM public.notificacoes n WHERE n.user_id = auth.uid() AND auth.uid() IS NOT NULL
ORDER BY n.created_at DESC LIMIT least(greatest(p_limite, 1), 100);
$function$
;

CREATE OR REPLACE FUNCTION public.minhas_preferencias()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT jsonb_build_object('email_notificacoes',
coalesce((SELECT email_notificacoes FROM public.usuario_preferencias WHERE user_id = auth.uid()), true));
$function$
;

CREATE OR REPLACE FUNCTION public.minhas_preferencias_salvar(p_email_notificacoes boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF auth.uid() IS NULL THEN RAISE EXCEPTION 'Sessão expirada' USING ERRCODE = '42501'; END IF;
INSERT INTO public.usuario_preferencias (user_id, email_notificacoes) VALUES (auth.uid(), p_email_notificacoes)
ON CONFLICT (user_id) DO UPDATE SET email_notificacoes = EXCLUDED.email_notificacoes, updated_at = now();
RETURN public.minhas_preferencias();
END;
$function$
;

CREATE OR REPLACE FUNCTION public.notificacao_professor_excluir(p_prof_id uuid, p_pin text, p_notificacao_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  DELETE FROM public.notificacoes
  WHERE id = p_notificacao_id
    AND professor_id = p_prof_id;
  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.notificacao_professor_marcar_lida(p_prof_id uuid, p_pin text, p_notificacao_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  UPDATE public.notificacoes
  SET lida = true
  WHERE id = p_notificacao_id
    AND (professor_id = p_prof_id OR destino_role = 'broadcast');
  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.notificacoes_minhas_marcar_lidas(p_ids uuid[])
 RETURNS void
 LANGUAGE sql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
UPDATE public.notificacoes SET lida = true WHERE user_id = auth.uid() AND id = ANY(p_ids);
$function$
;

CREATE OR REPLACE FUNCTION public.notificacoes_professor_excluir_todas(p_prof_id uuid, p_pin text, p_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  DELETE FROM public.notificacoes
  WHERE id = ANY(COALESCE(p_ids, '{}'::uuid[]))
    AND professor_id = p_prof_id;
  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.notificacoes_professor_listar(p_prof_id uuid, p_pin text, p_limite integer DEFAULT 30)
 RETURNS TABLE(id uuid, destino_role text, professor_id uuid, tipo text, titulo text, mensagem text, link text, lida boolean, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT n.id, n.destino_role, n.professor_id, n.tipo, n.titulo, n.mensagem, n.link, n.lida, n.created_at
    FROM public.notificacoes n
    WHERE n.professor_id = p_prof_id OR n.destino_role = 'broadcast'
    ORDER BY n.created_at DESC
    LIMIT GREATEST(LEAST(COALESCE(p_limite, 30), 100), 1);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.notificacoes_professor_marcar_todas_lidas(p_prof_id uuid, p_pin text, p_ids uuid[])
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  UPDATE public.notificacoes
  SET lida = true
  WHERE id = ANY(COALESCE(p_ids, '{}'::uuid[]))
    AND (professor_id = p_prof_id OR destino_role = 'broadcast');
  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.pagamento_config_obter()
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT jsonb_build_object('pix_payload', pix_payload, 'favorecido', favorecido, 'documento', documento, 'instrucoes', instrucoes,
'updated_at', updated_at)
FROM public.pagamento_config WHERE id = 1 AND auth.uid() IS NOT NULL;
$function$
;

CREATE OR REPLACE FUNCTION public.pagamento_config_salvar(p jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_payload text := nullif(btrim(coalesce(p->>'pix_payload', '')), '');
BEGIN
IF NOT public.is_secretaria() THEN RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501'; END IF;
IF v_payload IS NOT NULL AND v_payload !~ '^000201.*br\.gov\.bcb\.pix.*6304[0-9A-Fa-f]{4}$' THEN
RAISE EXCEPTION 'O código Pix não parece válido. Cole o "Pix copia e cola" completo do banco.' USING ERRCODE = '22023';
END IF;
INSERT INTO public.pagamento_config (id, pix_payload, favorecido, documento, instrucoes, updated_at, updated_by)
VALUES (1, v_payload, nullif(btrim(p->>'favorecido'), ''), nullif(btrim(p->>'documento'), ''), nullif(btrim(p->>'instrucoes'), ''), now(), auth.uid())
ON CONFLICT (id) DO UPDATE SET pix_payload = EXCLUDED.pix_payload, favorecido = EXCLUDED.favorecido, documento = EXCLUDED.documento,
instrucoes = EXCLUDED.instrucoes, updated_at = now(), updated_by = auth.uid();
RETURN public.pagamento_config_obter();
END;
$function$
;

CREATE OR REPLACE FUNCTION public.permuta_aprovar(p_permuta_id uuid, p_acao text, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v RECORD; v_pa numeric; v_pb numeric;
  v_carga_a int; v_carga_b int;
  v_minutos int := 50;
  v_qtd_a int; v_qtd_b int;
  v_reg_a uuid; v_reg_b uuid;
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin') THEN
    RAISE EXCEPTION 'sem permissão' USING ERRCODE = '28000';
  END IF;

  IF p_acao NOT IN ('aprovar','rejeitar') THEN RAISE EXCEPTION 'ação inválida'; END IF;
  SELECT * INTO v FROM public.permutas WHERE id = p_permuta_id;
  IF v.id IS NULL THEN RAISE EXCEPTION 'Permuta não encontrada'; END IF;
  IF v.status <> 'pendente_admin' THEN RAISE EXCEPTION 'Permuta não está aguardando aprovação'; END IF;

  IF p_acao = 'rejeitar' THEN
    UPDATE public.permutas SET status='rejeitado',
      motivo_rejeicao=COALESCE(p_motivo,'Rejeitada'),
      aprovado_admin_em=now(), aprovado_por=auth.uid()
    WHERE id=p_permuta_id;
    INSERT INTO public.notificacoes(tipo,titulo,mensagem,destino_role,professor_id,link)
    VALUES ('permuta','Permuta rejeitada','Sua permuta foi rejeitada pela administração.','professor',v.professor_a_id,'/permuta'),
           ('permuta','Permuta rejeitada','A permuta foi rejeitada pela administração.','professor',v.professor_b_id,'/permuta');
    RETURN jsonb_build_object('ok',true,'status','rejeitado');
  END IF;

  SELECT COALESCE(valor_hora_aula,0) INTO v_pa FROM public.professores WHERE id=v.professor_a_id;
  SELECT COALESCE(valor_hora_aula,0) INTO v_pb FROM public.professores WHERE id=v.professor_b_id;

  SELECT COALESCE((data->>'minutos_por_horario')::int, 50) INTO v_minutos
  FROM public.app_settings WHERE id='global';

  v_qtd_a := COALESCE(array_length(v.horarios_a,1),0);
  v_qtd_b := COALESCE(array_length(v.horarios_b,1),0);
  v_carga_a := v_qtd_a * v_minutos;
  v_carga_b := v_qtd_b * v_minutos;

  INSERT INTO public.registros_ponto(
    professor_id, materia_id, turma_id, data, horarios,
    quantidade_horarios, carga_horaria, valor_total,
    observacao, status_aprovacao
  ) VALUES (
    v.professor_a_id, v.materia_a_id, v.turma_a_id, v.data_a, v.horarios_a,
    v_qtd_a, v_carga_a, ROUND(v_qtd_a * v_pa, 2),
    'Permuta aprovada (assumiu aula de outro professor)', 'aprovado'
  ) RETURNING id INTO v_reg_a;

  INSERT INTO public.registros_ponto(
    professor_id, materia_id, turma_id, data, horarios,
    quantidade_horarios, carga_horaria, valor_total,
    observacao, status_aprovacao
  ) VALUES (
    v.professor_b_id, v.materia_b_id, v.turma_b_id, v.data_b, v.horarios_b,
    v_qtd_b, v_carga_b, ROUND(v_qtd_b * v_pb, 2),
    'Permuta aprovada (assumiu aula de outro professor)', 'aprovado'
  ) RETURNING id INTO v_reg_b;

  UPDATE public.permutas SET status='aprovado',
    aprovado_admin_em=now(), aprovado_por=auth.uid(),
    registro_a_id=v_reg_a, registro_b_id=v_reg_b
  WHERE id=p_permuta_id;

  INSERT INTO public.notificacoes(tipo,titulo,mensagem,destino_role,professor_id,link)
  VALUES ('permuta','Permuta aprovada','Sua permuta foi aprovada e registrada na folha.','professor',v.professor_a_id,'/permuta'),
         ('permuta','Permuta aprovada','A permuta foi aprovada e registrada na folha.','professor',v.professor_b_id,'/permuta');

  INSERT INTO public.payroll_adjustment_audit_logs(user_id, action, entity_type, entity_id, description, new_data)
  VALUES (auth.uid(), 'permuta_aprovada', 'permuta', p_permuta_id,
          'Permuta aprovada entre professores',
          jsonb_build_object('registro_a', v_reg_a, 'registro_b', v_reg_b));

  RETURN jsonb_build_object('ok',true,'status','aprovado','registro_a_id',v_reg_a,'registro_b_id',v_reg_b);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.permuta_listar(p_prof_id uuid, p_pin text)
 RETURNS TABLE(id uuid, professor_a_id uuid, professor_a_nome text, professor_b_id uuid, professor_b_nome text, data_a date, horarios_a integer[], materia_a_nome text, turma_a_nome text, data_b date, horarios_b integer[], materia_b_nome text, turma_b_nome text, observacao text, status text, motivo_rejeicao text, created_at timestamp with time zone)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT p.id, p.professor_a_id, pa.nome,
           p.professor_b_id, pb.nome,
           p.data_a, p.horarios_a, ma.nome, ta.nome,
           p.data_b, p.horarios_b, mb.nome, tb.nome,
           p.observacao, p.status, p.motivo_rejeicao, p.created_at
    FROM public.permutas p
    LEFT JOIN public.professores pa ON pa.id = p.professor_a_id
    LEFT JOIN public.professores pb ON pb.id = p.professor_b_id
    LEFT JOIN public.materias ma ON ma.id = p.materia_a_id
    LEFT JOIN public.materias mb ON mb.id = p.materia_b_id
    LEFT JOIN public.turmas ta ON ta.id = p.turma_a_id
    LEFT JOIN public.turmas tb ON tb.id = p.turma_b_id
    WHERE p.professor_a_id = p_prof_id OR p.professor_b_id = p_prof_id
    ORDER BY p.created_at DESC;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.permuta_responder(p_prof_b_id uuid, p_pin text, p_permuta_id uuid, p_aceitar boolean, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v RECORD;
BEGIN
  PERFORM public._prof_validate(p_prof_b_id, p_pin);
  SELECT * INTO v FROM public.permutas WHERE id = p_permuta_id;
  IF v.id IS NULL THEN RAISE EXCEPTION 'Permuta não encontrada'; END IF;
  IF v.professor_b_id <> p_prof_b_id THEN RAISE EXCEPTION 'Sem permissão'; END IF;
  IF v.status <> 'pendente_b' THEN RAISE EXCEPTION 'Permuta já respondida'; END IF;

  IF p_aceitar THEN
    UPDATE public.permutas SET status='pendente_admin', aceito_b_em=now() WHERE id=p_permuta_id;
    INSERT INTO public.notificacoes(tipo,titulo,mensagem,destino_role,link)
    VALUES('permuta','Permuta aguardando aprovação',
           'Há uma permuta entre professores aguardando aprovação.','admin','/admin/permutas');
  ELSE
    UPDATE public.permutas SET status='rejeitado', motivo_rejeicao=COALESCE(p_motivo,'Recusada pelo professor'),
                                 aceito_b_em=now()
    WHERE id=p_permuta_id;
    INSERT INTO public.notificacoes(tipo,titulo,mensagem,destino_role,professor_id,link)
    VALUES('permuta','Permuta recusada','Sua solicitação de permuta foi recusada.','professor',v.professor_a_id,'/permuta');
  END IF;

  RETURN jsonb_build_object('ok', true);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.permuta_solicitar(p_prof_a_id uuid, p_pin text, p_prof_b_id uuid, p_data_a date, p_horarios_a integer[], p_materia_a_id uuid, p_turma_a_id uuid, p_data_b date, p_horarios_b integer[], p_materia_b_id uuid, p_turma_b_id uuid, p_observacao text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE v_id uuid;
BEGIN
  PERFORM public._prof_validate(p_prof_a_id, p_pin);
  IF p_prof_a_id = p_prof_b_id THEN RAISE EXCEPTION 'Professores devem ser diferentes'; END IF;
  IF array_length(p_horarios_a,1) IS NULL OR array_length(p_horarios_b,1) IS NULL THEN
    RAISE EXCEPTION 'Horários obrigatórios';
  END IF;

  INSERT INTO public.permutas(
    professor_a_id, professor_b_id,
    data_a, horarios_a, materia_a_id, turma_a_id,
    data_b, horarios_b, materia_b_id, turma_b_id,
    observacao, status
  ) VALUES (
    p_prof_a_id, p_prof_b_id,
    p_data_a, p_horarios_a, p_materia_a_id, p_turma_a_id,
    p_data_b, p_horarios_b, p_materia_b_id, p_turma_b_id,
    p_observacao, 'pendente_b'
  ) RETURNING id INTO v_id;

  INSERT INTO public.notificacoes(tipo, titulo, mensagem, destino_role, professor_id, link)
  VALUES ('permuta','Nova solicitação de permuta',
          'Você recebeu uma proposta de troca de horário.','professor',p_prof_b_id,'/permuta');

  RETURN jsonb_build_object('ok', true, 'id', v_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.pode_atuar_setor(_setor text, _curso text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT CASE
WHEN _setor IN ('coordenacao','comissao_tcc') THEN
public.coordena_curso(_curso)
OR EXISTS (SELECT 1 FROM public.setor_membros
WHERE setor_id = _setor AND user_id = auth.uid()
AND (curso_id IS NULL OR curso_id = _curso))
WHEN _setor = 'secretaria' THEN public.is_secretaria()
ELSE public.membro_setor(_setor)
END;
$function$
;

CREATE OR REPLACE FUNCTION public.pode_enviar_documento(_name text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT EXISTS (SELECT 1 FROM public.documentos d
WHERE d.id::text || '.pdf' = _name AND d.status = 'assinado' AND d.storage_path IS NULL
AND public.is_equipe() AND public._documento_pode_ver(d));
$function$
;

CREATE OR REPLACE FUNCTION public.pode_gerir_eventos()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT public.is_equipe();
$function$
;

CREATE OR REPLACE FUNCTION public.pode_ver_anexo(_name text)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_sensivel boolean;
v_p public.protocolos;
BEGIN
IF split_part(_name, '/', 1) = public.current_aluno_id()::text THEN
RETURN true;
END IF;
SELECT a.sensivel INTO v_sensivel FROM public.protocolo_anexos a WHERE a.storage_path = _name;
IF NOT FOUND THEN RETURN false; END IF;
SELECT p.* INTO v_p FROM public.protocolos p JOIN public.protocolo_anexos a ON a.protocolo_id = p.id WHERE a.storage_path = _name;
RETURN public._protocolo_pode_ver(v_p) AND (NOT v_sensivel OR public._protocolo_pode_ver_sensivel(v_p));
END;
$function$
;

CREATE OR REPLACE FUNCTION public.pode_ver_documento_arquivo(_name text)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT EXISTS (SELECT 1 FROM public.documentos d WHERE d.id::text || '.pdf' = _name AND public._documento_pode_ver(d));
$function$
;

CREATE OR REPLACE FUNCTION public.processar_data_gerar(p_data date, p_tipo text, p_origem text, p_titulo text, p_scope_type text DEFAULT 'instituicao'::text, p_scope_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_vinc uuid := gen_random_uuid();
  v_minutos int;
  v_valor numeric;
  v_carga int;
  v_total numeric;
  v_reg_id uuid;
  v_criados int := 0;
  v_ignorados int := 0;
  v_obs text;
  r RECORD;
BEGIN
  IF NOT public.has_role(v_user,'admin') THEN
    RAISE EXCEPTION 'sem permissão';
  END IF;
  IF p_tipo NOT IN ('feriado_remunerado','ponto_facultativo') THEN
    RAISE EXCEPTION 'tipo inválido';
  END IF;

  v_minutos := public._minutos_pagamento_hora_aula();
  v_obs := CASE p_tipo
    WHEN 'feriado_remunerado' THEN 'Registro gerado automaticamente por feriado cadastrado no calendário acadêmico.'
    ELSE 'Registro gerado automaticamente por ponto facultativo cadastrado pela administração.'
  END;

  FOR r IN
    SELECT * FROM public.processar_data_preview(p_data, p_scope_type, p_scope_id)
    WHERE ja_existe = false
  LOOP
    BEGIN
      SELECT COALESCE(valor_hora_aula,0) INTO v_valor FROM public.professores WHERE id = r.professor_id;
      v_carga := v_minutos;
      v_total := ROUND(v_valor, 2);

      INSERT INTO public.registros_ponto(
        professor_id, materia_id, turma_id, data, horarios,
        quantidade_horarios, carga_horaria, valor_total,
        observacao, status_aprovacao,
        tipo_registro, origem, gerado_por, gerado_em, vinculo_processamento
      ) VALUES (
        r.professor_id, r.materia_id, r.turma_id, p_data, ARRAY[r.horario_id],
        1, v_carga, v_total,
        v_obs || ' (' || COALESCE(p_titulo,'') || ')', 'aprovado',
        p_tipo, COALESCE(p_origem,'calendario_academico'), v_user, now(), v_vinc
      ) RETURNING id INTO v_reg_id;

      INSERT INTO public.generated_class_records(
        source_type, source_date, source_title,
        professor_id, turma_id, materia_id, horario_id,
        hours_quantity, registro_ponto_id, vinculo_processamento,
        generated_by, notes
      ) VALUES (
        p_tipo, p_data, p_titulo,
        r.professor_id, r.turma_id, r.materia_id, r.horario_id,
        1, v_reg_id, v_vinc, v_user, v_obs
      );
      v_criados := v_criados + 1;
    EXCEPTION WHEN unique_violation THEN
      v_ignorados := v_ignorados + 1;
    END;
  END LOOP;

  INSERT INTO public.payroll_adjustment_audit_logs(user_id, action, entity_type, entity_id, description, new_data)
  VALUES (v_user, 'processar_data', 'data', NULL,
          'Processamento da data ' || p_data || ' tipo ' || p_tipo,
          jsonb_build_object('data', p_data, 'tipo', p_tipo, 'titulo', p_titulo,
                             'criados', v_criados, 'ignorados', v_ignorados,
                             'vinculo', v_vinc));

  RETURN jsonb_build_object('ok', true, 'criados', v_criados, 'ignorados', v_ignorados, 'vinculo', v_vinc);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.processar_data_preview(p_data date, p_scope_type text DEFAULT 'instituicao'::text, p_scope_id uuid DEFAULT NULL::uuid)
 RETURNS TABLE(professor_id uuid, professor_nome text, turma_id uuid, turma_nome text, curso_id text, materia_id uuid, materia_nome text, horario_id integer, dia_semana integer, ja_existe boolean)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_dow integer;
BEGIN
  IF NOT public.has_role(auth.uid(), 'admin') THEN
    RAISE EXCEPTION 'sem permissão';
  END IF;

  IF p_data IS NULL THEN
    RAISE EXCEPTION 'p_data é obrigatório';
  END IF;

  v_dow := EXTRACT(DOW FROM p_data);

  RETURN QUERY
    SELECT
      h.professor_id,
      p.nome AS professor_nome,
      h.turma_id,
      t.nome AS turma_nome,
      t.curso_id,
      h.materia_id,
      m.nome AS materia_nome,
      h.horario_id,
      h.dia_semana,
      EXISTS (
        SELECT 1
        FROM public.registros_ponto r
        WHERE r.professor_id = h.professor_id
          AND r.data = p_data
          AND h.horario_id = ANY(r.horarios)
          AND COALESCE(r.status_aprovacao, '') <> 'rejeitado'
      ) AS ja_existe
    FROM public.horarios_aula h
    JOIN public.professores p
      ON p.id = h.professor_id
     AND p.status = 'ativo'
    JOIN public.turmas t
      ON t.id = h.turma_id
    LEFT JOIN public.materias m
      ON m.id = h.materia_id
    WHERE h.dia_semana = v_dow
      AND (
        p_scope_type = 'instituicao'
        OR (p_scope_type = 'curso' AND t.curso_id = p_scope_id::text)
        OR (p_scope_type = 'turma' AND t.id = p_scope_id)
        OR (p_scope_type = 'professor' AND h.professor_id = p_scope_id)
      )
    ORDER BY p.nome, h.horario_id;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.professores_nomes()
 RETURNS TABLE(id uuid, nome text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
SELECT p.id, p.nome FROM public.professores p
WHERE coalesce(p.status, 'ativo') = 'ativo'
AND (public.current_aluno_id() IS NOT NULL OR public.is_equipe())
ORDER BY p.nome;
$function$
;

CREATE OR REPLACE FUNCTION public.protocolo_abrir(p_id uuid, p_tipo text, p_dados jsonb, p_anexos jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_aluno public.alunos;
v_tipo public.protocolo_tipos;
v_p public.protocolos;
v_campo jsonb;
v_def jsonb;
v_item jsonb;
v_cont jsonb;
v_ano text := to_char(now() AT TIME ZONE 'America/Fortaleza', 'YYYY');
v_numero text;
v_prazo jsonb;
v_data_ref date;
v_tramite uuid;
v_etapa jsonb;
BEGIN
SELECT * INTO v_aluno FROM public.alunos WHERE user_id = auth.uid() AND auth.uid() IS NOT NULL;
IF v_aluno.id IS NULL THEN
RAISE EXCEPTION 'Somente alunos com conta vinculada podem abrir protocolos' USING ERRCODE = '42501';
END IF;
IF v_aluno.situacao <> 'ativo' THEN
RAISE EXCEPTION 'Matrícula não está ativa. Procure a secretaria.' USING ERRCODE = '42501';
END IF;
SELECT * INTO v_tipo FROM public.protocolo_tipos WHERE id = p_tipo AND ativo;
IF v_tipo.id IS NULL THEN
RAISE EXCEPTION 'Tipo de protocolo indisponível' USING ERRCODE = '22023';
END IF;
IF p_id IS NULL OR EXISTS (SELECT 1 FROM public.protocolos WHERE id = p_id) THEN
RAISE EXCEPTION 'Identificador inválido' USING ERRCODE = '22023';
END IF;
p_dados := coalesce(p_dados, '{}');
FOR v_campo IN SELECT * FROM jsonb_array_elements(v_tipo.campos) LOOP
IF coalesce((v_campo->>'obrigatorio')::boolean, false) AND public._valor_vazio(p_dados->(v_campo->>'id')) THEN
RAISE EXCEPTION 'Campo obrigatório: %', v_campo->>'rotulo' USING ERRCODE = '22023';
END IF;
END LOOP;
IF p_tipo = 'atividades_complementares' THEN
FOR v_item IN SELECT * FROM jsonb_array_elements(coalesce(p_dados->'itens', '[]')) LOOP
IF public._valor_vazio(v_item->'descricao') OR coalesce((v_item->>'horas_declaradas')::numeric, 0) <= 0
OR public._valor_vazio(v_item->'anexo_path') THEN
RAISE EXCEPTION 'Cada atividade precisa de descrição, carga horária e certificado' USING ERRCODE = '22023';
END IF;
END LOOP;
END IF;
IF p_tipo = 'segunda_chamada' AND NOT public._valor_vazio(p_dados->'data_avaliacao')
AND (p_dados->>'data_avaliacao')::date > public._hoje() THEN
RAISE EXCEPTION 'A data da avaliação perdida não pode ser futura' USING ERRCODE = '22023';
END IF;
IF p_tipo = 'abono_faltas' AND (p_dados->>'data_fim')::date < (p_dados->>'data_inicio')::date THEN
RAISE EXCEPTION 'A data final deve ser igual ou posterior à inicial' USING ERRCODE = '22023';
END IF;
IF NOT public._valor_vazio(p_dados->'materia_id') AND NOT EXISTS (
SELECT 1 FROM public.turma_materias WHERE turma_id = v_aluno.turma_id AND materia_id::text = p_dados->>'materia_id') THEN
RAISE EXCEPTION 'Disciplina não pertence à sua turma' USING ERRCODE = '22023';
END IF;
p_dados := p_dados || jsonb_strip_nulls(jsonb_build_object(
'materia_nome', (SELECT nome FROM public.materias WHERE id::text = p_dados->>'materia_id'),
'professor_nome', (SELECT nome FROM public.professores WHERE id::text = p_dados->>'professor_id'),
'orientador_nome', (SELECT nome FROM public.professores WHERE id::text = p_dados->>'orientador_id'),
'disciplinas_nomes', (SELECT jsonb_agg(m.nome ORDER BY m.nome) FROM public.materias m
WHERE jsonb_typeof(p_dados->'disciplinas') = 'array'
AND m.id::text IN (SELECT jsonb_array_elements_text(p_dados->'disciplinas')))));
PERFORM pg_advisory_xact_lock(hashtext('protocolo_numero_' || v_ano));
SELECT v_ano || '.' || lpad((coalesce(max(split_part(numero, '.', 2)::int), 0) + 1)::text, 6, '0')
INTO v_numero FROM public.protocolos WHERE numero LIKE v_ano || '.%';
v_etapa := v_tipo.etapas->0;
v_prazo := v_tipo.prazo_regimental;
IF v_prazo IS NOT NULL AND NOT public._valor_vazio(p_dados->(v_prazo->>'campo')) THEN
v_data_ref := (p_dados->>(v_prazo->>'campo'))::date;
END IF;
INSERT INTO public.protocolos (id, numero, tipo_id, aluno_id, curso_id, turma_id, dados, status, etapa_atual, setor_atual,
fora_do_prazo, prazo_resposta_em)
VALUES (p_id, v_numero, v_tipo.id, v_aluno.id, v_aluno.curso_id, v_aluno.turma_id, p_dados, 'aberto', 1, v_etapa->>'setor',
v_data_ref IS NOT NULL AND public._hoje() > public.dias_uteis_apos(v_data_ref, (v_prazo->>'dias_uteis')::int),
public.dias_uteis_apos(public._hoje(), v_tipo.prazo_resposta_dias_uteis))
RETURNING * INTO v_p;
INSERT INTO public.protocolo_tramites (protocolo_id, etapa, setor_id, acao, parecer, visivel_aluno, user_id)
VALUES (v_p.id, 0, NULL, 'abertura', 'Protocolo aberto pelo aluno.', true, auth.uid())
RETURNING id INTO v_tramite;
v_cont := public._protocolo_gravar_anexos(v_p, v_tipo, p_anexos, v_tramite, false);
FOR v_def IN SELECT * FROM jsonb_array_elements(v_tipo.anexos) LOOP
IF coalesce((v_def->>'obrigatorio')::boolean, false) AND coalesce((v_cont->>(v_def->>'id'))::int, 0) = 0 THEN
RAISE EXCEPTION 'Anexo obrigatório: %', v_def->>'rotulo' USING ERRCODE = '22023';
END IF;
IF NOT coalesce((v_def->>'multiplo')::boolean, false) AND coalesce((v_cont->>(v_def->>'id'))::int, 0) > 1 THEN
RAISE EXCEPTION 'Envie apenas um arquivo em: %', v_def->>'rotulo' USING ERRCODE = '22023';
END IF;
END LOOP;
IF p_tipo = 'atividades_complementares' AND EXISTS (
SELECT 1 FROM jsonb_array_elements(p_dados->'itens') i
WHERE NOT EXISTS (SELECT 1 FROM public.protocolo_anexos a WHERE a.protocolo_id = v_p.id AND a.storage_path = i->>'anexo_path')) THEN
RAISE EXCEPTION 'Certificado de uma atividade não foi enviado' USING ERRCODE = '22023';
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, new_data)
VALUES (auth.uid(), 'abrir', 'protocolos', v_p.id::text, to_jsonb(v_p));
PERFORM public._notificar_setor(v_p, 'Novo protocolo ' || v_numero, v_tipo.nome || ' — ' || v_aluno.nome);
PERFORM public._documento_criar('comprovante_protocolo', v_p.id, '{}'::jsonb);
RETURN jsonb_build_object('id', v_p.id, 'numero', v_numero, 'fora_do_prazo', v_p.fora_do_prazo);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.protocolo_cancelar(p_id uuid, p_motivo text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_p public.protocolos;
BEGIN
SELECT * INTO v_p FROM public.protocolos WHERE id = p_id FOR UPDATE;
IF v_p.id IS NULL OR v_p.aluno_id IS DISTINCT FROM public.current_aluno_id() THEN
RAISE EXCEPTION 'Protocolo não encontrado' USING ERRCODE = '42501';
END IF;
IF v_p.status <> 'aberto' THEN
RAISE EXCEPTION 'Só é possível cancelar antes do início da análise' USING ERRCODE = '22023';
END IF;
UPDATE public.protocolos SET status = 'cancelado', cancelado_em = now(), updated_at = now() WHERE id = p_id;
INSERT INTO public.protocolo_tramites (protocolo_id, etapa, setor_id, acao, parecer, visivel_aluno, user_id)
VALUES (p_id, v_p.etapa_atual, v_p.setor_atual, 'cancelamento', nullif(trim(p_motivo), ''), true, auth.uid());
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, old_data)
VALUES (auth.uid(), 'cancelar', 'protocolos', p_id::text, to_jsonb(v_p));
RETURN jsonb_build_object('status', 'cancelado');
END;
$function$
;

CREATE OR REPLACE FUNCTION public.protocolo_detalhe(p_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_p public.protocolos;
v_eh_aluno boolean;
v_sensivel boolean;
BEGIN
SELECT * INTO v_p FROM public.protocolos WHERE id = p_id;
IF v_p.id IS NULL OR NOT public._protocolo_pode_ver(v_p) THEN
RAISE EXCEPTION 'Protocolo não encontrado' USING ERRCODE = '42501';
END IF;
v_eh_aluno := v_p.aluno_id = public.current_aluno_id();
v_sensivel := public._protocolo_pode_ver_sensivel(v_p);
RETURN jsonb_build_object(
'protocolo', to_jsonb(v_p),
'tipo', (SELECT to_jsonb(t) FROM public.protocolo_tipos t WHERE t.id = v_p.tipo_id),
'aluno', (SELECT jsonb_build_object('id', a.id, 'nome', a.nome, 'matricula', a.matricula, 'curso_id', a.curso_id,
'turma', (SELECT nome FROM public.turmas WHERE id = a.turma_id),
'email', a.email, 'telefone', a.telefone)
FROM public.alunos a WHERE a.id = v_p.aluno_id),
'setor_nome', (SELECT nome FROM public.setores WHERE id = v_p.setor_atual),
'tramites', coalesce((
SELECT jsonb_agg(jsonb_build_object(
'id', t.id, 'etapa', t.etapa, 'setor_id', t.setor_id, 'setor_nome', s.nome, 'acao', t.acao,
'parecer', t.parecer, 'dados', t.dados, 'visivel_aluno', t.visivel_aluno, 'created_at', t.created_at,
'autor', CASE WHEN v_eh_aluno AND t.user_id IS DISTINCT FROM auth.uid() THEN NULL ELSE public._nome_usuario(t.user_id) END)
ORDER BY t.created_at)
FROM public.protocolo_tramites t LEFT JOIN public.setores s ON s.id = t.setor_id
WHERE t.protocolo_id = v_p.id AND (NOT v_eh_aluno OR t.visivel_aluno)), '[]'::jsonb),
'anexos', coalesce((
SELECT jsonb_agg(jsonb_build_object('id', x.id, 'tramite_id', x.tramite_id, 'tipo_anexo', x.tipo_anexo,
'nome_arquivo', x.nome_arquivo, 'storage_path', x.storage_path, 'mime', x.mime, 'tamanho', x.tamanho,
'sensivel', x.sensivel, 'created_at', x.created_at) ORDER BY x.created_at)
FROM public.protocolo_anexos x
WHERE x.protocolo_id = v_p.id AND (NOT x.sensivel OR v_sensivel)), '[]'::jsonb),
'anexos_ocultos', (SELECT count(*) FROM public.protocolo_anexos x WHERE x.protocolo_id = v_p.id AND x.sensivel AND NOT v_sensivel),
'documentos', coalesce((
SELECT jsonb_agg(jsonb_build_object('id', d.id, 'codigo', d.codigo, 'titulo', d.titulo, 'status', d.status,
'storage_path', d.storage_path, 'emitido_em', d.emitido_em) ORDER BY d.emitido_em)
FROM public.documentos d WHERE d.protocolo_id = v_p.id AND d.status <> 'cancelado'), '[]'::jsonb),
'eh_aluno', v_eh_aluno,
'pode_atuar', NOT v_eh_aluno AND v_p.status IN ('aberto','em_analise') AND public.pode_atuar_setor(v_p.setor_atual, v_p.curso_id),
'pode_comentar', NOT v_eh_aluno AND public.pode_atuar_setor(v_p.setor_atual, v_p.curso_id)
);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.protocolo_responder_pendencia(p_id uuid, p_texto text, p_anexos jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_p public.protocolos;
v_tipo public.protocolo_tipos;
v_tramite uuid;
BEGIN
SELECT * INTO v_p FROM public.protocolos WHERE id = p_id FOR UPDATE;
IF v_p.id IS NULL OR v_p.aluno_id IS DISTINCT FROM public.current_aluno_id() THEN
RAISE EXCEPTION 'Protocolo não encontrado' USING ERRCODE = '42501';
END IF;
IF v_p.status <> 'aguardando_aluno' THEN
RAISE EXCEPTION 'Este protocolo não está aguardando resposta' USING ERRCODE = '22023';
END IF;
IF coalesce(trim(p_texto), '') = '' AND jsonb_array_length(coalesce(p_anexos, '[]')) = 0 THEN
RAISE EXCEPTION 'Escreva uma resposta ou envie um anexo' USING ERRCODE = '22023';
END IF;
SELECT * INTO v_tipo FROM public.protocolo_tipos WHERE id = v_p.tipo_id;
INSERT INTO public.protocolo_tramites (protocolo_id, etapa, setor_id, acao, parecer, visivel_aluno, user_id)
VALUES (v_p.id, v_p.etapa_atual, v_p.setor_atual, 'resposta_aluno', nullif(trim(p_texto), ''), true, auth.uid())
RETURNING id INTO v_tramite;
PERFORM public._protocolo_gravar_anexos(v_p, v_tipo, p_anexos, v_tramite, true);
UPDATE public.protocolos SET status = 'em_analise', updated_at = now() WHERE id = v_p.id RETURNING * INTO v_p;
PERFORM public._notificar_setor(v_p, 'Pendência respondida — ' || v_p.numero, 'O aluno respondeu à solicitação de complementação.');
RETURN jsonb_build_object('status', v_p.status);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.protocolo_tramitar(p_id uuid, p_acao text, p_parecer text, p_dados jsonb, p_setor_destino text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
v_p public.protocolos;
v_old public.protocolos;
v_tipo public.protocolo_tipos;
v_aluno public.alunos;
v_etapa jsonb;
v_prox jsonb;
v_regra text;
v_campo jsonb;
v_item jsonb;
v_orig jsonb;
v_cat public.ac_categorias;
v_usado numeric;
v_horas numeric;
v_fim text;
v_msg text;
v_doc text;
BEGIN
p_dados := coalesce(p_dados, '{}');
SELECT * INTO v_p FROM public.protocolos WHERE id = p_id FOR UPDATE;
IF v_p.id IS NULL THEN
RAISE EXCEPTION 'Protocolo não encontrado' USING ERRCODE = '42501';
END IF;
v_old := v_p;
IF NOT public.pode_atuar_setor(v_p.setor_atual, v_p.curso_id) THEN
RAISE EXCEPTION 'Você não pode tramitar protocolos deste setor' USING ERRCODE = '42501';
END IF;
SELECT * INTO v_tipo FROM public.protocolo_tipos WHERE id = v_p.tipo_id;
SELECT * INTO v_aluno FROM public.alunos WHERE id = v_p.aluno_id;
v_etapa := v_tipo.etapas->(v_p.etapa_atual - 1);
IF p_acao = 'comentar' THEN
IF coalesce(trim(p_parecer), '') = '' THEN
RAISE EXCEPTION 'Escreva o comentário' USING ERRCODE = '22023';
END IF;
INSERT INTO public.protocolo_tramites (protocolo_id, etapa, setor_id, acao, parecer, visivel_aluno, user_id)
VALUES (v_p.id, v_p.etapa_atual, v_p.setor_atual, 'comentar', trim(p_parecer),
coalesce((p_dados->>'visivel_aluno')::boolean, false), auth.uid());
IF coalesce((p_dados->>'visivel_aluno')::boolean, false) THEN
PERFORM public._notificar_aluno(v_p, 'Novo comentário no protocolo ' || v_p.numero, trim(p_parecer));
END IF;
RETURN jsonb_build_object('status', v_p.status);
END IF;
IF v_p.status NOT IN ('aberto','em_analise') THEN
RAISE EXCEPTION 'Protocolo não está em análise (situação: %)', v_p.status USING ERRCODE = '22023';
END IF;
IF v_etapa IS NULL OR NOT (v_etapa->'acoes' ? p_acao) THEN
RAISE EXCEPTION 'Ação não permitida nesta etapa' USING ERRCODE = '22023';
END IF;
IF p_acao IN ('indeferir','solicitar_complementacao') AND coalesce(trim(p_parecer), '') = '' THEN
RAISE EXCEPTION 'O parecer é obrigatório para esta ação' USING ERRCODE = '22023';
END IF;
FOR v_campo IN SELECT * FROM jsonb_array_elements(coalesce(v_etapa->'campos_acao', '[]')) LOOP
IF v_campo->>'acao' = p_acao AND coalesce((v_campo->>'obrigatorio')::boolean, false)
AND public._valor_vazio(p_dados->(v_campo->>'id')) THEN
RAISE EXCEPTION 'Campo obrigatório: %', v_campo->>'rotulo' USING ERRCODE = '22023';
END IF;
END LOOP;
INSERT INTO public.protocolo_tramites (protocolo_id, etapa, setor_id, acao, parecer, dados, visivel_aluno, user_id)
VALUES (v_p.id, v_p.etapa_atual, v_p.setor_atual, p_acao, nullif(trim(p_parecer), ''), p_dados, true, auth.uid());
IF p_acao = 'solicitar_complementacao' THEN
UPDATE public.protocolos SET status = 'aguardando_aluno',
prazo_resposta_em = public.dias_uteis_apos(public._hoje(), v_tipo.prazo_resposta_dias_uteis), updated_at = now()
WHERE id = v_p.id RETURNING * INTO v_p;
PERFORM public._notificar_aluno(v_p, 'Complementação solicitada — ' || v_p.numero, trim(p_parecer));
ELSIF p_acao = 'indeferir' THEN
v_fim := 'indeferido';
ELSIF p_acao = 'encaminhar' THEN
IF p_setor_destino IS NULL OR p_setor_destino = v_p.setor_atual
OR NOT EXISTS (SELECT 1 FROM public.setores WHERE id = p_setor_destino AND ativo) THEN
RAISE EXCEPTION 'Escolha um setor de destino válido' USING ERRCODE = '22023';
END IF;
UPDATE public.protocolos SET etapa_atual = LEAST(etapa_atual + 1, jsonb_array_length(v_tipo.etapas)),
setor_atual = p_setor_destino, status = 'em_analise', updated_at = now()
WHERE id = v_p.id RETURNING * INTO v_p;
PERFORM public._notificar_setor(v_p, 'Protocolo encaminhado — ' || v_p.numero, v_tipo.nome || ' — ' || v_aluno.nome);
PERFORM public._notificar_aluno(v_p, 'Protocolo ' || v_p.numero || ' encaminhado',
'Seu protocolo foi encaminhado para ' || (SELECT nome FROM public.setores WHERE id = p_setor_destino) || '.');
ELSE
v_regra := coalesce(v_etapa->>CASE WHEN p_acao = 'concluir' THEN 'ao_concluir' ELSE 'ao_deferir' END, 'encerrar');
IF v_tipo.id = 'tcc_final' AND p_dados ? 'nota_homologada' THEN
v_p.dados := v_p.dados || jsonb_build_object('nota_homologada', (p_dados->>'nota_homologada')::numeric);
END IF;
IF v_tipo.id = 'segunda_chamada' AND p_acao = 'concluir' THEN
v_p.dados := v_p.dados || jsonb_build_object('agendamento', p_dados);
END IF;
IF v_tipo.id = 'atividades_complementares' THEN
IF jsonb_array_length(coalesce(p_dados->'itens', '[]')) <> jsonb_array_length(coalesce(v_p.dados->'itens', '[]')) THEN
RAISE EXCEPTION 'Avalie todas as atividades' USING ERRCODE = '22023';
END IF;
IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(p_dados->'itens') i
WHERE coalesce((i->>'autentico')::boolean, false) AND coalesce((i->>'horas_deferidas')::numeric, 0) > 0) THEN
RAISE EXCEPTION 'Nenhuma hora foi deferida. Para recusar todas as atividades, use Indeferir.' USING ERRCODE = '22023';
END IF;
FOR v_item IN SELECT * FROM jsonb_array_elements(p_dados->'itens') LOOP
v_orig := v_p.dados->'itens'->((v_item->>'indice')::int);
v_horas := coalesce((v_item->>'horas_deferidas')::numeric, 0);
IF v_orig IS NULL THEN
RAISE EXCEPTION 'Atividade inexistente' USING ERRCODE = '22023';
END IF;
CONTINUE WHEN NOT coalesce((v_item->>'autentico')::boolean, false) OR v_horas <= 0;
IF v_horas > (v_orig->>'horas_declaradas')::numeric THEN
RAISE EXCEPTION 'Horas deferidas acima das declaradas em "%"', v_orig->>'descricao' USING ERRCODE = '22023';
END IF;
SELECT * INTO v_cat FROM public.ac_categorias WHERE id = v_item->>'categoria_id' AND ativo;
IF v_cat.id IS NULL THEN
RAISE EXCEPTION 'Escolha a categoria de "%"', v_orig->>'descricao' USING ERRCODE = '22023';
END IF;
SELECT coalesce(sum(horas_deferidas), 0) INTO v_usado FROM public.aluno_horas_complementares
WHERE aluno_id = v_p.aluno_id AND categoria_id = v_cat.id;
IF v_usado + v_horas > v_cat.limite_horas THEN
RAISE EXCEPTION 'Limite da categoria "%" excedido: restam % h', v_cat.nome, greatest(v_cat.limite_horas - v_usado, 0) USING ERRCODE = '22023';
END IF;
INSERT INTO public.aluno_horas_complementares (aluno_id, protocolo_id, categoria_id, descricao, emissor, data_atividade, horas_declaradas, horas_deferidas)
VALUES (v_p.aluno_id, v_p.id, v_cat.id, v_orig->>'descricao', v_orig->>'emissor',
nullif(v_orig->>'data', '')::date, (v_orig->>'horas_declaradas')::numeric, v_horas);
END LOOP;
END IF;
v_prox := v_tipo.etapas->(v_p.etapa_atual);
IF v_regra = 'proxima' AND v_prox IS NOT NULL AND v_prox->>'setor' <> '*' THEN
UPDATE public.protocolos SET etapa_atual = etapa_atual + 1, setor_atual = v_prox->>'setor',
status = 'em_analise', dados = v_p.dados, updated_at = now()
WHERE id = v_p.id RETURNING * INTO v_p;
PERFORM public._notificar_setor(v_p, 'Protocolo para sua etapa — ' || v_p.numero, v_tipo.nome || ' — ' || v_aluno.nome);
PERFORM public._notificar_aluno(v_p, 'Protocolo ' || v_p.numero || ' avançou', 'Etapa atual: ' || coalesce(v_prox->>'nome', v_prox->>'setor') || '.');
ELSE
v_fim := 'deferido';
END IF;
END IF;
IF v_fim IS NOT NULL THEN
UPDATE public.protocolos SET status = CASE WHEN v_fim = 'deferido' THEN 'concluido' ELSE 'indeferido' END,
decisao = v_fim, parecer_final = nullif(trim(p_parecer), ''), concluido_em = now(),
dados = v_p.dados, updated_at = now()
WHERE id = v_p.id RETURNING * INTO v_p;
IF v_fim = 'deferido' THEN
IF v_tipo.id = 'tcc_projeto' THEN
INSERT INTO public.aluno_tcc (aluno_id, titulo, orientador_id, situacao, protocolo_projeto_id)
VALUES (v_p.aluno_id, v_p.dados->>'titulo', nullif(v_p.dados->>'orientador_id', '')::uuid, 'projeto_aceito', v_p.id)
ON CONFLICT (aluno_id) DO UPDATE SET titulo = EXCLUDED.titulo, orientador_id = EXCLUDED.orientador_id,
situacao = 'projeto_aceito', protocolo_projeto_id = EXCLUDED.protocolo_projeto_id, updated_at = now();
ELSIF v_tipo.id = 'tcc_final' THEN
INSERT INTO public.aluno_tcc (aluno_id, titulo, orientador_id, situacao, nota_final, protocolo_final_id, homologado_em)
VALUES (v_p.aluno_id, v_p.dados->>'titulo_final', nullif(v_p.dados->>'orientador_id', '')::uuid, 'concluido',
(v_p.dados->>'nota_homologada')::numeric, v_p.id, now())
ON CONFLICT (aluno_id) DO UPDATE SET titulo = EXCLUDED.titulo, orientador_id = EXCLUDED.orientador_id,
situacao = 'concluido', nota_final = EXCLUDED.nota_final, protocolo_final_id = EXCLUDED.protocolo_final_id,
homologado_em = now(), updated_at = now();
ELSIF v_tipo.id = 'segunda_chamada' THEN
INSERT INTO public.notificacoes (destino_role, professor_id, tipo, titulo, mensagem)
SELECT 'professor', pr.id, 'segunda_chamada', 'Segunda chamada agendada',
v_aluno.nome || ' (' || v_aluno.matricula || ') — ' || coalesce(m.nome, 'disciplina') || ': '
|| to_char((v_p.dados#>>'{agendamento,data_prova}')::date, 'DD/MM/YYYY') || ' às '
|| coalesce(v_p.dados#>>'{agendamento,horario}', '') || ', ' || coalesce(v_p.dados#>>'{agendamento,local}', '') || '.'
FROM public.professores pr
LEFT JOIN public.materias m ON m.id = nullif(v_p.dados->>'materia_id', '')::uuid
WHERE pr.id = nullif(v_p.dados->>'professor_id', '')::uuid;
ELSIF v_tipo.id = 'abono_faltas' THEN
INSERT INTO public.notificacoes (destino_role, professor_id, tipo, titulo, mensagem)
SELECT DISTINCT 'professor', h.professor_id, 'abono_faltas', 'Falta abonada',
v_aluno.nome || ' (' || v_aluno.matricula || ') teve falta abonada de '
|| to_char((v_p.dados->>'data_inicio')::date, 'DD/MM/YYYY') || ' a '
|| to_char((v_p.dados->>'data_fim')::date, 'DD/MM/YYYY')
|| '. Registre o abono ou combine a compensação das atividades.'
FROM public.horarios_aula h
WHERE h.turma_id = v_p.turma_id
AND h.materia_id::text IN (SELECT jsonb_array_elements_text(coalesce(v_p.dados->'disciplinas', '[]')));
END IF;
END IF;
v_msg := CASE WHEN v_fim = 'deferido' THEN 'Seu protocolo foi deferido.' ELSE 'Seu protocolo foi indeferido.' END
|| coalesce(' Parecer: ' || nullif(trim(p_parecer), ''), '');
PERFORM public._notificar_aluno(v_p, 'Protocolo ' || v_p.numero || ' ' || v_fim, v_msg);
v_doc := CASE WHEN v_fim = 'deferido' THEN coalesce(v_tipo.gera_documento, 'parecer_protocolo') ELSE 'parecer_protocolo' END;
PERFORM public._documento_criar(v_doc, v_p.id, '{}'::jsonb);
END IF;
INSERT INTO public.academico_audit_logs (user_id, acao, entidade, entidade_id, old_data, new_data)
VALUES (auth.uid(), p_acao, 'protocolos', v_p.id::text, to_jsonb(v_old), to_jsonb(v_p));
RETURN jsonb_build_object('status', v_p.status, 'etapa_atual', v_p.etapa_atual, 'setor_atual', v_p.setor_atual);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.protocolos_fila(p_filtros jsonb DEFAULT '{}'::jsonb)
 RETURNS TABLE(id uuid, numero text, tipo_id text, tipo_nome text, aluno_nome text, matricula text, curso_id text, status text, etapa_atual integer, setor_atual text, fora_do_prazo boolean, prazo_resposta_em date, aberto_em timestamp with time zone, updated_at timestamp with time zone, minha_etapa boolean)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.is_equipe() THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
RETURN QUERY
SELECT p.id, p.numero, p.tipo_id, t.nome, a.nome, a.matricula, p.curso_id, p.status, p.etapa_atual, p.setor_atual,
p.fora_do_prazo, p.prazo_resposta_em, p.aberto_em, p.updated_at,
(p.status IN ('aberto','em_analise') AND public.pode_atuar_setor(p.setor_atual, p.curso_id))
FROM public.protocolos p
JOIN public.protocolo_tipos t ON t.id = p.tipo_id
JOIN public.alunos a ON a.id = p.aluno_id
WHERE public._protocolo_pode_ver(p)
AND (coalesce(p_filtros->>'tipo_id', '') = '' OR p.tipo_id = p_filtros->>'tipo_id')
AND (coalesce(p_filtros->>'curso_id', '') = '' OR p.curso_id = p_filtros->>'curso_id')
ORDER BY p.aberto_em DESC;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.prova_listar_professor(p_prof_id uuid, p_pin text)
 RETURNS TABLE(id uuid, titulo text, materia_id uuid, materia_nome text, turma_id uuid, turma_nome text, data_prova date, status text, checklist_resultado jsonb, created_at timestamp with time zone, gerada boolean)
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  RETURN QUERY
    SELECT p.id, p.titulo, p.materia_id, m.nome, p.turma_id, t.nome,
           p.data_prova, p.status, p.checklist_resultado, p.created_at,
           EXISTS(SELECT 1 FROM public.prova_geracoes g WHERE g.prova_id = p.id) AS gerada
    FROM public.provas p
    JOIN public.materias m ON m.id = p.materia_id
    JOIN public.turmas t ON t.id = p.turma_id
    WHERE p.professor_id = p_prof_id
    ORDER BY p.created_at DESC;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.push_subscribe_professor(p_prof_id uuid, p_pin text, p_endpoint text, p_p256dh text, p_auth text, p_user_agent text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_id uuid;
BEGIN
  PERFORM public._prof_validate(p_prof_id, p_pin);
  IF p_endpoint IS NULL OR length(trim(p_endpoint)) < 10 THEN
    RAISE EXCEPTION 'endpoint inválido';
  END IF;
  IF p_p256dh IS NULL OR p_auth IS NULL THEN
    RAISE EXCEPTION 'chaves push obrigatórias';
  END IF;

  INSERT INTO public.push_subscriptions(endpoint, p256dh, auth, professor_id, user_id, role, user_agent)
  VALUES (p_endpoint, p_p256dh, p_auth, p_prof_id, NULL, 'professor', p_user_agent)
  ON CONFLICT (endpoint) DO UPDATE SET
    p256dh = EXCLUDED.p256dh,
    auth = EXCLUDED.auth,
    professor_id = EXCLUDED.professor_id,
    user_id = NULL,
    role = 'professor',
    user_agent = EXCLUDED.user_agent
  RETURNING id INTO v_id;

  RETURN jsonb_build_object('ok', true, 'id', v_id);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.recalcular_ajustes_pagamento(p_minutos_pagamento integer DEFAULT 60)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_user uuid := auth.uid();
  v_minutos int := GREATEST(COALESCE(p_minutos_pagamento, 60), 1);
  v_atualizados int;
BEGIN
  IF NOT public.has_role(v_user,'admin') THEN
    RAISE EXCEPTION 'sem permissão';
  END IF;

  UPDATE public.registros_ponto r
  SET quantidade_horarios = GREATEST(COALESCE(r.quantidade_horarios, array_length(r.horarios, 1), 1), 1),
      carga_horaria = GREATEST(COALESCE(r.quantidade_horarios, array_length(r.horarios, 1), 1), 1) * v_minutos,
      valor_total = ROUND(GREATEST(COALESCE(r.quantidade_horarios, array_length(r.horarios, 1), 1), 1) * COALESCE(p.valor_hora_aula, 0), 2),
      updated_at = now()
  FROM public.professores p
  WHERE p.id = r.professor_id
    AND r.tipo_registro IN ('feriado_remunerado','ponto_facultativo','hora_aula_extra','ajuste_retroativo')
    AND r.status_aprovacao <> 'rejeitado';

  GET DIAGNOSTICS v_atualizados = ROW_COUNT;

  INSERT INTO public.payroll_adjustment_audit_logs(user_id, action, entity_type, description, new_data)
  VALUES (v_user, 'recalcular_ajustes_pagamento', 'registros_ponto',
          'Recalculo administrativo dos ajustes de pagamento',
          jsonb_build_object('atualizados', v_atualizados, 'minutos_pagamento', v_minutos));

  RETURN jsonb_build_object('ok', true, 'atualizados', v_atualizados);
END;
$function$
;

CREATE OR REPLACE FUNCTION public.setores_sem_responsavel()
 RETURNS TABLE(setor_id text, setor_nome text, curso_id text, curso_nome text, protocolos_parados bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
IF NOT public.has_role(auth.uid(), 'admin') THEN
RAISE EXCEPTION 'Acesso negado' USING ERRCODE = '42501';
END IF;
RETURN QUERY
WITH cursos AS (
SELECT c->>'id' AS id FROM public.app_settings s, jsonb_array_elements(s.data->'cursos') c
), alvo AS (
SELECT s.id AS setor, s.nome, cu.id AS curso
FROM public.setores s CROSS JOIN cursos cu
WHERE s.ativo AND s.id IN ('coordenacao','comissao_tcc')
UNION ALL
SELECT s.id, s.nome, NULL FROM public.setores s WHERE s.ativo AND s.id NOT IN ('coordenacao','comissao_tcc')
)
SELECT a.setor, a.nome, a.curso, CASE WHEN a.curso IS NULL THEN NULL ELSE public._curso_nome(a.curso) END,
(SELECT count(*) FROM public.protocolos p
WHERE p.setor_atual = a.setor AND p.status IN ('aberto','em_analise')
AND (a.curso IS NULL OR p.curso_id = a.curso))
FROM alvo a
WHERE NOT EXISTS (SELECT 1 FROM public.setor_membros m
WHERE m.setor_id = a.setor AND (a.curso IS NULL OR m.curso_id IS NULL OR m.curso_id = a.curso))
AND NOT (a.setor IN ('coordenacao','comissao_tcc') AND EXISTS (
SELECT 1 FROM public.coordenadores c JOIN public.professores pr ON pr.id = c.professor_id
WHERE pr.user_id IS NOT NULL AND a.curso = ANY(c.cursos)))
AND NOT (a.setor = 'secretaria' AND EXISTS (SELECT 1 FROM public.user_roles r WHERE r.role = 'secretaria'))
ORDER BY a.nome, a.curso;
END;
$function$
;

CREATE OR REPLACE FUNCTION public.update_updated_at_column()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$function$
;

-- =====================================================================
-- Chaves e restrições
-- =====================================================================
ALTER TABLE ONLY public.ac_categorias ADD CONSTRAINT ac_categorias_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.academic_day_overrides ADD CONSTRAINT academic_day_overrides_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.academico_audit_logs ADD CONSTRAINT academico_audit_logs_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.acesso_tentativas ADD CONSTRAINT acesso_tentativas_pkey PRIMARY KEY (chave);
ALTER TABLE ONLY public.ajustes_folha_administrativo ADD CONSTRAINT ajustes_folha_administrativo_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.aluno_horas_complementares ADD CONSTRAINT aluno_horas_complementares_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.aluno_qr ADD CONSTRAINT aluno_qr_pkey PRIMARY KEY (aluno_id);
ALTER TABLE ONLY public.aluno_tcc ADD CONSTRAINT aluno_tcc_pkey PRIMARY KEY (aluno_id);
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.app_settings ADD CONSTRAINT app_settings_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.calendario_academico ADD CONSTRAINT calendario_academico_pkey PRIMARY KEY (data);
ALTER TABLE ONLY public.conecta_login_falhas ADD CONSTRAINT conecta_login_falhas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.coordenadores ADD CONSTRAINT coordenadores_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.documento_assinaturas ADD CONSTRAINT documento_assinaturas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.documento_consultas ADD CONSTRAINT documento_consultas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.documento_modelos ADD CONSTRAINT documento_modelos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.documentos ADD CONSTRAINT documentos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.email_config ADD CONSTRAINT email_config_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.email_fila ADD CONSTRAINT email_fila_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.escalas_administrativas ADD CONSTRAINT escalas_administrativas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.folha_administrativo_apoio ADD CONSTRAINT folha_administrativo_apoio_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.funcionarios_administrativos ADD CONSTRAINT funcionarios_administrativos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.funcoes_administrativas ADD CONSTRAINT funcoes_administrativas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.generated_class_records ADD CONSTRAINT generated_class_records_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.materia_juncoes ADD CONSTRAINT materia_juncoes_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.materias ADD CONSTRAINT materias_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.notificacoes ADD CONSTRAINT notificacoes_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.pagamento_config ADD CONSTRAINT pagamento_config_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.payroll_adjustment_audit_logs ADD CONSTRAINT payroll_adjustment_audit_logs_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.permutas ADD CONSTRAINT permutas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.professor_materias ADD CONSTRAINT professor_materias_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.professores ADD CONSTRAINT professores_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.protocolo_anexos ADD CONSTRAINT protocolo_anexos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.protocolo_tipos ADD CONSTRAINT protocolo_tipos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.protocolo_tramites ADD CONSTRAINT protocolo_tramites_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.prova_geracao_arquivos ADD CONSTRAINT prova_geracao_arquivos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.prova_geracoes ADD CONSTRAINT prova_geracoes_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.prova_modelos ADD CONSTRAINT prova_modelos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.provas ADD CONSTRAINT provas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.provas_audit_logs ADD CONSTRAINT provas_audit_logs_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.push_subscriptions ADD CONSTRAINT push_subscriptions_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.registros_ponto ADD CONSTRAINT registros_ponto_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.registros_ponto_administrativo ADD CONSTRAINT registros_ponto_administrativo_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.setor_membros ADD CONSTRAINT setor_membros_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.setores ADD CONSTRAINT setores_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.turma_alunos ADD CONSTRAINT turma_alunos_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.turma_juncoes ADD CONSTRAINT turma_juncoes_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.turma_materias ADD CONSTRAINT turma_materias_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.turmas ADD CONSTRAINT turmas_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.user_roles ADD CONSTRAINT user_roles_pkey PRIMARY KEY (id);
ALTER TABLE ONLY public.usuario_preferencias ADD CONSTRAINT usuario_preferencias_pkey PRIMARY KEY (user_id);
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_cpf_key UNIQUE (cpf);
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_matricula_key UNIQUE (matricula);
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_user_id_key UNIQUE (user_id);
ALTER TABLE ONLY public.coordenadores ADD CONSTRAINT coordenadores_professor_id_key UNIQUE (professor_id);
ALTER TABLE ONLY public.documentos ADD CONSTRAINT documentos_codigo_key UNIQUE (codigo);
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_evento_id_aluno_id_key UNIQUE (evento_id, aluno_id);
ALTER TABLE ONLY public.folha_administrativo_apoio ADD CONSTRAINT folha_administrativo_apoio_funcionario_id_periodo_inicio_pe_key UNIQUE (funcionario_id, periodo_inicio, periodo_fim);
ALTER TABLE ONLY public.funcoes_administrativas ADD CONSTRAINT funcoes_administrativas_nome_key UNIQUE (nome);
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_professor_id_materia_id_turma_id_dia_semana_h_key UNIQUE (professor_id, materia_id, turma_id, dia_semana, horario_id);
ALTER TABLE ONLY public.professor_materias ADD CONSTRAINT professor_materias_professor_id_materia_id_key UNIQUE (professor_id, materia_id);
ALTER TABLE ONLY public.protocolo_anexos ADD CONSTRAINT protocolo_anexos_storage_path_key UNIQUE (storage_path);
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_numero_key UNIQUE (numero);
ALTER TABLE ONLY public.push_subscriptions ADD CONSTRAINT push_subscriptions_endpoint_key UNIQUE (endpoint);
ALTER TABLE ONLY public.turma_materias ADD CONSTRAINT turma_materias_turma_id_materia_id_key UNIQUE (turma_id, materia_id);
ALTER TABLE ONLY public.user_roles ADD CONSTRAINT user_roles_user_id_role_key UNIQUE (user_id, role);
ALTER TABLE ONLY public.ac_categorias ADD CONSTRAINT ac_categorias_limite_horas_check CHECK ((limite_horas >= (0)::numeric));
ALTER TABLE ONLY public.academic_day_overrides ADD CONSTRAINT academic_day_overrides_scope_type_check CHECK ((scope_type = ANY (ARRAY['instituicao'::text, 'curso'::text, 'turma'::text, 'professor'::text])));
ALTER TABLE ONLY public.academic_day_overrides ADD CONSTRAINT academic_day_overrides_type_check CHECK ((type = ANY (ARRAY['feriado'::text, 'ponto_facultativo'::text, 'suspensao_remunerada'::text])));
ALTER TABLE ONLY public.ajustes_folha_administrativo ADD CONSTRAINT ajustes_folha_administrativo_tipo_check CHECK ((tipo = ANY (ARRAY['adicional'::text, 'desconto'::text, 'hora_extra'::text])));
ALTER TABLE ONLY public.aluno_horas_complementares ADD CONSTRAINT aluno_horas_complementares_horas_deferidas_check CHECK ((horas_deferidas >= (0)::numeric));
ALTER TABLE ONLY public.aluno_tcc ADD CONSTRAINT aluno_tcc_situacao_check CHECK ((situacao = ANY (ARRAY['projeto_aceito'::text, 'concluido'::text])));
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_cpf_check CHECK ((cpf ~ '^[0-9]{11}$'::text));
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_situacao_check CHECK ((situacao = ANY (ARRAY['ativo'::text, 'trancado'::text, 'formado'::text, 'cancelado'::text])));
ALTER TABLE ONLY public.calendario_academico ADD CONSTRAINT calendario_academico_tipo_check CHECK ((tipo = ANY (ARRAY['feriado'::text, 'recesso'::text, 'sabado_letivo'::text, 'evento'::text, 'prova'::text, 'reposicao'::text])));
ALTER TABLE ONLY public.documento_assinaturas ADD CONSTRAINT documento_assinaturas_status_check CHECK ((status = ANY (ARRAY['pendente'::text, 'assinado'::text, 'recusado'::text])));
ALTER TABLE ONLY public.documentos ADD CONSTRAINT documentos_status_check CHECK ((status = ANY (ARRAY['aguardando_assinatura'::text, 'assinado'::text, 'cancelado'::text])));
ALTER TABLE ONLY public.email_config ADD CONSTRAINT email_config_envios_por_minuto_check CHECK (((envios_por_minuto >= 1) AND (envios_por_minuto <= 60)));
ALTER TABLE ONLY public.email_config ADD CONSTRAINT email_config_id_check CHECK ((id = 1));
ALTER TABLE ONLY public.email_fila ADD CONSTRAINT email_fila_status_check CHECK ((status = ANY (ARRAY['pendente'::text, 'enviando'::text, 'enviado'::text, 'erro'::text])));
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_checkin_modo_check CHECK ((checkin_modo = ANY (ARRAY['equipe'::text, 'qr_evento'::text, 'manual'::text])));
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_pagamento_status_check CHECK ((pagamento_status = ANY (ARRAY['nao_requer'::text, 'aguardando'::text, 'em_analise'::text, 'aprovado'::text, 'recusado'::text])));
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_status_check CHECK ((status = ANY (ARRAY['inscrito'::text, 'cancelado'::text])));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_carga_horaria_check CHECK ((carga_horaria >= (0)::numeric));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_check CHECK ((fim > inicio));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_checkin_abre_min_check CHECK (((checkin_abre_min >= 0) AND (checkin_abre_min <= 1440)));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_checkin_fecha_min_check CHECK (((checkin_fecha_min >= 0) AND (checkin_fecha_min <= 1440)));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_status_check CHECK ((status = ANY (ARRAY['rascunho'::text, 'publicado'::text, 'encerrado'::text, 'cancelado'::text])));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_vagas_check CHECK (((vagas IS NULL) OR (vagas > 0)));
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_valor_check CHECK ((valor >= (0)::numeric));
ALTER TABLE ONLY public.funcionarios_administrativos ADD CONSTRAINT funcionarios_administrativos_tipo_funcionario_check CHECK ((tipo_funcionario = ANY (ARRAY['administrativo'::text, 'apoio'::text])));
ALTER TABLE ONLY public.funcoes_administrativas ADD CONSTRAINT funcoes_administrativas_tipo_check CHECK ((tipo = ANY (ARRAY['administrativo'::text, 'apoio'::text])));
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_dia_semana_check CHECK (((dia_semana >= 0) AND (dia_semana <= 6)));
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_horario_id_check CHECK (((horario_id >= 1) AND (horario_id <= 8)));
ALTER TABLE ONLY public.pagamento_config ADD CONSTRAINT pagamento_config_id_check CHECK ((id = 1));
ALTER TABLE ONLY public.permutas ADD CONSTRAINT permutas_status_check CHECK ((status = ANY (ARRAY['pendente_b'::text, 'pendente_admin'::text, 'aprovado'::text, 'rejeitado'::text, 'cancelado'::text])));
ALTER TABLE ONLY public.professores ADD CONSTRAINT professores_status_check CHECK ((status = ANY (ARRAY['ativo'::text, 'inativo'::text])));
ALTER TABLE ONLY public.protocolo_tipos ADD CONSTRAINT protocolo_tipos_escalar_apos_dias_check CHECK (((escalar_apos_dias >= 0) AND (escalar_apos_dias <= 60)));
ALTER TABLE ONLY public.protocolo_tipos ADD CONSTRAINT protocolo_tipos_lembrete_dias_antes_check CHECK (((lembrete_dias_antes >= 0) AND (lembrete_dias_antes <= 30)));
ALTER TABLE ONLY public.protocolo_tipos ADD CONSTRAINT protocolo_tipos_lembrete_repetir_dias_check CHECK (((lembrete_repetir_dias >= 1) AND (lembrete_repetir_dias <= 30)));
ALTER TABLE ONLY public.protocolo_tipos ADD CONSTRAINT protocolo_tipos_prazo_analise_dias_uteis_check CHECK (((prazo_analise_dias_uteis >= 1) AND (prazo_analise_dias_uteis <= 60)));
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_decisao_check CHECK ((decisao = ANY (ARRAY['deferido'::text, 'indeferido'::text])));
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_status_check CHECK ((status = ANY (ARRAY['aberto'::text, 'em_analise'::text, 'aguardando_aluno'::text, 'deferido'::text, 'indeferido'::text, 'concluido'::text, 'cancelado'::text])));
ALTER TABLE ONLY public.provas ADD CONSTRAINT provas_status_check CHECK ((status = ANY (ARRAY['aprovada'::text, 'rejeitada'::text, 'cancelada'::text])));
ALTER TABLE ONLY public.registros_ponto ADD CONSTRAINT registros_ponto_status_aprovacao_check CHECK ((status_aprovacao = ANY (ARRAY['pendente'::text, 'aprovado'::text, 'rejeitado'::text])));
ALTER TABLE ONLY public.registros_ponto_administrativo ADD CONSTRAINT registros_ponto_administrativo_tipo_marcacao_check CHECK ((tipo_marcacao = ANY (ARRAY['entrada_expediente'::text, 'saida_intervalo'::text, 'retorno_intervalo'::text, 'saida_expediente'::text])));
ALTER TABLE ONLY public.ajustes_folha_administrativo ADD CONSTRAINT ajustes_folha_administrativo_folha_id_fkey FOREIGN KEY (folha_id) REFERENCES folha_administrativo_apoio(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.ajustes_folha_administrativo ADD CONSTRAINT ajustes_folha_administrativo_funcionario_id_fkey FOREIGN KEY (funcionario_id) REFERENCES funcionarios_administrativos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.aluno_horas_complementares ADD CONSTRAINT aluno_horas_complementares_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES alunos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.aluno_horas_complementares ADD CONSTRAINT aluno_horas_complementares_categoria_id_fkey FOREIGN KEY (categoria_id) REFERENCES ac_categorias(id);
ALTER TABLE ONLY public.aluno_horas_complementares ADD CONSTRAINT aluno_horas_complementares_protocolo_id_fkey FOREIGN KEY (protocolo_id) REFERENCES protocolos(id);
ALTER TABLE ONLY public.aluno_qr ADD CONSTRAINT aluno_qr_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES alunos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.aluno_tcc ADD CONSTRAINT aluno_tcc_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES alunos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.aluno_tcc ADD CONSTRAINT aluno_tcc_orientador_id_fkey FOREIGN KEY (orientador_id) REFERENCES professores(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.aluno_tcc ADD CONSTRAINT aluno_tcc_protocolo_final_id_fkey FOREIGN KEY (protocolo_final_id) REFERENCES protocolos(id);
ALTER TABLE ONLY public.aluno_tcc ADD CONSTRAINT aluno_tcc_protocolo_projeto_id_fkey FOREIGN KEY (protocolo_projeto_id) REFERENCES protocolos(id);
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.alunos ADD CONSTRAINT alunos_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.documento_assinaturas ADD CONSTRAINT documento_assinaturas_documento_id_fkey FOREIGN KEY (documento_id) REFERENCES documentos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.documentos ADD CONSTRAINT documentos_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES alunos(id);
ALTER TABLE ONLY public.documentos ADD CONSTRAINT documentos_modelo_id_fkey FOREIGN KEY (modelo_id) REFERENCES documento_modelos(id);
ALTER TABLE ONLY public.documentos ADD CONSTRAINT documentos_protocolo_id_fkey FOREIGN KEY (protocolo_id) REFERENCES protocolos(id);
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES alunos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_documento_id_fkey FOREIGN KEY (documento_id) REFERENCES documentos(id);
ALTER TABLE ONLY public.evento_inscricoes ADD CONSTRAINT evento_inscricoes_evento_id_fkey FOREIGN KEY (evento_id) REFERENCES eventos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_ac_categoria_id_fkey FOREIGN KEY (ac_categoria_id) REFERENCES ac_categorias(id);
ALTER TABLE ONLY public.eventos ADD CONSTRAINT eventos_certificado_modelo_fkey FOREIGN KEY (certificado_modelo) REFERENCES documento_modelos(id);
ALTER TABLE ONLY public.folha_administrativo_apoio ADD CONSTRAINT folha_administrativo_apoio_funcionario_id_fkey FOREIGN KEY (funcionario_id) REFERENCES funcionarios_administrativos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.funcionarios_administrativos ADD CONSTRAINT funcionarios_administrativos_escala_id_fkey FOREIGN KEY (escala_id) REFERENCES escalas_administrativas(id);
ALTER TABLE ONLY public.funcionarios_administrativos ADD CONSTRAINT funcionarios_administrativos_funcao_id_fkey FOREIGN KEY (funcao_id) REFERENCES funcoes_administrativas(id);
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_materia_id_fkey FOREIGN KEY (materia_id) REFERENCES materias(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_professor_id_fkey FOREIGN KEY (professor_id) REFERENCES professores(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.horarios_aula ADD CONSTRAINT horarios_aula_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.professor_materias ADD CONSTRAINT professor_materias_materia_id_fkey FOREIGN KEY (materia_id) REFERENCES materias(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.professor_materias ADD CONSTRAINT professor_materias_professor_id_fkey FOREIGN KEY (professor_id) REFERENCES professores(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.professores ADD CONSTRAINT professores_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.protocolo_anexos ADD CONSTRAINT protocolo_anexos_protocolo_id_fkey FOREIGN KEY (protocolo_id) REFERENCES protocolos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.protocolo_anexos ADD CONSTRAINT protocolo_anexos_tramite_id_fkey FOREIGN KEY (tramite_id) REFERENCES protocolo_tramites(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.protocolo_tramites ADD CONSTRAINT protocolo_tramites_protocolo_id_fkey FOREIGN KEY (protocolo_id) REFERENCES protocolos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES alunos(id);
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_setor_atual_fkey FOREIGN KEY (setor_atual) REFERENCES setores(id);
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_tipo_id_fkey FOREIGN KEY (tipo_id) REFERENCES protocolo_tipos(id);
ALTER TABLE ONLY public.protocolos ADD CONSTRAINT protocolos_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id) ON DELETE SET NULL;
ALTER TABLE ONLY public.prova_geracao_arquivos ADD CONSTRAINT prova_geracao_arquivos_aluno_id_fkey FOREIGN KEY (aluno_id) REFERENCES turma_alunos(id);
ALTER TABLE ONLY public.prova_geracao_arquivos ADD CONSTRAINT prova_geracao_arquivos_prova_geracao_id_fkey FOREIGN KEY (prova_geracao_id) REFERENCES prova_geracoes(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.prova_geracoes ADD CONSTRAINT prova_geracoes_prova_id_fkey FOREIGN KEY (prova_id) REFERENCES provas(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.provas ADD CONSTRAINT provas_materia_id_fkey FOREIGN KEY (materia_id) REFERENCES materias(id);
ALTER TABLE ONLY public.provas ADD CONSTRAINT provas_modelo_id_fkey FOREIGN KEY (modelo_id) REFERENCES prova_modelos(id);
ALTER TABLE ONLY public.provas ADD CONSTRAINT provas_professor_id_fkey FOREIGN KEY (professor_id) REFERENCES professores(id);
ALTER TABLE ONLY public.provas ADD CONSTRAINT provas_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id);
ALTER TABLE ONLY public.registros_ponto ADD CONSTRAINT registros_ponto_materia_id_fkey FOREIGN KEY (materia_id) REFERENCES materias(id);
ALTER TABLE ONLY public.registros_ponto ADD CONSTRAINT registros_ponto_professor_id_fkey FOREIGN KEY (professor_id) REFERENCES professores(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.registros_ponto ADD CONSTRAINT registros_ponto_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id);
ALTER TABLE ONLY public.registros_ponto_administrativo ADD CONSTRAINT registros_ponto_administrativo_funcionario_id_fkey FOREIGN KEY (funcionario_id) REFERENCES funcionarios_administrativos(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.setor_membros ADD CONSTRAINT setor_membros_setor_id_fkey FOREIGN KEY (setor_id) REFERENCES setores(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.setor_membros ADD CONSTRAINT setor_membros_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.turma_alunos ADD CONSTRAINT turma_alunos_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.turma_materias ADD CONSTRAINT turma_materias_materia_id_fkey FOREIGN KEY (materia_id) REFERENCES materias(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.turma_materias ADD CONSTRAINT turma_materias_turma_id_fkey FOREIGN KEY (turma_id) REFERENCES turmas(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.user_roles ADD CONSTRAINT user_roles_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE ONLY public.usuario_preferencias ADD CONSTRAINT usuario_preferencias_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;

-- =====================================================================
-- Índices
-- =====================================================================
CREATE INDEX IF NOT EXISTS idx_ado_date ON public.academic_day_overrides USING btree (date) WHERE (is_active = true);
CREATE INDEX IF NOT EXISTS idx_ado_scope ON public.academic_day_overrides USING btree (scope_type, scope_id) WHERE (is_active = true);
CREATE INDEX IF NOT EXISTS idx_acad_audit_entidade ON public.academico_audit_logs USING btree (entidade, entidade_id);
CREATE INDEX IF NOT EXISTS idx_ajustes_folha_admin_periodo ON public.ajustes_folha_administrativo USING btree (funcionario_id, periodo_inicio, periodo_fim);
CREATE INDEX IF NOT EXISTS idx_horas_ac_aluno ON public.aluno_horas_complementares USING btree (aluno_id, categoria_id);
CREATE INDEX IF NOT EXISTS idx_alunos_curso ON public.alunos USING btree (curso_id);
CREATE INDEX IF NOT EXISTS idx_alunos_matricula_norm ON public.alunos USING btree (_matricula_norm(matricula));
CREATE INDEX IF NOT EXISTS idx_alunos_turma ON public.alunos USING btree (turma_id);
CREATE INDEX IF NOT EXISTS idx_conecta_falhas_ip ON public.conecta_login_falhas USING btree (ip, em);
CREATE INDEX IF NOT EXISTS idx_conecta_falhas_mat ON public.conecta_login_falhas USING btree (matricula, em);
CREATE INDEX IF NOT EXISTS idx_assinaturas_doc ON public.documento_assinaturas USING btree (documento_id, ordem);
CREATE INDEX IF NOT EXISTS idx_assinaturas_user ON public.documento_assinaturas USING btree (signatario_user_id, status);
CREATE INDEX IF NOT EXISTS idx_doc_consultas ON public.documento_consultas USING btree (codigo, created_at);
CREATE INDEX IF NOT EXISTS idx_documentos_aluno ON public.documentos USING btree (aluno_id);
CREATE INDEX IF NOT EXISTS idx_documentos_protocolo ON public.documentos USING btree (protocolo_id);
CREATE INDEX IF NOT EXISTS idx_email_fila_status ON public.email_fila USING btree (status, proxima_tentativa_em);
CREATE INDEX IF NOT EXISTS idx_evento_inscricoes_aluno ON public.evento_inscricoes USING btree (aluno_id);
CREATE INDEX IF NOT EXISTS idx_eventos_inicio ON public.eventos USING btree (inicio);
CREATE UNIQUE INDEX IF NOT EXISTS uq_generated_class_records ON public.generated_class_records USING btree (source_date, professor_id, COALESCE(turma_id, '00000000-0000-0000-0000-000000000000'::uuid), COALESCE(materia_id, '00000000-0000-0000-0000-000000000000'::uuid), COALESCE(horario_id, '-1'::integer), source_type);
CREATE INDEX IF NOT EXISTS idx_horarios_aula_lookup ON public.horarios_aula USING btree (professor_id, materia_id, turma_id, dia_semana);
CREATE INDEX IF NOT EXISTS idx_notif_prof ON public.notificacoes USING btree (professor_id, lida);
CREATE INDEX IF NOT EXISTS idx_notif_role ON public.notificacoes USING btree (destino_role, lida);
CREATE INDEX IF NOT EXISTS idx_audit_created ON public.payroll_adjustment_audit_logs USING btree (created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_entity ON public.payroll_adjustment_audit_logs USING btree (entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_user ON public.payroll_adjustment_audit_logs USING btree (user_id);
CREATE UNIQUE INDEX IF NOT EXISTS uq_professores_user_id ON public.professores USING btree (user_id) WHERE (user_id IS NOT NULL);
CREATE INDEX IF NOT EXISTS idx_anexos_protocolo ON public.protocolo_anexos USING btree (protocolo_id);
CREATE INDEX IF NOT EXISTS idx_tramites_protocolo ON public.protocolo_tramites USING btree (protocolo_id, created_at);
CREATE INDEX IF NOT EXISTS idx_protocolos_aluno ON public.protocolos USING btree (aluno_id);
CREATE INDEX IF NOT EXISTS idx_protocolos_setor ON public.protocolos USING btree (setor_atual, status);
CREATE INDEX IF NOT EXISTS idx_prova_geracao_arquivos_lote ON public.prova_geracao_arquivos USING btree (prova_geracao_id);
CREATE INDEX IF NOT EXISTS idx_provas_professor ON public.provas USING btree (professor_id);
CREATE INDEX IF NOT EXISTS idx_provas_turma ON public.provas USING btree (turma_id);
CREATE INDEX IF NOT EXISTS idx_push_prof ON public.push_subscriptions USING btree (professor_id);
CREATE INDEX IF NOT EXISTS idx_push_role ON public.push_subscriptions USING btree (role);
CREATE INDEX IF NOT EXISTS idx_registros_data ON public.registros_ponto USING btree (data);
CREATE INDEX IF NOT EXISTS idx_registros_prof_data ON public.registros_ponto USING btree (professor_id, data);
CREATE INDEX IF NOT EXISTS idx_registros_status ON public.registros_ponto USING btree (status_aprovacao);
CREATE INDEX IF NOT EXISTS idx_rp_competencia ON public.registros_ponto USING btree (competencia_pagamento);
CREATE INDEX IF NOT EXISTS idx_rp_professor_data ON public.registros_ponto USING btree (professor_id, data);
CREATE INDEX IF NOT EXISTS idx_rp_tipo ON public.registros_ponto USING btree (tipo_registro);
CREATE INDEX IF NOT EXISTS idx_reg_adm_func_data ON public.registros_ponto_administrativo USING btree (funcionario_id, data);
CREATE INDEX IF NOT EXISTS idx_setor_membros_user ON public.setor_membros USING btree (user_id);
CREATE UNIQUE INDEX IF NOT EXISTS uq_setor_membros ON public.setor_membros USING btree (setor_id, user_id, COALESCE(curso_id, ''::text));
CREATE INDEX IF NOT EXISTS idx_turma_alunos_turma ON public.turma_alunos USING btree (turma_id);

-- =====================================================================
-- Views
-- =====================================================================
CREATE OR REPLACE VIEW public.vw_ajustes_pagamento AS
 SELECT rp.id,
    rp.data,
    rp.tipo_registro,
    p.nome AS professor,
    COALESCE(p.valor_hora_aula, 0::numeric) AS valor_hora_aula,
    rp.quantidade_horarios,
    rp.carga_horaria AS carga_min,
    rp.carga_horaria::numeric / 60.0 AS carga_horas,
    rp.valor_total AS valor_gravado,
    round(rp.quantidade_horarios::numeric * COALESCE(p.valor_hora_aula, 0::numeric), 2) AS valor_esperado,
    rp.valor_total IS DISTINCT FROM round(rp.quantidade_horarios::numeric * COALESCE(p.valor_hora_aula, 0::numeric), 2) AS valor_incorreto,
    rp.status_aprovacao,
    rp.competencia_pagamento,
    rp.vinculo_processamento,
    rp.gerado_por,
    rp.gerado_em,
    rp.observacao
   FROM registros_ponto rp
     JOIN professores p ON p.id = rp.professor_id
  WHERE rp.tipo_registro <> 'normal'::text;

-- =====================================================================
-- Triggers
-- =====================================================================
CREATE OR REPLACE TRIGGER trg_overrides_updated BEFORE UPDATE ON public.academic_day_overrides FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_escalas_adm_upd BEFORE UPDATE ON public.escalas_administrativas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_folha_adm_upd BEFORE UPDATE ON public.folha_administrativo_apoio FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_funcionarios_hash_pin BEFORE INSERT OR UPDATE OF pin ON public.funcionarios_administrativos FOR EACH ROW EXECUTE FUNCTION _hash_pin_trigger();
CREATE OR REPLACE TRIGGER trg_funcs_adm_upd BEFORE UPDATE ON public.funcionarios_administrativos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_funcoes_adm_upd BEFORE UPDATE ON public.funcoes_administrativas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER materia_juncoes_updated BEFORE UPDATE ON public.materia_juncoes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_notificacao_email AFTER INSERT ON public.notificacoes FOR EACH ROW EXECUTE FUNCTION _notificacao_para_email();
CREATE OR REPLACE TRIGGER permutas_updated BEFORE UPDATE ON public.permutas FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_professores_hash_pin BEFORE INSERT OR UPDATE OF pin ON public.professores FOR EACH ROW EXECUTE FUNCTION _hash_pin_trigger();
CREATE OR REPLACE TRIGGER trg_protocolo_copia_secretaria AFTER INSERT ON public.protocolos FOR EACH ROW EXECUTE FUNCTION _protocolo_copia_secretaria();
CREATE OR REPLACE TRIGGER trg_protocolo_prazos BEFORE INSERT OR UPDATE ON public.protocolos FOR EACH ROW EXECUTE FUNCTION _protocolo_prazos();
CREATE OR REPLACE TRIGGER trg_prova_modelos_upd BEFORE UPDATE ON public.prova_modelos FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_check_horario_duplicado BEFORE INSERT OR UPDATE ON public.registros_ponto FOR EACH ROW EXECUTE FUNCTION check_horario_duplicado();
CREATE OR REPLACE TRIGGER trg_registros_ponto_updated_at BEFORE UPDATE ON public.registros_ponto FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER update_registros_ponto_updated_at BEFORE UPDATE ON public.registros_ponto FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE OR REPLACE TRIGGER trg_turma_juncoes_updated_at BEFORE UPDATE ON public.turma_juncoes FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- =====================================================================
-- Segurança por linha (RLS)
-- =====================================================================
ALTER TABLE public.ac_categorias ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academic_day_overrides ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.academico_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.acesso_tentativas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ajustes_folha_administrativo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aluno_horas_complementares ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aluno_qr ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.aluno_tcc ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alunos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.calendario_academico ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.conecta_login_falhas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.coordenadores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documento_assinaturas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documento_consultas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documento_modelos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documentos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.email_fila ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.escalas_administrativas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.evento_inscricoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.eventos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.folha_administrativo_apoio ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.funcionarios_administrativos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.funcoes_administrativas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.generated_class_records ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.horarios_aula ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.materia_juncoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.materias ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notificacoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pagamento_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payroll_adjustment_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.permutas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.professor_materias ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.professores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.protocolo_anexos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.protocolo_tipos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.protocolo_tramites ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.protocolos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prova_geracao_arquivos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prova_geracoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.prova_modelos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.provas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.provas_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.push_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.registros_ponto ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.registros_ponto_administrativo ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.setor_membros ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.setores ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.turma_alunos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.turma_juncoes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.turma_materias ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.turmas ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_roles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.usuario_preferencias ENABLE ROW LEVEL SECURITY;

-- =====================================================================
-- Regras de acesso (policies)
-- =====================================================================
DROP POLICY IF EXISTS "Admin gerencia categorias AC" ON public.ac_categorias;
CREATE POLICY "Admin gerencia categorias AC" ON public.ac_categorias AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Autenticados leem categorias AC" ON public.ac_categorias;
CREATE POLICY "Autenticados leem categorias AC" ON public.ac_categorias AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "admin gerencia overrides" ON public.academic_day_overrides;
CREATE POLICY "admin gerencia overrides" ON public.academic_day_overrides AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "autenticados leem overrides ativos" ON public.academic_day_overrides;
CREATE POLICY "autenticados leem overrides ativos" ON public.academic_day_overrides AS PERMISSIVE FOR SELECT TO authenticated USING ((is_active = true));
DROP POLICY IF EXISTS "Secretaria le auditoria academica" ON public.academico_audit_logs;
CREATE POLICY "Secretaria le auditoria academica" ON public.academico_audit_logs AS PERMISSIVE FOR SELECT TO authenticated USING (is_secretaria());
DROP POLICY IF EXISTS "admin manage ajustes folha adm" ON public.ajustes_folha_administrativo;
CREATE POLICY "admin manage ajustes folha adm" ON public.ajustes_folha_administrativo AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Leitura das horas AC" ON public.aluno_horas_complementares;
CREATE POLICY "Leitura das horas AC" ON public.aluno_horas_complementares AS PERMISSIVE FOR SELECT TO authenticated USING (((aluno_id = current_aluno_id()) OR is_secretaria() OR (EXISTS ( SELECT 1
   FROM alunos a
  WHERE ((a.id = aluno_horas_complementares.aluno_id) AND coordena_curso(a.curso_id))))));
DROP POLICY IF EXISTS "Leitura do TCC" ON public.aluno_tcc;
CREATE POLICY "Leitura do TCC" ON public.aluno_tcc AS PERMISSIVE FOR SELECT TO authenticated USING (((aluno_id = current_aluno_id()) OR is_secretaria()));
DROP POLICY IF EXISTS "Aluno le o proprio cadastro" ON public.alunos;
CREATE POLICY "Aluno le o proprio cadastro" ON public.alunos AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()));
DROP POLICY IF EXISTS "Secretaria gerencia alunos" ON public.alunos;
CREATE POLICY "Secretaria gerencia alunos" ON public.alunos AS PERMISSIVE FOR ALL TO authenticated USING (is_secretaria()) WITH CHECK (is_secretaria());
DROP POLICY IF EXISTS "Admins manage app_settings" ON public.app_settings;
CREATE POLICY "Admins manage app_settings" ON public.app_settings AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anyone can read app_settings" ON public.app_settings;
CREATE POLICY "Anyone can read app_settings" ON public.app_settings AS PERMISSIVE FOR SELECT TO anon, authenticated USING (true);
DROP POLICY IF EXISTS "Admins manage calendario" ON public.calendario_academico;
CREATE POLICY "Admins manage calendario" ON public.calendario_academico AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read calendario" ON public.calendario_academico;
CREATE POLICY "Anon read calendario" ON public.calendario_academico AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read calendario" ON public.calendario_academico;
CREATE POLICY "Auth read calendario" ON public.calendario_academico AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins manage coordenadores" ON public.coordenadores;
CREATE POLICY "Admins manage coordenadores" ON public.coordenadores AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Leitura de assinaturas" ON public.documento_assinaturas;
CREATE POLICY "Leitura de assinaturas" ON public.documento_assinaturas AS PERMISSIVE FOR SELECT TO authenticated USING (((signatario_user_id = auth.uid()) OR is_secretaria() OR (EXISTS ( SELECT 1
   FROM documentos d
  WHERE ((d.id = documento_assinaturas.documento_id) AND (d.aluno_id = current_aluno_id()))))));
DROP POLICY IF EXISTS "Autenticados leem modelos" ON public.documento_modelos;
CREATE POLICY "Autenticados leem modelos" ON public.documento_modelos AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Leitura de documentos" ON public.documentos;
CREATE POLICY "Leitura de documentos" ON public.documentos AS PERMISSIVE FOR SELECT TO authenticated USING ((((aluno_id IS NOT NULL) AND (aluno_id = current_aluno_id())) OR is_secretaria()));
DROP POLICY IF EXISTS "admin manage escalas" ON public.escalas_administrativas;
CREATE POLICY "admin manage escalas" ON public.escalas_administrativas AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin manage folha adm" ON public.folha_administrativo_apoio;
CREATE POLICY "admin manage folha adm" ON public.folha_administrativo_apoio AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin manage funcionarios" ON public.funcionarios_administrativos;
CREATE POLICY "admin manage funcionarios" ON public.funcionarios_administrativos AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin manage funcoes" ON public.funcoes_administrativas;
CREATE POLICY "admin manage funcoes" ON public.funcoes_administrativas AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin gerencia generated" ON public.generated_class_records;
CREATE POLICY "admin gerencia generated" ON public.generated_class_records AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins manage horarios_aula" ON public.horarios_aula;
CREATE POLICY "Admins manage horarios_aula" ON public.horarios_aula AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read horarios_aula" ON public.horarios_aula;
CREATE POLICY "Anon read horarios_aula" ON public.horarios_aula AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read horarios_aula" ON public.horarios_aula;
CREATE POLICY "Auth read horarios_aula" ON public.horarios_aula AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins manage materia_juncoes" ON public.materia_juncoes;
CREATE POLICY "Admins manage materia_juncoes" ON public.materia_juncoes AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read materia_juncoes" ON public.materia_juncoes;
CREATE POLICY "Anon read materia_juncoes" ON public.materia_juncoes AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read materia_juncoes" ON public.materia_juncoes;
CREATE POLICY "Auth read materia_juncoes" ON public.materia_juncoes AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins full access materias" ON public.materias;
CREATE POLICY "Admins full access materias" ON public.materias AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read materias" ON public.materias;
CREATE POLICY "Anon read materias" ON public.materias AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read materias" ON public.materias;
CREATE POLICY "Auth read materias" ON public.materias AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins manage notificacoes" ON public.notificacoes;
CREATE POLICY "Admins manage notificacoes" ON public.notificacoes AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins read notificacoes" ON public.notificacoes;
CREATE POLICY "Admins read notificacoes" ON public.notificacoes AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Usuario le as proprias notificacoes" ON public.notificacoes;
CREATE POLICY "Usuario le as proprias notificacoes" ON public.notificacoes AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()));
DROP POLICY IF EXISTS "admin insere auditoria" ON public.payroll_adjustment_audit_logs;
CREATE POLICY "admin insere auditoria" ON public.payroll_adjustment_audit_logs AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin le auditoria" ON public.payroll_adjustment_audit_logs;
CREATE POLICY "admin le auditoria" ON public.payroll_adjustment_audit_logs AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins manage permutas" ON public.permutas;
CREATE POLICY "Admins manage permutas" ON public.permutas AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins read permutas" ON public.permutas;
CREATE POLICY "Admins read permutas" ON public.permutas AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins full access professor_materias" ON public.professor_materias;
CREATE POLICY "Admins full access professor_materias" ON public.professor_materias AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read professor_materias" ON public.professor_materias;
CREATE POLICY "Anon read professor_materias" ON public.professor_materias AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read professor_materias" ON public.professor_materias;
CREATE POLICY "Auth read professor_materias" ON public.professor_materias AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins full access professores" ON public.professores;
CREATE POLICY "Admins full access professores" ON public.professores AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins read professores" ON public.professores;
CREATE POLICY "Admins read professores" ON public.professores AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Aluno le os proprios anexos" ON public.protocolo_anexos;
CREATE POLICY "Aluno le os proprios anexos" ON public.protocolo_anexos AS PERMISSIVE FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM protocolos p
  WHERE ((p.id = protocolo_anexos.protocolo_id) AND (p.aluno_id = current_aluno_id())))));
DROP POLICY IF EXISTS "Admin edita tipos" ON public.protocolo_tipos;
CREATE POLICY "Admin edita tipos" ON public.protocolo_tipos AS PERMISSIVE FOR UPDATE TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Autenticados leem tipos" ON public.protocolo_tipos;
CREATE POLICY "Autenticados leem tipos" ON public.protocolo_tipos AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Aluno le tramites visiveis" ON public.protocolo_tramites;
CREATE POLICY "Aluno le tramites visiveis" ON public.protocolo_tramites AS PERMISSIVE FOR SELECT TO authenticated USING ((visivel_aluno AND (EXISTS ( SELECT 1
   FROM protocolos p
  WHERE ((p.id = protocolo_tramites.protocolo_id) AND (p.aluno_id = current_aluno_id()))))));
DROP POLICY IF EXISTS "Aluno le os proprios protocolos" ON public.protocolos;
CREATE POLICY "Aluno le os proprios protocolos" ON public.protocolos AS PERMISSIVE FOR SELECT TO authenticated USING ((aluno_id = current_aluno_id()));
DROP POLICY IF EXISTS "admin gerencia arquivos de geracao" ON public.prova_geracao_arquivos;
CREATE POLICY "admin gerencia arquivos de geracao" ON public.prova_geracao_arquivos AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin gerencia geracoes" ON public.prova_geracoes;
CREATE POLICY "admin gerencia geracoes" ON public.prova_geracoes AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin gerencia modelos de prova" ON public.prova_modelos;
CREATE POLICY "admin gerencia modelos de prova" ON public.prova_modelos AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin gerencia provas" ON public.provas;
CREATE POLICY "admin gerencia provas" ON public.provas AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin le auditoria de provas" ON public.provas_audit_logs;
CREATE POLICY "admin le auditoria de provas" ON public.provas_audit_logs AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins manage push_subscriptions" ON public.push_subscriptions;
CREATE POLICY "Admins manage push_subscriptions" ON public.push_subscriptions AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Own or admin delete push subscriptions" ON public.push_subscriptions;
CREATE POLICY "Own or admin delete push subscriptions" ON public.push_subscriptions AS PERMISSIVE FOR DELETE TO authenticated USING ((has_role(auth.uid(), 'admin'::app_role) OR (user_id = auth.uid())));
DROP POLICY IF EXISTS "Own or admin insert push subscriptions" ON public.push_subscriptions;
CREATE POLICY "Own or admin insert push subscriptions" ON public.push_subscriptions AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK ((has_role(auth.uid(), 'admin'::app_role) OR (user_id = auth.uid())));
DROP POLICY IF EXISTS "Own or admin read push subscriptions" ON public.push_subscriptions;
CREATE POLICY "Own or admin read push subscriptions" ON public.push_subscriptions AS PERMISSIVE FOR SELECT TO authenticated USING ((has_role(auth.uid(), 'admin'::app_role) OR (user_id = auth.uid())));
DROP POLICY IF EXISTS "Own or admin update push subscriptions" ON public.push_subscriptions;
CREATE POLICY "Own or admin update push subscriptions" ON public.push_subscriptions AS PERMISSIVE FOR UPDATE TO authenticated USING ((has_role(auth.uid(), 'admin'::app_role) OR (user_id = auth.uid()))) WITH CHECK ((has_role(auth.uid(), 'admin'::app_role) OR (user_id = auth.uid())));
DROP POLICY IF EXISTS "Admins full access registros" ON public.registros_ponto;
CREATE POLICY "Admins full access registros" ON public.registros_ponto AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins read registros" ON public.registros_ponto;
CREATE POLICY "Admins read registros" ON public.registros_ponto AS PERMISSIVE FOR SELECT TO authenticated USING (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "admin manage reg adm" ON public.registros_ponto_administrativo;
CREATE POLICY "admin manage reg adm" ON public.registros_ponto_administrativo AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admin gerencia setor_membros" ON public.setor_membros;
CREATE POLICY "Admin gerencia setor_membros" ON public.setor_membros AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Membro le os proprios setores" ON public.setor_membros;
CREATE POLICY "Membro le os proprios setores" ON public.setor_membros AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()));
DROP POLICY IF EXISTS "Admin gerencia setores" ON public.setores;
CREATE POLICY "Admin gerencia setores" ON public.setores AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Autenticados leem setores" ON public.setores;
CREATE POLICY "Autenticados leem setores" ON public.setores AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "admin gerencia alunos" ON public.turma_alunos;
CREATE POLICY "admin gerencia alunos" ON public.turma_alunos AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Admins manage turma_juncoes" ON public.turma_juncoes;
CREATE POLICY "Admins manage turma_juncoes" ON public.turma_juncoes AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read turma_juncoes" ON public.turma_juncoes;
CREATE POLICY "Anon read turma_juncoes" ON public.turma_juncoes AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read turma_juncoes" ON public.turma_juncoes;
CREATE POLICY "Auth read turma_juncoes" ON public.turma_juncoes AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins full access turma_materias" ON public.turma_materias;
CREATE POLICY "Admins full access turma_materias" ON public.turma_materias AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read turma_materias" ON public.turma_materias;
CREATE POLICY "Anon read turma_materias" ON public.turma_materias AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read turma_materias" ON public.turma_materias;
CREATE POLICY "Auth read turma_materias" ON public.turma_materias AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins full access turmas" ON public.turmas;
CREATE POLICY "Admins full access turmas" ON public.turmas AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Anon read turmas" ON public.turmas;
CREATE POLICY "Anon read turmas" ON public.turmas AS PERMISSIVE FOR SELECT TO anon USING (true);
DROP POLICY IF EXISTS "Auth read turmas" ON public.turmas;
CREATE POLICY "Auth read turmas" ON public.turmas AS PERMISSIVE FOR SELECT TO authenticated USING (true);
DROP POLICY IF EXISTS "Admins manage roles" ON public.user_roles;
CREATE POLICY "Admins manage roles" ON public.user_roles AS PERMISSIVE FOR ALL TO authenticated USING (has_role(auth.uid(), 'admin'::app_role)) WITH CHECK (has_role(auth.uid(), 'admin'::app_role));
DROP POLICY IF EXISTS "Auth read own roles" ON public.user_roles;
CREATE POLICY "Auth read own roles" ON public.user_roles AS PERMISSIVE FOR SELECT TO authenticated USING ((user_id = auth.uid()));
DROP POLICY IF EXISTS "Admins gerenciam provas-geradas" ON storage.objects;
CREATE POLICY "Admins gerenciam provas-geradas" ON storage.objects AS PERMISSIVE FOR ALL TO authenticated USING (((bucket_id = 'provas-geradas'::text) AND has_role(auth.uid(), 'admin'::app_role))) WITH CHECK (((bucket_id = 'provas-geradas'::text) AND has_role(auth.uid(), 'admin'::app_role)));
DROP POLICY IF EXISTS "Admins gerenciam provas-modelos" ON storage.objects;
CREATE POLICY "Admins gerenciam provas-modelos" ON storage.objects AS PERMISSIVE FOR ALL TO authenticated USING (((bucket_id = 'provas-modelos'::text) AND has_role(auth.uid(), 'admin'::app_role))) WITH CHECK (((bucket_id = 'provas-modelos'::text) AND has_role(auth.uid(), 'admin'::app_role)));
DROP POLICY IF EXISTS "Admins leem provas-envios" ON storage.objects;
CREATE POLICY "Admins leem provas-envios" ON storage.objects AS PERMISSIVE FOR SELECT TO authenticated USING (((bucket_id = 'provas-envios'::text) AND has_role(auth.uid(), 'admin'::app_role)));
DROP POLICY IF EXISTS "Admins manage justificativas" ON storage.objects;
CREATE POLICY "Admins manage justificativas" ON storage.objects AS PERMISSIVE FOR ALL TO authenticated USING (((bucket_id = 'justificativas'::text) AND has_role(auth.uid(), 'admin'::app_role))) WITH CHECK (((bucket_id = 'justificativas'::text) AND has_role(auth.uid(), 'admin'::app_role)));
DROP POLICY IF EXISTS "Restricted uploads to justificativas" ON storage.objects;
CREATE POLICY "Restricted uploads to justificativas" ON storage.objects AS PERMISSIVE FOR INSERT TO anon, authenticated WITH CHECK (((bucket_id = 'justificativas'::text) AND (name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[A-Za-z0-9._-]+\.[A-Za-z0-9]{2,5}$'::text) AND (COALESCE(((metadata ->> 'size'::text))::bigint, (0)::bigint) <= 10485760) AND (COALESCE((metadata ->> 'mimetype'::text), ''::text) = ANY (ARRAY['application/pdf'::text, 'image/png'::text, 'image/jpeg'::text, 'image/jpg'::text, 'image/webp'::text, 'image/heic'::text]))));
DROP POLICY IF EXISTS "Uploads restritos a provas-envios" ON storage.objects;
CREATE POLICY "Uploads restritos a provas-envios" ON storage.objects AS PERMISSIVE FOR INSERT TO anon, authenticated WITH CHECK (((bucket_id = 'provas-envios'::text) AND (name ~ '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}/[A-Za-z0-9._-]+\.pdf$'::text) AND (COALESCE(((metadata ->> 'size'::text))::bigint, (0)::bigint) <= 26214400) AND (COALESCE((metadata ->> 'mimetype'::text), ''::text) = 'application/pdf'::text)));
DROP POLICY IF EXISTS "comprovantes: aluno e equipe leem" ON storage.objects;
CREATE POLICY "comprovantes: aluno e equipe leem" ON storage.objects AS PERMISSIVE FOR SELECT TO authenticated USING (((bucket_id = 'comprovantes'::text) AND (((storage.foldername(name))[1] = (current_aluno_id())::text) OR pode_gerir_eventos())));
DROP POLICY IF EXISTS "comprovantes: aluno envia" ON storage.objects;
CREATE POLICY "comprovantes: aluno envia" ON storage.objects AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((bucket_id = 'comprovantes'::text) AND ((storage.foldername(name))[1] = (current_aluno_id())::text)));
DROP POLICY IF EXISTS "documentos: envio do PDF final" ON storage.objects;
CREATE POLICY "documentos: envio do PDF final" ON storage.objects AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((bucket_id = 'documentos'::text) AND pode_enviar_documento(name)));
DROP POLICY IF EXISTS "documentos: leitura autorizada" ON storage.objects;
CREATE POLICY "documentos: leitura autorizada" ON storage.objects AS PERMISSIVE FOR SELECT TO authenticated USING (((bucket_id = 'documentos'::text) AND pode_ver_documento_arquivo(name)));
DROP POLICY IF EXISTS "eventos: equipe altera banners" ON storage.objects;
CREATE POLICY "eventos: equipe altera banners" ON storage.objects AS PERMISSIVE FOR UPDATE TO authenticated USING (((bucket_id = 'eventos'::text) AND pode_gerir_eventos()));
DROP POLICY IF EXISTS "eventos: equipe envia banners" ON storage.objects;
CREATE POLICY "eventos: equipe envia banners" ON storage.objects AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((bucket_id = 'eventos'::text) AND pode_gerir_eventos()));
DROP POLICY IF EXISTS "eventos: equipe remove banners" ON storage.objects;
CREATE POLICY "eventos: equipe remove banners" ON storage.objects AS PERMISSIVE FOR DELETE TO authenticated USING (((bucket_id = 'eventos'::text) AND pode_gerir_eventos()));
DROP POLICY IF EXISTS "protocolos: aluno envia na propria pasta" ON storage.objects;
CREATE POLICY "protocolos: aluno envia na propria pasta" ON storage.objects AS PERMISSIVE FOR INSERT TO authenticated WITH CHECK (((bucket_id = 'protocolos'::text) AND ((storage.foldername(name))[1] = (current_aluno_id())::text)));
DROP POLICY IF EXISTS "protocolos: leitura autorizada" ON storage.objects;
CREATE POLICY "protocolos: leitura autorizada" ON storage.objects AS PERMISSIVE FOR SELECT TO authenticated USING (((bucket_id = 'protocolos'::text) AND pode_ver_anexo(name)));

-- =====================================================================
-- Permissões das tabelas
-- =====================================================================
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ac_categorias TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ac_categorias TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ac_categorias TO service_role;
REVOKE ALL ON TABLE public.ac_categorias FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.academic_day_overrides TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.academic_day_overrides TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.academic_day_overrides TO service_role;
REVOKE ALL ON TABLE public.academic_day_overrides FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.academico_audit_logs TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.academico_audit_logs TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.academico_audit_logs TO service_role;
REVOKE ALL ON TABLE public.academico_audit_logs FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.acesso_tentativas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.acesso_tentativas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.acesso_tentativas TO service_role;
REVOKE ALL ON TABLE public.acesso_tentativas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ajustes_folha_administrativo TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ajustes_folha_administrativo TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.ajustes_folha_administrativo TO service_role;
REVOKE ALL ON TABLE public.ajustes_folha_administrativo FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_horas_complementares TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_horas_complementares TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_horas_complementares TO service_role;
REVOKE ALL ON TABLE public.aluno_horas_complementares FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_qr TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_qr TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_qr TO service_role;
REVOKE ALL ON TABLE public.aluno_qr FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_tcc TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_tcc TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.aluno_tcc TO service_role;
REVOKE ALL ON TABLE public.aluno_tcc FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.alunos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.alunos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.alunos TO service_role;
REVOKE ALL ON TABLE public.alunos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.app_settings TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.app_settings TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.app_settings TO service_role;
REVOKE ALL ON TABLE public.app_settings FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.calendario_academico TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.calendario_academico TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.calendario_academico TO service_role;
REVOKE ALL ON TABLE public.calendario_academico FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.conecta_login_falhas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.conecta_login_falhas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.conecta_login_falhas TO service_role;
REVOKE ALL ON TABLE public.conecta_login_falhas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.coordenadores TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.coordenadores TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.coordenadores TO service_role;
REVOKE ALL ON TABLE public.coordenadores FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_assinaturas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_assinaturas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_assinaturas TO service_role;
REVOKE ALL ON TABLE public.documento_assinaturas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_consultas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_consultas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_consultas TO service_role;
REVOKE ALL ON TABLE public.documento_consultas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_modelos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_modelos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documento_modelos TO service_role;
REVOKE ALL ON TABLE public.documento_modelos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documentos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documentos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.documentos TO service_role;
REVOKE ALL ON TABLE public.documentos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.email_config TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.email_config TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.email_config TO service_role;
REVOKE ALL ON TABLE public.email_config FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.email_fila TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.email_fila TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.email_fila TO service_role;
REVOKE ALL ON TABLE public.email_fila FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.escalas_administrativas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.escalas_administrativas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.escalas_administrativas TO service_role;
REVOKE ALL ON TABLE public.escalas_administrativas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.evento_inscricoes TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.evento_inscricoes TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.evento_inscricoes TO service_role;
REVOKE ALL ON TABLE public.evento_inscricoes FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.eventos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.eventos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.eventos TO service_role;
REVOKE ALL ON TABLE public.eventos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.folha_administrativo_apoio TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.folha_administrativo_apoio TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.folha_administrativo_apoio TO service_role;
REVOKE ALL ON TABLE public.folha_administrativo_apoio FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.funcionarios_administrativos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.funcionarios_administrativos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.funcionarios_administrativos TO service_role;
REVOKE ALL ON TABLE public.funcionarios_administrativos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.funcoes_administrativas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.funcoes_administrativas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.funcoes_administrativas TO service_role;
REVOKE ALL ON TABLE public.funcoes_administrativas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.generated_class_records TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.generated_class_records TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.generated_class_records TO service_role;
REVOKE ALL ON TABLE public.generated_class_records FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.horarios_aula TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.horarios_aula TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.horarios_aula TO service_role;
REVOKE ALL ON TABLE public.horarios_aula FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.materia_juncoes TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.materia_juncoes TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.materia_juncoes TO service_role;
REVOKE ALL ON TABLE public.materia_juncoes FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.materias TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.materias TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.materias TO service_role;
REVOKE ALL ON TABLE public.materias FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.notificacoes TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.notificacoes TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.notificacoes TO service_role;
REVOKE ALL ON TABLE public.notificacoes FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.pagamento_config TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.pagamento_config TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.pagamento_config TO service_role;
REVOKE ALL ON TABLE public.pagamento_config FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.payroll_adjustment_audit_logs TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.payroll_adjustment_audit_logs TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.payroll_adjustment_audit_logs TO service_role;
REVOKE ALL ON TABLE public.payroll_adjustment_audit_logs FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.permutas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.permutas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.permutas TO service_role;
REVOKE ALL ON TABLE public.permutas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.professor_materias TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.professor_materias TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.professor_materias TO service_role;
REVOKE ALL ON TABLE public.professor_materias FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.professores TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.professores TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.professores TO service_role;
REVOKE ALL ON TABLE public.professores FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_anexos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_anexos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_anexos TO service_role;
REVOKE ALL ON TABLE public.protocolo_anexos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_tipos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_tipos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_tipos TO service_role;
REVOKE ALL ON TABLE public.protocolo_tipos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_tramites TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_tramites TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolo_tramites TO service_role;
REVOKE ALL ON TABLE public.protocolo_tramites FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.protocolos TO service_role;
REVOKE ALL ON TABLE public.protocolos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_geracao_arquivos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_geracao_arquivos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_geracao_arquivos TO service_role;
REVOKE ALL ON TABLE public.prova_geracao_arquivos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_geracoes TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_geracoes TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_geracoes TO service_role;
REVOKE ALL ON TABLE public.prova_geracoes FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_modelos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_modelos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.prova_modelos TO service_role;
REVOKE ALL ON TABLE public.prova_modelos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.provas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.provas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.provas TO service_role;
REVOKE ALL ON TABLE public.provas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.provas_audit_logs TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.provas_audit_logs TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.provas_audit_logs TO service_role;
REVOKE ALL ON TABLE public.provas_audit_logs FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.push_subscriptions TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.push_subscriptions TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.push_subscriptions TO service_role;
REVOKE ALL ON TABLE public.push_subscriptions FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.registros_ponto TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.registros_ponto TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.registros_ponto TO service_role;
REVOKE ALL ON TABLE public.registros_ponto FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.registros_ponto_administrativo TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.registros_ponto_administrativo TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.registros_ponto_administrativo TO service_role;
REVOKE ALL ON TABLE public.registros_ponto_administrativo FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.setor_membros TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.setor_membros TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.setor_membros TO service_role;
REVOKE ALL ON TABLE public.setor_membros FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.setores TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.setores TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.setores TO service_role;
REVOKE ALL ON TABLE public.setores FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_alunos TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_alunos TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_alunos TO service_role;
REVOKE ALL ON TABLE public.turma_alunos FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_juncoes TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_juncoes TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_juncoes TO service_role;
REVOKE ALL ON TABLE public.turma_juncoes FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_materias TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_materias TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turma_materias TO service_role;
REVOKE ALL ON TABLE public.turma_materias FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turmas TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turmas TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.turmas TO service_role;
REVOKE ALL ON TABLE public.turmas FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.user_roles TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.user_roles TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.user_roles TO service_role;
REVOKE ALL ON TABLE public.user_roles FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.usuario_preferencias TO anon;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.usuario_preferencias TO authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.usuario_preferencias TO service_role;
REVOKE ALL ON TABLE public.usuario_preferencias FROM anon, authenticated;
GRANT DELETE, INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON TABLE public.vw_ajustes_pagamento TO service_role;
REVOKE ALL ON TABLE public.vw_ajustes_pagamento FROM anon, authenticated;

-- =====================================================================
-- Permissões das funções
-- =====================================================================
GRANT EXECUTE ON FUNCTION _aluno_qr_segredo(uuid) TO service_role;
REVOKE ALL ON FUNCTION _aluno_qr_segredo(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _carga_horaria(integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _carga_horaria(integer) TO anon;
GRANT EXECUTE ON FUNCTION _carga_horaria(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION _carga_horaria(integer) TO service_role;
REVOKE ALL ON FUNCTION _carga_horaria(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _conecta_email_tecnico(text) TO service_role;
REVOKE ALL ON FUNCTION _conecta_email_tecnico(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _coord_validate(uuid,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _coord_validate(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION _coord_validate(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION _coord_validate(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION _coord_validate(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _curso_nome(text) TO service_role;
REVOKE ALL ON FUNCTION _curso_nome(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _documento_codigo() TO service_role;
REVOKE ALL ON FUNCTION _documento_codigo() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _documento_criar(text,uuid,jsonb) TO service_role;
REVOKE ALL ON FUNCTION _documento_criar(text,uuid,jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _documento_pode_ver(documentos) TO service_role;
REVOKE ALL ON FUNCTION _documento_pode_ver(documentos) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _email_chave() TO service_role;
REVOKE ALL ON FUNCTION _email_chave() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _email_enfileirar(text,text,text,text,text,text,text) TO service_role;
REVOKE ALL ON FUNCTION _email_enfileirar(text,text,text,text,text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _email_html(text,text,text,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _email_html(text,text,text,text) TO anon;
GRANT EXECUTE ON FUNCTION _email_html(text,text,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION _email_html(text,text,text,text) TO service_role;
REVOKE ALL ON FUNCTION _email_html(text,text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _evento_checkin_aberto(eventos) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _evento_checkin_aberto(eventos) TO anon;
GRANT EXECUTE ON FUNCTION _evento_checkin_aberto(eventos) TO authenticated;
GRANT EXECUTE ON FUNCTION _evento_checkin_aberto(eventos) TO service_role;
REVOKE ALL ON FUNCTION _evento_checkin_aberto(eventos) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _evento_json(eventos,uuid) TO service_role;
REVOKE ALL ON FUNCTION _evento_json(eventos,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _evento_pode_editar(eventos) TO service_role;
REVOKE ALL ON FUNCTION _evento_pode_editar(eventos) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _evento_registrar_presenca(eventos,uuid,text) TO service_role;
REVOKE ALL ON FUNCTION _evento_registrar_presenca(eventos,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _evento_visivel_aluno(eventos,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _evento_visivel_aluno(eventos,text) TO anon;
GRANT EXECUTE ON FUNCTION _evento_visivel_aluno(eventos,text) TO authenticated;
GRANT EXECUTE ON FUNCTION _evento_visivel_aluno(eventos,text) TO service_role;
REVOKE ALL ON FUNCTION _evento_visivel_aluno(eventos,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _eventos_rotina() TO service_role;
REVOKE ALL ON FUNCTION _eventos_rotina() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _func_adm_validate(uuid,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _func_adm_validate(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION _func_adm_validate(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION _func_adm_validate(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION _func_adm_validate(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _hash_pin_trigger() TO service_role;
REVOKE ALL ON FUNCTION _hash_pin_trigger() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _haversine_m(double precision,double precision,double precision,double precision) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _haversine_m(double precision,double precision,double precision,double precision) TO anon;
GRANT EXECUTE ON FUNCTION _haversine_m(double precision,double precision,double precision,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION _haversine_m(double precision,double precision,double precision,double precision) TO service_role;
REVOKE ALL ON FUNCTION _haversine_m(double precision,double precision,double precision,double precision) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _hmac_curto(text,text,integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _hmac_curto(text,text,integer) TO anon;
GRANT EXECUTE ON FUNCTION _hmac_curto(text,text,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION _hmac_curto(text,text,integer) TO service_role;
REVOKE ALL ON FUNCTION _hmac_curto(text,text,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _hoje() TO PUBLIC;
GRANT EXECUTE ON FUNCTION _hoje() TO anon;
GRANT EXECUTE ON FUNCTION _hoje() TO authenticated;
GRANT EXECUTE ON FUNCTION _hoje() TO service_role;
REVOKE ALL ON FUNCTION _hoje() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _html(text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _html(text) TO anon;
GRANT EXECUTE ON FUNCTION _html(text) TO authenticated;
GRANT EXECUTE ON FUNCTION _html(text) TO service_role;
REVOKE ALL ON FUNCTION _html(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _janela_qr() TO PUBLIC;
GRANT EXECUTE ON FUNCTION _janela_qr() TO anon;
GRANT EXECUTE ON FUNCTION _janela_qr() TO authenticated;
GRANT EXECUTE ON FUNCTION _janela_qr() TO service_role;
REVOKE ALL ON FUNCTION _janela_qr() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _mascarar_nome(text) TO service_role;
REVOKE ALL ON FUNCTION _mascarar_nome(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _matricula_norm(text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _matricula_norm(text) TO anon;
GRANT EXECUTE ON FUNCTION _matricula_norm(text) TO authenticated;
GRANT EXECUTE ON FUNCTION _matricula_norm(text) TO service_role;
REVOKE ALL ON FUNCTION _matricula_norm(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _minutos_pagamento_hora_aula() TO authenticated;
GRANT EXECUTE ON FUNCTION _minutos_pagamento_hora_aula() TO service_role;
REVOKE ALL ON FUNCTION _minutos_pagamento_hora_aula() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _minutos_por_horario() TO authenticated;
GRANT EXECUTE ON FUNCTION _minutos_por_horario() TO service_role;
REVOKE ALL ON FUNCTION _minutos_por_horario() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _nome_confere(text,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _nome_confere(text,text) TO anon;
GRANT EXECUTE ON FUNCTION _nome_confere(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION _nome_confere(text,text) TO service_role;
REVOKE ALL ON FUNCTION _nome_confere(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _nome_norm(text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _nome_norm(text) TO anon;
GRANT EXECUTE ON FUNCTION _nome_norm(text) TO authenticated;
GRANT EXECUTE ON FUNCTION _nome_norm(text) TO service_role;
REVOKE ALL ON FUNCTION _nome_norm(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _nome_usuario(uuid) TO service_role;
REVOKE ALL ON FUNCTION _nome_usuario(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _notificacao_para_email() TO service_role;
REVOKE ALL ON FUNCTION _notificacao_para_email() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _notificar_aluno(protocolos,text,text) TO service_role;
REVOKE ALL ON FUNCTION _notificar_aluno(protocolos,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _notificar_secretaria(protocolos,text,text) TO service_role;
REVOKE ALL ON FUNCTION _notificar_secretaria(protocolos,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _notificar_setor(protocolos,text,text) TO service_role;
REVOKE ALL ON FUNCTION _notificar_setor(protocolos,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _notificar_signatario(uuid) TO service_role;
REVOKE ALL ON FUNCTION _notificar_signatario(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _pode_assinar(documento_assinaturas,documentos) TO service_role;
REVOKE ALL ON FUNCTION _pode_assinar(documento_assinaturas,documentos) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _prof_validate(uuid,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _prof_validate(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION _prof_validate(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION _prof_validate(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION _prof_validate(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _protocolo_copia_secretaria() TO service_role;
REVOKE ALL ON FUNCTION _protocolo_copia_secretaria() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _protocolo_gravar_anexos(protocolos,protocolo_tipos,jsonb,uuid,boolean) TO service_role;
REVOKE ALL ON FUNCTION _protocolo_gravar_anexos(protocolos,protocolo_tipos,jsonb,uuid,boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _protocolo_pode_ver_sensivel(protocolos) TO service_role;
REVOKE ALL ON FUNCTION _protocolo_pode_ver_sensivel(protocolos) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _protocolo_pode_ver(protocolos) TO service_role;
REVOKE ALL ON FUNCTION _protocolo_pode_ver(protocolos) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _protocolo_prazos() TO service_role;
REVOKE ALL ON FUNCTION _protocolo_prazos() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _registrar_falha_pin(text,uuid) TO service_role;
REVOKE ALL ON FUNCTION _registrar_falha_pin(text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _valor_total(integer,numeric) TO PUBLIC;
GRANT EXECUTE ON FUNCTION _valor_total(integer,numeric) TO anon;
GRANT EXECUTE ON FUNCTION _valor_total(integer,numeric) TO authenticated;
GRANT EXECUTE ON FUNCTION _valor_total(integer,numeric) TO service_role;
REVOKE ALL ON FUNCTION _valor_total(integer,numeric) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION _valor_vazio(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION _valor_vazio(jsonb) TO service_role;
REVOKE ALL ON FUNCTION _valor_vazio(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION aluno_disciplinas() TO authenticated;
GRANT EXECUTE ON FUNCTION aluno_disciplinas() TO service_role;
REVOKE ALL ON FUNCTION aluno_disciplinas() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION aluno_pre_validar(text,text,date) TO anon;
GRANT EXECUTE ON FUNCTION aluno_pre_validar(text,text,date) TO authenticated;
GRANT EXECUTE ON FUNCTION aluno_pre_validar(text,text,date) TO service_role;
REVOKE ALL ON FUNCTION aluno_pre_validar(text,text,date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION aluno_qr_credencial() TO authenticated;
GRANT EXECUTE ON FUNCTION aluno_qr_credencial() TO service_role;
REVOKE ALL ON FUNCTION aluno_qr_credencial() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION aluno_vincular_conta(text,text,date) TO authenticated;
GRANT EXECUTE ON FUNCTION aluno_vincular_conta(text,text,date) TO service_role;
REVOKE ALL ON FUNCTION aluno_vincular_conta(text,text,date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION alunos_excluir(uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION alunos_excluir(uuid[]) TO service_role;
REVOKE ALL ON FUNCTION alunos_excluir(uuid[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION alunos_importar(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION alunos_importar(jsonb) TO service_role;
REVOKE ALL ON FUNCTION alunos_importar(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION aprovar_ponto_admin(uuid,text,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION aprovar_ponto_admin(uuid,text,text) TO anon;
GRANT EXECUTE ON FUNCTION aprovar_ponto_admin(uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION aprovar_ponto_admin(uuid,text,text) TO service_role;
REVOKE ALL ON FUNCTION aprovar_ponto_admin(uuid,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION bater_ponto_admin_retroativo(uuid,text,date,text,time without time zone,text,double precision,double precision) TO PUBLIC;
GRANT EXECUTE ON FUNCTION bater_ponto_admin_retroativo(uuid,text,date,text,time without time zone,text,double precision,double precision) TO anon;
GRANT EXECUTE ON FUNCTION bater_ponto_admin_retroativo(uuid,text,date,text,time without time zone,text,double precision,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION bater_ponto_admin_retroativo(uuid,text,date,text,time without time zone,text,double precision,double precision) TO service_role;
REVOKE ALL ON FUNCTION bater_ponto_admin_retroativo(uuid,text,date,text,time without time zone,text,double precision,double precision) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION bater_ponto_admin(uuid,text,text,text,double precision,double precision) TO PUBLIC;
GRANT EXECUTE ON FUNCTION bater_ponto_admin(uuid,text,text,text,double precision,double precision) TO anon;
GRANT EXECUTE ON FUNCTION bater_ponto_admin(uuid,text,text,text,double precision,double precision) TO authenticated;
GRANT EXECUTE ON FUNCTION bater_ponto_admin(uuid,text,text,text,double precision,double precision) TO service_role;
REVOKE ALL ON FUNCTION bater_ponto_admin(uuid,text,text,text,double precision,double precision) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION cancelar_ajuste(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION cancelar_ajuste(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION cancelar_ajuste(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION check_horario_duplicado() TO PUBLIC;
GRANT EXECUTE ON FUNCTION check_horario_duplicado() TO anon;
GRANT EXECUTE ON FUNCTION check_horario_duplicado() TO authenticated;
GRANT EXECUTE ON FUNCTION check_horario_duplicado() TO service_role;
REVOKE ALL ON FUNCTION check_horario_duplicado() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION conecta_entrar(text,text) TO anon;
GRANT EXECUTE ON FUNCTION conecta_entrar(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION conecta_entrar(text,text) TO service_role;
REVOKE ALL ON FUNCTION conecta_entrar(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION conecta_finalizar_entrada() TO authenticated;
GRANT EXECUTE ON FUNCTION conecta_finalizar_entrada() TO service_role;
REVOKE ALL ON FUNCTION conecta_finalizar_entrada() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION conecta_lembretes() TO service_role;
REVOKE ALL ON FUNCTION conecta_lembretes() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_aprovar_registro(uuid,text,uuid,text,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_aprovar_registro(uuid,text,uuid,text,text) TO anon;
GRANT EXECUTE ON FUNCTION coord_aprovar_registro(uuid,text,uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_aprovar_registro(uuid,text,uuid,text,text) TO service_role;
REVOKE ALL ON FUNCTION coord_aprovar_registro(uuid,text,uuid,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_grade(uuid,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_grade(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION coord_grade(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_grade(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION coord_grade(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_horario_delete(uuid,text,uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_horario_delete(uuid,text,uuid) TO anon;
GRANT EXECUTE ON FUNCTION coord_horario_delete(uuid,text,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_horario_delete(uuid,text,uuid) TO service_role;
REVOKE ALL ON FUNCTION coord_horario_delete(uuid,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_horario_upsert(uuid,text,uuid,uuid,uuid,uuid,integer,integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_horario_upsert(uuid,text,uuid,uuid,uuid,uuid,integer,integer) TO anon;
GRANT EXECUTE ON FUNCTION coord_horario_upsert(uuid,text,uuid,uuid,uuid,uuid,integer,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_horario_upsert(uuid,text,uuid,uuid,uuid,uuid,integer,integer) TO service_role;
REVOKE ALL ON FUNCTION coord_horario_upsert(uuid,text,uuid,uuid,uuid,uuid,integer,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_pendentes(uuid,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_pendentes(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION coord_pendentes(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_pendentes(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION coord_pendentes(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_professor_update(uuid,text,uuid,text,text,text,text,numeric) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_professor_update(uuid,text,uuid,text,text,text,text,numeric) TO anon;
GRANT EXECUTE ON FUNCTION coord_professor_update(uuid,text,uuid,text,text,text,text,numeric) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_professor_update(uuid,text,uuid,text,text,text,text,numeric) TO service_role;
REVOKE ALL ON FUNCTION coord_professor_update(uuid,text,uuid,text,text,text,text,numeric) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_professores(uuid,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_professores(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION coord_professores(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_professores(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION coord_professores(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coord_registros_periodo(uuid,text,date,date) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coord_registros_periodo(uuid,text,date,date) TO anon;
GRANT EXECUTE ON FUNCTION coord_registros_periodo(uuid,text,date,date) TO authenticated;
GRANT EXECUTE ON FUNCTION coord_registros_periodo(uuid,text,date,date) TO service_role;
REVOKE ALL ON FUNCTION coord_registros_periodo(uuid,text,date,date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coordena_curso(text) TO authenticated;
GRANT EXECUTE ON FUNCTION coordena_curso(text) TO service_role;
REVOKE ALL ON FUNCTION coordena_curso(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION coordenador_login(text,text) TO PUBLIC;
GRANT EXECUTE ON FUNCTION coordenador_login(text,text) TO anon;
GRANT EXECUTE ON FUNCTION coordenador_login(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION coordenador_login(text,text) TO service_role;
REVOKE ALL ON FUNCTION coordenador_login(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION current_aluno_id() TO authenticated;
GRANT EXECUTE ON FUNCTION current_aluno_id() TO service_role;
REVOKE ALL ON FUNCTION current_aluno_id() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION dias_uteis_apos(date,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION dias_uteis_apos(date,integer) TO service_role;
REVOKE ALL ON FUNCTION dias_uteis_apos(date,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_assinar(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_assinar(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION documento_assinar(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_cancelar(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_cancelar(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION documento_cancelar(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_criar(text,uuid,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_criar(text,uuid,jsonb) TO service_role;
REVOKE ALL ON FUNCTION documento_criar(text,uuid,jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_modelo_salvar(text,text,jsonb,jsonb,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_modelo_salvar(text,text,jsonb,jsonb,boolean) TO service_role;
REVOKE ALL ON FUNCTION documento_modelo_salvar(text,text,jsonb,jsonb,boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_obter(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_obter(uuid) TO service_role;
REVOKE ALL ON FUNCTION documento_obter(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_registrar_arquivo(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_registrar_arquivo(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION documento_registrar_arquivo(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documento_validar(text) TO anon;
GRANT EXECUTE ON FUNCTION documento_validar(text) TO authenticated;
GRANT EXECUTE ON FUNCTION documento_validar(text) TO service_role;
REVOKE ALL ON FUNCTION documento_validar(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documentos_para_assinar() TO authenticated;
GRANT EXECUTE ON FUNCTION documentos_para_assinar() TO service_role;
REVOKE ALL ON FUNCTION documentos_para_assinar() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION documentos_pendentes_protocolo(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION documentos_pendentes_protocolo(uuid) TO service_role;
REVOKE ALL ON FUNCTION documentos_pendentes_protocolo(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION email_config_salvar(jsonb,text) TO authenticated;
GRANT EXECUTE ON FUNCTION email_config_salvar(jsonb,text) TO service_role;
REVOKE ALL ON FUNCTION email_config_salvar(jsonb,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION email_config_status() TO authenticated;
GRANT EXECUTE ON FUNCTION email_config_status() TO service_role;
REVOKE ALL ON FUNCTION email_config_status() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION email_processar_fila() TO service_role;
REVOKE ALL ON FUNCTION email_processar_fila() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION email_reenviar(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION email_reenviar(uuid) TO service_role;
REVOKE ALL ON FUNCTION email_reenviar(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION email_testar(text) TO authenticated;
GRANT EXECUTE ON FUNCTION email_testar(text) TO service_role;
REVOKE ALL ON FUNCTION email_testar(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION equipe_signatarios() TO authenticated;
GRANT EXECUTE ON FUNCTION equipe_signatarios() TO service_role;
REVOKE ALL ON FUNCTION equipe_signatarios() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION equipe_usuarios() TO authenticated;
GRANT EXECUTE ON FUNCTION equipe_usuarios() TO service_role;
REVOKE ALL ON FUNCTION equipe_usuarios() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION escala_admin_detalhe(uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION escala_admin_detalhe(uuid) TO anon;
GRANT EXECUTE ON FUNCTION escala_admin_detalhe(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION escala_admin_detalhe(uuid) TO service_role;
REVOKE ALL ON FUNCTION escala_admin_detalhe(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_analisar_pagamento(uuid,uuid,boolean,text) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_analisar_pagamento(uuid,uuid,boolean,text) TO service_role;
REVOKE ALL ON FUNCTION evento_analisar_pagamento(uuid,uuid,boolean,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_buscar_aluno(text) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_buscar_aluno(text) TO service_role;
REVOKE ALL ON FUNCTION evento_buscar_aluno(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_cancelar_inscricao(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_cancelar_inscricao(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_cancelar_inscricao(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_certificado(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_certificado(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_certificado(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_chamada(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_chamada(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_chamada(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_checkin_equipe(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_checkin_equipe(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION evento_checkin_equipe(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_checkin_qr(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_checkin_qr(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION evento_checkin_qr(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_detalhe(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_detalhe(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_detalhe(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_enviar_comprovante(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_enviar_comprovante(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION evento_enviar_comprovante(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_inscrever(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_inscrever(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_inscrever(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_liberar_certificados(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_liberar_certificados(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_liberar_certificados(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_marcar_presenca(uuid,uuid,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_marcar_presenca(uuid,uuid,boolean) TO service_role;
REVOKE ALL ON FUNCTION evento_marcar_presenca(uuid,uuid,boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_qr_atual(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_qr_atual(uuid) TO service_role;
REVOKE ALL ON FUNCTION evento_qr_atual(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_salvar(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_salvar(jsonb) TO service_role;
REVOKE ALL ON FUNCTION evento_salvar(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION evento_status(uuid,text,boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION evento_status(uuid,text,boolean) TO service_role;
REVOKE ALL ON FUNCTION evento_status(uuid,text,boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION eventos_listar() TO authenticated;
GRANT EXECUTE ON FUNCTION eventos_listar() TO service_role;
REVOKE ALL ON FUNCTION eventos_listar() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION gerar_folha_admin(date,date,uuid) TO PUBLIC;
GRANT EXECUTE ON FUNCTION gerar_folha_admin(date,date,uuid) TO anon;
GRANT EXECUTE ON FUNCTION gerar_folha_admin(date,date,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION gerar_folha_admin(date,date,uuid) TO service_role;
REVOKE ALL ON FUNCTION gerar_folha_admin(date,date,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION get_historico_professor_seguro(uuid,text,integer) TO anon;
GRANT EXECUTE ON FUNCTION get_historico_professor_seguro(uuid,text,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION get_historico_professor_seguro(uuid,text,integer) TO service_role;
REVOKE ALL ON FUNCTION get_historico_professor_seguro(uuid,text,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION get_historico_professor(uuid,text,integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION get_historico_professor(uuid,text,integer) TO anon;
GRANT EXECUTE ON FUNCTION get_historico_professor(uuid,text,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION get_historico_professor(uuid,text,integer) TO service_role;
REVOKE ALL ON FUNCTION get_historico_professor(uuid,text,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION has_any_role(app_role[]) TO authenticated;
GRANT EXECUTE ON FUNCTION has_any_role(app_role[]) TO service_role;
REVOKE ALL ON FUNCTION has_any_role(app_role[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION has_role(uuid,app_role) TO PUBLIC;
GRANT EXECUTE ON FUNCTION has_role(uuid,app_role) TO anon;
GRANT EXECUTE ON FUNCTION has_role(uuid,app_role) TO authenticated;
GRANT EXECUTE ON FUNCTION has_role(uuid,app_role) TO service_role;
REVOKE ALL ON FUNCTION has_role(uuid,app_role) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION historico_ponto_admin(uuid,text,integer) TO PUBLIC;
GRANT EXECUTE ON FUNCTION historico_ponto_admin(uuid,text,integer) TO anon;
GRANT EXECUTE ON FUNCTION historico_ponto_admin(uuid,text,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION historico_ponto_admin(uuid,text,integer) TO service_role;
REVOKE ALL ON FUNCTION historico_ponto_admin(uuid,text,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION is_dia_letivo(date) TO PUBLIC;
GRANT EXECUTE ON FUNCTION is_dia_letivo(date) TO anon;
GRANT EXECUTE ON FUNCTION is_dia_letivo(date) TO authenticated;
GRANT EXECUTE ON FUNCTION is_dia_letivo(date) TO service_role;
REVOKE ALL ON FUNCTION is_dia_letivo(date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION is_equipe() TO authenticated;
GRANT EXECUTE ON FUNCTION is_equipe() TO service_role;
REVOKE ALL ON FUNCTION is_equipe() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION is_secretaria() TO authenticated;
GRANT EXECUTE ON FUNCTION is_secretaria() TO service_role;
REVOKE ALL ON FUNCTION is_secretaria() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION lancar_hora_aula_extra(uuid,uuid,uuid,date,integer[],text,date,date,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION lancar_hora_aula_extra(uuid,uuid,uuid,date,integer[],text,date,date,text,text) TO service_role;
REVOKE ALL ON FUNCTION lancar_hora_aula_extra(uuid,uuid,uuid,date,integer[],text,date,date,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION list_funcionarios_admin_ativos() TO PUBLIC;
GRANT EXECUTE ON FUNCTION list_funcionarios_admin_ativos() TO anon;
GRANT EXECUTE ON FUNCTION list_funcionarios_admin_ativos() TO authenticated;
GRANT EXECUTE ON FUNCTION list_funcionarios_admin_ativos() TO service_role;
REVOKE ALL ON FUNCTION list_funcionarios_admin_ativos() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION list_professores_ativos() TO PUBLIC;
GRANT EXECUTE ON FUNCTION list_professores_ativos() TO anon;
GRANT EXECUTE ON FUNCTION list_professores_ativos() TO authenticated;
GRANT EXECUTE ON FUNCTION list_professores_ativos() TO service_role;
REVOKE ALL ON FUNCTION list_professores_ativos() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION listar_registros_admin_full(date,date) TO PUBLIC;
GRANT EXECUTE ON FUNCTION listar_registros_admin_full(date,date) TO anon;
GRANT EXECUTE ON FUNCTION listar_registros_admin_full(date,date) TO authenticated;
GRANT EXECUTE ON FUNCTION listar_registros_admin_full(date,date) TO service_role;
REVOKE ALL ON FUNCTION listar_registros_admin_full(date,date) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION membro_setor(text) TO authenticated;
GRANT EXECUTE ON FUNCTION membro_setor(text) TO service_role;
REVOKE ALL ON FUNCTION membro_setor(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION meu_contato_salvar(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION meu_contato_salvar(text,text) TO service_role;
REVOKE ALL ON FUNCTION meu_contato_salvar(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION minhas_notificacoes(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION minhas_notificacoes(integer) TO service_role;
REVOKE ALL ON FUNCTION minhas_notificacoes(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION minhas_preferencias_salvar(boolean) TO authenticated;
GRANT EXECUTE ON FUNCTION minhas_preferencias_salvar(boolean) TO service_role;
REVOKE ALL ON FUNCTION minhas_preferencias_salvar(boolean) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION minhas_preferencias() TO authenticated;
GRANT EXECUTE ON FUNCTION minhas_preferencias() TO service_role;
REVOKE ALL ON FUNCTION minhas_preferencias() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION notificacao_professor_excluir(uuid,text,uuid) TO anon;
GRANT EXECUTE ON FUNCTION notificacao_professor_excluir(uuid,text,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION notificacao_professor_excluir(uuid,text,uuid) TO service_role;
REVOKE ALL ON FUNCTION notificacao_professor_excluir(uuid,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION notificacao_professor_marcar_lida(uuid,text,uuid) TO anon;
GRANT EXECUTE ON FUNCTION notificacao_professor_marcar_lida(uuid,text,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION notificacao_professor_marcar_lida(uuid,text,uuid) TO service_role;
REVOKE ALL ON FUNCTION notificacao_professor_marcar_lida(uuid,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_minhas_marcar_lidas(uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_minhas_marcar_lidas(uuid[]) TO service_role;
REVOKE ALL ON FUNCTION notificacoes_minhas_marcar_lidas(uuid[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_professor_excluir_todas(uuid,text,uuid[]) TO anon;
GRANT EXECUTE ON FUNCTION notificacoes_professor_excluir_todas(uuid,text,uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_professor_excluir_todas(uuid,text,uuid[]) TO service_role;
REVOKE ALL ON FUNCTION notificacoes_professor_excluir_todas(uuid,text,uuid[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_professor_listar(uuid,text,integer) TO anon;
GRANT EXECUTE ON FUNCTION notificacoes_professor_listar(uuid,text,integer) TO authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_professor_listar(uuid,text,integer) TO service_role;
REVOKE ALL ON FUNCTION notificacoes_professor_listar(uuid,text,integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_professor_marcar_todas_lidas(uuid,text,uuid[]) TO anon;
GRANT EXECUTE ON FUNCTION notificacoes_professor_marcar_todas_lidas(uuid,text,uuid[]) TO authenticated;
GRANT EXECUTE ON FUNCTION notificacoes_professor_marcar_todas_lidas(uuid,text,uuid[]) TO service_role;
REVOKE ALL ON FUNCTION notificacoes_professor_marcar_todas_lidas(uuid,text,uuid[]) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pagamento_config_obter() TO authenticated;
GRANT EXECUTE ON FUNCTION pagamento_config_obter() TO service_role;
REVOKE ALL ON FUNCTION pagamento_config_obter() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pagamento_config_salvar(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION pagamento_config_salvar(jsonb) TO service_role;
REVOKE ALL ON FUNCTION pagamento_config_salvar(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION permuta_aprovar(uuid,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION permuta_aprovar(uuid,text,text) TO service_role;
REVOKE ALL ON FUNCTION permuta_aprovar(uuid,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION permuta_listar(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION permuta_listar(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION permuta_listar(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION permuta_listar(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION permuta_responder(uuid,text,uuid,boolean,text) TO anon;
GRANT EXECUTE ON FUNCTION permuta_responder(uuid,text,uuid,boolean,text) TO authenticated;
GRANT EXECUTE ON FUNCTION permuta_responder(uuid,text,uuid,boolean,text) TO service_role;
REVOKE ALL ON FUNCTION permuta_responder(uuid,text,uuid,boolean,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION permuta_solicitar(uuid,text,uuid,date,integer[],uuid,uuid,date,integer[],uuid,uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION permuta_solicitar(uuid,text,uuid,date,integer[],uuid,uuid,date,integer[],uuid,uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION permuta_solicitar(uuid,text,uuid,date,integer[],uuid,uuid,date,integer[],uuid,uuid,text) TO service_role;
REVOKE ALL ON FUNCTION permuta_solicitar(uuid,text,uuid,date,integer[],uuid,uuid,date,integer[],uuid,uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pode_atuar_setor(text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION pode_atuar_setor(text,text) TO service_role;
REVOKE ALL ON FUNCTION pode_atuar_setor(text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pode_enviar_documento(text) TO authenticated;
GRANT EXECUTE ON FUNCTION pode_enviar_documento(text) TO service_role;
REVOKE ALL ON FUNCTION pode_enviar_documento(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pode_gerir_eventos() TO authenticated;
GRANT EXECUTE ON FUNCTION pode_gerir_eventos() TO service_role;
REVOKE ALL ON FUNCTION pode_gerir_eventos() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pode_ver_anexo(text) TO authenticated;
GRANT EXECUTE ON FUNCTION pode_ver_anexo(text) TO service_role;
REVOKE ALL ON FUNCTION pode_ver_anexo(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION pode_ver_documento_arquivo(text) TO authenticated;
GRANT EXECUTE ON FUNCTION pode_ver_documento_arquivo(text) TO service_role;
REVOKE ALL ON FUNCTION pode_ver_documento_arquivo(text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION processar_data_gerar(date,text,text,text,text,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION processar_data_gerar(date,text,text,text,text,uuid) TO service_role;
REVOKE ALL ON FUNCTION processar_data_gerar(date,text,text,text,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION processar_data_preview(date,text,uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION processar_data_preview(date,text,uuid) TO service_role;
REVOKE ALL ON FUNCTION processar_data_preview(date,text,uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION professores_nomes() TO authenticated;
GRANT EXECUTE ON FUNCTION professores_nomes() TO service_role;
REVOKE ALL ON FUNCTION professores_nomes() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION protocolo_abrir(uuid,text,jsonb,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION protocolo_abrir(uuid,text,jsonb,jsonb) TO service_role;
REVOKE ALL ON FUNCTION protocolo_abrir(uuid,text,jsonb,jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION protocolo_cancelar(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION protocolo_cancelar(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION protocolo_cancelar(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION protocolo_detalhe(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION protocolo_detalhe(uuid) TO service_role;
REVOKE ALL ON FUNCTION protocolo_detalhe(uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION protocolo_responder_pendencia(uuid,text,jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION protocolo_responder_pendencia(uuid,text,jsonb) TO service_role;
REVOKE ALL ON FUNCTION protocolo_responder_pendencia(uuid,text,jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION protocolo_tramitar(uuid,text,text,jsonb,text) TO authenticated;
GRANT EXECUTE ON FUNCTION protocolo_tramitar(uuid,text,text,jsonb,text) TO service_role;
REVOKE ALL ON FUNCTION protocolo_tramitar(uuid,text,text,jsonb,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION protocolos_fila(jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION protocolos_fila(jsonb) TO service_role;
REVOKE ALL ON FUNCTION protocolos_fila(jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION prova_listar_professor(uuid,text) TO anon;
GRANT EXECUTE ON FUNCTION prova_listar_professor(uuid,text) TO authenticated;
GRANT EXECUTE ON FUNCTION prova_listar_professor(uuid,text) TO service_role;
REVOKE ALL ON FUNCTION prova_listar_professor(uuid,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION push_subscribe_professor(uuid,text,text,text,text,text) TO anon;
GRANT EXECUTE ON FUNCTION push_subscribe_professor(uuid,text,text,text,text,text) TO authenticated;
GRANT EXECUTE ON FUNCTION push_subscribe_professor(uuid,text,text,text,text,text) TO service_role;
REVOKE ALL ON FUNCTION push_subscribe_professor(uuid,text,text,text,text,text) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION recalcular_ajustes_pagamento(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION recalcular_ajustes_pagamento(integer) TO service_role;
REVOKE ALL ON FUNCTION recalcular_ajustes_pagamento(integer) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION setores_sem_responsavel() TO authenticated;
GRANT EXECUTE ON FUNCTION setores_sem_responsavel() TO service_role;
REVOKE ALL ON FUNCTION setores_sem_responsavel() FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION update_updated_at_column() TO PUBLIC;
GRANT EXECUTE ON FUNCTION update_updated_at_column() TO anon;
GRANT EXECUTE ON FUNCTION update_updated_at_column() TO authenticated;
GRANT EXECUTE ON FUNCTION update_updated_at_column() TO service_role;
REVOKE ALL ON FUNCTION update_updated_at_column() FROM PUBLIC, anon, authenticated;

-- =====================================================================
-- Pastas de arquivos (buckets, sem arquivos)
-- =====================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('comprovantes', 'comprovantes', false, 5242880, '{image/jpeg,image/png,image/webp,image/heic,application/pdf}'::text[]) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('documentos', 'documentos', false, 10485760, '{application/pdf}'::text[]) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('eventos', 'eventos', true, 5242880, '{image/jpeg,image/png,image/webp}'::text[]) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('justificativas', 'justificativas', false, NULL, NULL) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('protocolos', 'protocolos', false, 10485760, '{application/pdf,image/jpeg,image/png,application/msword,application/vnd.openxmlformats-officedocument.wordprocessingml.document}'::text[]) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('provas-envios', 'provas-envios', false, NULL, NULL) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('provas-geradas', 'provas-geradas', false, NULL, NULL) ON CONFLICT (id) DO NOTHING;
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types) VALUES ('provas-modelos', 'provas-modelos', false, NULL, NULL) ON CONFLICT (id) DO NOTHING;

-- =====================================================================
-- Rotinas agendadas (pg_cron)
-- =====================================================================
SELECT cron.schedule('conecta-email', '* * * * *', 'SELECT public.email_processar_fila();');
SELECT cron.schedule('conecta-lembretes', '5 11-21 * * 1-5', 'SELECT public.conecta_lembretes();');
