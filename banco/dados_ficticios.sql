-- Dados fictícios do SIGEP (nomes, CPFs e valores inventados). PIN de todos os professores: 1234
BEGIN;
SET search_path = public, extensions;
INSERT INTO public.app_settings (id, data, updated_at) VALUES ('global', jsonb_build_object('cursos', '[{"id": "adm", "nome": "Administração"}, {"id": "ped", "nome": "Pedagogia"}, {"id": "dir", "nome": "Direito"}, {"id": "cont", "nome": "Ciências Contábeis"}]'::jsonb, 'valor_hora_padrao', 50, 'minutos_por_horario', 50, 'primary_hsl', '218 62% 28%'), now()) ON CONFLICT (id) DO UPDATE SET data = public.app_settings.data || EXCLUDED.data, updated_at = now();
CREATE TEMP TABLE _p (n int, id uuid) ON COMMIT DROP;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Ana Beatriz Moura','10433218100','ana.moura@exemplo.com','(99) 99209-7912',40,'ana.moura@exemplo.com','ativo','1234','1122-1','38657-3') RETURNING id) INSERT INTO _p SELECT 0, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Carlos Eduardo Lima','89083863786','carlos.lima@exemplo.com','(99) 99206-5557',40,'carlos.lima@exemplo.com','ativo','1234','4108-2','65392-5') RETURNING id) INSERT INTO _p SELECT 1, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Fernanda Souza Rocha','42351161505','fernanda.rocha@exemplo.com','(99) 99735-6635',60,'fernanda.rocha@exemplo.com','ativo','1234','2083-0','70217-8') RETURNING id) INSERT INTO _p SELECT 2, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Gustavo Henrique Alves','16184959336','gustavo.alves@exemplo.com','(99) 99442-2139',40,'gustavo.alves@exemplo.com','ativo','1234','3708-3','47930-1') RETURNING id) INSERT INTO _p SELECT 3, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Juliana Pereira Costa','31647525551','juliana.costa@exemplo.com','(99) 98429-5374',65,'juliana.costa@exemplo.com','ativo','1234','4836-1','89840-2') RETURNING id) INSERT INTO _p SELECT 4, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Marcos Vinícius Teixeira','83276483572','marcos.teixeira@exemplo.com','(99) 99726-1916',45,'marcos.teixeira@exemplo.com','ativo','1234','4366-0','51347-6') RETURNING id) INSERT INTO _p SELECT 5, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Patrícia Gomes Ribeiro','41395376719','patricia.ribeiro@exemplo.com','(99) 98292-5339',45,'patricia.ribeiro@exemplo.com','ativo','1234','2010-8','80644-4') RETURNING id) INSERT INTO _p SELECT 6, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Rafael Augusto Nunes','96965328738','rafael.nunes@exemplo.com','(99) 98186-1771',40,'rafael.nunes@exemplo.com','ativo','1234','1626-2','99192-6') RETURNING id) INSERT INTO _p SELECT 7, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Simone Carvalho Dias','91669784835','simone.dias@exemplo.com','(99) 99762-1188',65,'simone.dias@exemplo.com','ativo','1234','3952-1','99353-8') RETURNING id) INSERT INTO _p SELECT 8, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Thiago Martins Barbosa','45146270465','thiago.barbosa@exemplo.com','(99) 99990-9201',45,'thiago.barbosa@exemplo.com','ativo','1234','3079-1','91959-4') RETURNING id) INSERT INTO _p SELECT 9, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Larissa Fontes Araújo','89325288028','larissa.araujo@exemplo.com','(99) 99226-6310',55,'larissa.araujo@exemplo.com','ativo','1234','1079-1','57576-4') RETURNING id) INSERT INTO _p SELECT 10, id FROM x;
WITH x AS (INSERT INTO public.professores (nome,cpf,email,telefone,valor_hora_aula,chave_pix,status,pin,agencia_bb,conta_bb) VALUES ('Eduardo Brandão Sales','30391171810','eduardo.sales@exemplo.com','(99) 99568-3060',45,'eduardo.sales@exemplo.com','ativo','1234','3702-7','82063-2') RETURNING id) INSERT INTO _p SELECT 11, id FROM x;
CREATE TEMP TABLE _m (k text, id uuid) ON COMMIT DROP; CREATE TEMP TABLE _t (k text, id uuid) ON COMMIT DROP;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Teoria Geral da Administração',80,'adm','noturno') RETURNING id) INSERT INTO _m SELECT 'adm0', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Contabilidade Introdutória',80,'adm','noturno') RETURNING id) INSERT INTO _m SELECT 'adm1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Gestão de Pessoas',60,'adm','noturno') RETURNING id) INSERT INTO _m SELECT 'adm2', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Marketing Estratégico',60,'adm','noturno') RETURNING id) INSERT INTO _m SELECT 'adm3', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Matemática Financeira',80,'adm','noturno') RETURNING id) INSERT INTO _m SELECT 'adm4', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Logística Empresarial',80,'adm','noturno') RETURNING id) INSERT INTO _m SELECT 'adm5', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('ADM – 1º Período','adm','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'adm0', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('ADM – 3º Período','adm','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'adm1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Fundamentos da Educação',80,'ped','noturno') RETURNING id) INSERT INTO _m SELECT 'ped0', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Psicologia da Aprendizagem',80,'ped','noturno') RETURNING id) INSERT INTO _m SELECT 'ped1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Didática Geral',80,'ped','noturno') RETURNING id) INSERT INTO _m SELECT 'ped2', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Alfabetização e Letramento',60,'ped','noturno') RETURNING id) INSERT INTO _m SELECT 'ped3', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Educação Inclusiva',60,'ped','noturno') RETURNING id) INSERT INTO _m SELECT 'ped4', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno,pagamento_tipo,valor_fixo_semestral,pagamento_inicio,pagamento_fim) VALUES ('Prática de Ensino',80,'ped','noturno','fixo_semestral',3600,'2026-08-01','2026-12-31') RETURNING id) INSERT INTO _m SELECT 'ped5', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('PED – 1º Período','ped','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'ped0', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('PED – 5º Período','ped','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'ped1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Introdução ao Estudo do Direito',60,'dir','noturno') RETURNING id) INSERT INTO _m SELECT 'dir0', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Direito Constitucional I',60,'dir','noturno') RETURNING id) INSERT INTO _m SELECT 'dir1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Direito Civil – Parte Geral',80,'dir','noturno') RETURNING id) INSERT INTO _m SELECT 'dir2', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Direito Penal I',60,'dir','noturno') RETURNING id) INSERT INTO _m SELECT 'dir3', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Teoria Geral do Processo',60,'dir','noturno') RETURNING id) INSERT INTO _m SELECT 'dir4', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno,pagamento_tipo,valor_fixo_semestral,pagamento_inicio,pagamento_fim) VALUES ('Prática Jurídica',80,'dir','noturno','fixo_semestral',3600,'2026-08-01','2026-12-31') RETURNING id) INSERT INTO _m SELECT 'dir5', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('DIR – 1º Período','dir','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'dir0', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('DIR – 3º Período','dir','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'dir1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Contabilidade Geral',60,'cont','noturno') RETURNING id) INSERT INTO _m SELECT 'cont0', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Estatística Aplicada',60,'cont','noturno') RETURNING id) INSERT INTO _m SELECT 'cont1', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Contabilidade de Custos',60,'cont','noturno') RETURNING id) INSERT INTO _m SELECT 'cont2', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Direito Tributário',60,'cont','noturno') RETURNING id) INSERT INTO _m SELECT 'cont3', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno) VALUES ('Auditoria Contábil',60,'cont','noturno') RETURNING id) INSERT INTO _m SELECT 'cont4', id FROM x;
WITH x AS (INSERT INTO public.materias (nome,carga_horaria_total,curso_id,turno,pagamento_tipo,valor_fixo_semestral,pagamento_inicio,pagamento_fim) VALUES ('Prática Contábil',80,'cont','noturno','fixo_semestral',3600,'2026-08-01','2026-12-31') RETURNING id) INSERT INTO _m SELECT 'cont5', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('CONT – 1º Período','cont','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'cont0', id FROM x;
WITH x AS (INSERT INTO public.turmas (nome,curso_id,periodo,turno) VALUES ('CONT – 5º Período','cont','2026.2','noturno') RETURNING id) INSERT INTO _t SELECT 'cont1', id FROM x;
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm0' AND m.k='adm0';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm0' AND m.k='adm1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm0' AND m.k='adm2';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm0' AND m.k='adm5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm1' AND m.k='adm1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm1' AND m.k='adm3';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm1' AND m.k='adm4';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='adm1' AND m.k='adm5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont0' AND m.k='cont0';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont0' AND m.k='cont1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont0' AND m.k='cont2';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont0' AND m.k='cont5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont1' AND m.k='cont1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont1' AND m.k='cont3';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont1' AND m.k='cont4';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='cont1' AND m.k='cont5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir0' AND m.k='dir0';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir0' AND m.k='dir1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir0' AND m.k='dir2';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir0' AND m.k='dir5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir1' AND m.k='dir1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir1' AND m.k='dir3';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir1' AND m.k='dir4';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='dir1' AND m.k='dir5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped0' AND m.k='ped0';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped0' AND m.k='ped1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped0' AND m.k='ped2';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped0' AND m.k='ped5';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped1' AND m.k='ped1';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped1' AND m.k='ped3';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped1' AND m.k='ped4';
INSERT INTO public.turma_materias (turma_id,materia_id) SELECT t.id,m.id FROM _t t,_m m WHERE t.k='ped1' AND m.k='ped5';
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=0 AND m.k='adm0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=1 AND m.k='adm1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=2 AND m.k='adm2' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=3 AND m.k='adm3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=4 AND m.k='adm4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=5 AND m.k='adm5' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=6 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=7 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=8 AND m.k='cont2' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=9 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont5' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=0 AND m.k='dir0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=1 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=2 AND m.k='dir2' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=3 AND m.k='dir3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=4 AND m.k='dir4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=5 AND m.k='dir5' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=6 AND m.k='ped0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=7 AND m.k='ped1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=8 AND m.k='ped2' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=9 AND m.k='ped3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='ped4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='ped5' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=3 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=3 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=3 AND m.k='dir2' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=3 AND m.k='dir2' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=1 AND m.k='dir0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=1 AND m.k='dir0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=1 AND m.k='dir0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=1 AND m.k='dir0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=2 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=2 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=5 AND m.k='dir4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=5 AND m.k='dir4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=2 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=2 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=4 AND m.k='dir3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=4 AND m.k='dir3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=4 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=4 AND m.k='dir1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=7 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=7 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=9 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=9 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=8 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=8 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=8 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=8 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=7 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=7 AND m.k='cont0' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=9 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=9 AND m.k='cont1' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=10 AND m.k='cont3' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.professor_materias (professor_id,materia_id) SELECT p.id,m.id FROM _p p,_m m WHERE p.n=11 AND m.k='cont4' ON CONFLICT DO NOTHING;
INSERT INTO public.horarios_aula (professor_id,materia_id,turma_id,dia_semana,horario_id) SELECT p.id,m.id,t.id,v.d,v.h FROM (VALUES (0,'adm0','adm0',4,1),(0,'adm0','adm0',4,2),(1,'adm1','adm0',4,3),(1,'adm1','adm0',4,4),(2,'adm2','adm0',2,3),(2,'adm2','adm0',2,4),(0,'adm0','adm0',2,1),(0,'adm0','adm0',2,2),(1,'adm1','adm0',5,3),(1,'adm1','adm0',5,4),(2,'adm2','adm0',3,1),(2,'adm2','adm0',3,2),(0,'adm0','adm0',5,1),(0,'adm0','adm0',5,2),(1,'adm1','adm0',3,3),(1,'adm1','adm0',3,4),(2,'adm2','adm0',1,1),(2,'adm2','adm0',1,2),(0,'adm0','adm0',1,3),(0,'adm0','adm0',1,4),(3,'adm3','adm1',4,3),(3,'adm3','adm1',4,4),(4,'adm4','adm1',1,3),(4,'adm4','adm1',1,4),(1,'adm1','adm1',1,1),(1,'adm1','adm1',1,2),(3,'adm3','adm1',5,3),(3,'adm3','adm1',5,4),(4,'adm4','adm1',4,1),(4,'adm4','adm1',4,2),(1,'adm1','adm1',3,1),(1,'adm1','adm1',3,2),(3,'adm3','adm1',3,3),(3,'adm3','adm1',3,4),(4,'adm4','adm1',2,1),(4,'adm4','adm1',2,2),(1,'adm1','adm1',5,1),(1,'adm1','adm1',5,2),(3,'adm3','adm1',2,3),(3,'adm3','adm1',2,4),(6,'ped0','ped0',5,3),(6,'ped0','ped0',5,4),(7,'ped1','ped0',3,1),(7,'ped1','ped0',3,2),(8,'ped2','ped0',4,3),(8,'ped2','ped0',4,4),(6,'ped0','ped0',2,1),(6,'ped0','ped0',2,2),(7,'ped1','ped0',5,1),(7,'ped1','ped0',5,2),(8,'ped2','ped0',3,3),(8,'ped2','ped0',3,4),(6,'ped0','ped0',1,1),(6,'ped0','ped0',1,2),(7,'ped1','ped0',1,3),(7,'ped1','ped0',1,4),(8,'ped2','ped0',2,3),(8,'ped2','ped0',2,4),(6,'ped0','ped0',4,1),(6,'ped0','ped0',4,2),(9,'ped3','ped1',5,3),(9,'ped3','ped1',5,4),(10,'ped4','ped1',3,1),(10,'ped4','ped1',3,2),(7,'ped1','ped1',3,3),(7,'ped1','ped1',3,4),(9,'ped3','ped1',4,1),(9,'ped3','ped1',4,2),(10,'ped4','ped1',2,1),(10,'ped4','ped1',2,2),(7,'ped1','ped1',2,3),(7,'ped1','ped1',2,4),(9,'ped3','ped1',5,1),(9,'ped3','ped1',5,2),(10,'ped4','ped1',1,3),(10,'ped4','ped1',1,4),(7,'ped1','ped1',1,1),(7,'ped1','ped1',1,2),(9,'ped3','ped1',4,3),(9,'ped3','ped1',4,4),(0,'dir0','dir0',3,3),(0,'dir0','dir0',3,4),(3,'dir1','dir0',1,1),(3,'dir1','dir0',1,2),(3,'dir2','dir0',3,1),(3,'dir2','dir0',3,2),(1,'dir0','dir0',2,1),(1,'dir0','dir0',2,2),(1,'dir1','dir0',4,1),(1,'dir1','dir0',4,2),(2,'dir2','dir0',5,3),(2,'dir2','dir0',5,4),(1,'dir0','dir0',1,3),(1,'dir0','dir0',1,4),(2,'dir1','dir0',4,3),(2,'dir1','dir0',4,4),(2,'dir2','dir0',5,1),(2,'dir2','dir0',5,2),(0,'dir0','dir0',2,3),(0,'dir0','dir0',2,4),(3,'dir3','dir1',5,1),(3,'dir3','dir1',5,2),(5,'dir4','dir1',2,1),(5,'dir4','dir1',2,2),(1,'dir1','dir1',2,3),(1,'dir1','dir1',2,4),(3,'dir3','dir1',4,1),(3,'dir3','dir1',4,2),(4,'dir4','dir1',3,1),(4,'dir4','dir1',3,2),(2,'dir1','dir1',3,3),(2,'dir1','dir1',3,4),(4,'dir3','dir1',1,1),(4,'dir3','dir1',1,2),(4,'dir4','dir1',5,3),(4,'dir4','dir1',5,4),(4,'dir1','dir1',4,3),(4,'dir1','dir1',4,4),(3,'dir3','dir1',1,3),(3,'dir3','dir1',1,4),(7,'cont0','cont0',5,3),(7,'cont0','cont0',5,4),(9,'cont1','cont0',3,3),(9,'cont1','cont0',3,4),(8,'cont2','cont0',3,1),(8,'cont2','cont0',3,2),(8,'cont0','cont0',1,1),(8,'cont0','cont0',1,2),(8,'cont1','cont0',5,1),(8,'cont1','cont0',5,2),(8,'cont2','cont0',1,3),(8,'cont2','cont0',1,4),(6,'cont0','cont0',2,3),(6,'cont0','cont0',2,4),(7,'cont1','cont0',4,3),(7,'cont1','cont0',4,4),(8,'cont2','cont0',4,1),(8,'cont2','cont0',4,2),(7,'cont0','cont0',2,1),(7,'cont0','cont0',2,2),(10,'cont3','cont1',5,3),(10,'cont3','cont1',5,4),(11,'cont4','cont1',1,3),(11,'cont4','cont1',1,4),(10,'cont1','cont1',4,3),(10,'cont1','cont1',4,4),(10,'cont3','cont1',3,3),(10,'cont3','cont1',3,4),(11,'cont4','cont1',2,1),(11,'cont4','cont1',2,2),(9,'cont1','cont1',2,3),(9,'cont1','cont1',2,4),(10,'cont3','cont1',5,1),(10,'cont3','cont1',5,2),(11,'cont4','cont1',3,1),(11,'cont4','cont1',3,2),(7,'cont1','cont1',4,1),(7,'cont1','cont1',4,2),(9,'cont3','cont1',1,1),(9,'cont3','cont1',1,2)) v(pn,mk,tk,d,h) JOIN _p p ON p.n=v.pn JOIN _m m ON m.k=v.mk JOIN _t t ON t.k=v.tk;
INSERT INTO public.coordenadores (professor_id,cursos,valor_quinzenal) SELECT id, ARRAY['adm'], 600 FROM _p WHERE n=0;
INSERT INTO public.coordenadores (professor_id,cursos,valor_quinzenal) SELECT id, ARRAY['ped'], 600 FROM _p WHERE n=3;
INSERT INTO public.coordenadores (professor_id,cursos,valor_quinzenal) SELECT id, ARRAY['dir'], 600 FROM _p WHERE n=6;
INSERT INTO public.coordenadores (professor_id,cursos,valor_quinzenal) SELECT id, ARRAY['cont'], 600 FROM _p WHERE n=9;

INSERT INTO public.registros_ponto (professor_id,materia_id,turma_id,data,horarios,quantidade_horarios,carga_horaria,valor_total,observacao,status_aprovacao,aprovado_em,origem,retroativo,justificativa)
SELECT g.professor_id, g.materia_id, g.turma_id, d::date, g.hs, cardinality(g.hs), cardinality(g.hs)*50, cardinality(g.hs)*p.valor_hora_aula,
  NULL,
  CASE WHEN r < 0.04 THEN 'pendente' ELSE 'aprovado' END,
  CASE WHEN r < 0.04 THEN NULL ELSE (d::date + time '22:05') AT TIME ZONE 'America/Fortaleza' END,
  'seed', r < 0.04, CASE WHEN r < 0.04 THEN 'Esqueci de registrar no dia (dado fictício)' END
FROM generate_series('2026-11-03'::date, '2026-12-12'::date, '1 day') d
JOIN LATERAL (SELECT professor_id, materia_id, turma_id, array_agg(horario_id ORDER BY horario_id) hs FROM public.horarios_aula WHERE dia_semana = extract(dow from d)::int GROUP BY 1,2,3) g ON true
JOIN public.professores p ON p.id = g.professor_id
CROSS JOIN LATERAL (SELECT random() r) rr
WHERE d::date NOT IN ('2026-11-15','2026-11-20') AND random() > 0.07;


INSERT INTO public.escalas_administrativas (nome,dias_semana,entrada_prevista,saida_intervalo_prevista,retorno_intervalo_previsto,saida_prevista,intervalo_minutos)
VALUES ('Comercial (08h–17h)', ARRAY[1,2,3,4,5], '08:00','12:00','13:00','17:00',60),
       ('Noturno (13h–22h)', ARRAY[1,2,3,4,5], '13:00','17:00','18:00','22:00',60);
INSERT INTO public.funcoes_administrativas (nome,tipo,descricao) VALUES
 ('Secretária Acadêmica','administrativo','Atendimento e registros acadêmicos'),
 ('Auxiliar Financeiro','administrativo','Contas a pagar e receber'),
 ('Recepcionista','administrativo','Recepção e atendimento'),
 ('Auxiliar de Serviços Gerais','apoio','Limpeza e conservação'),
 ('Porteiro','apoio','Controle de acesso');

INSERT INTO public.funcionarios_administrativos (nome_completo,funcao_id,tipo_funcionario,salario_quinzenal,pin,pix,banco,agencia,conta,tipo_conta,escala_id,cpf) SELECT 'Débora Santos Lins',(SELECT id FROM public.funcoes_administrativas WHERE nome='Secretária Acadêmica'),'administrativo',1450,'1234','23430980500','Banco do Brasil','1234-0','86569-7','corrente',(SELECT id FROM public.escalas_administrativas ORDER BY nome ASC LIMIT 1),'88208121932';
INSERT INTO public.funcionarios_administrativos (nome_completo,funcao_id,tipo_funcionario,salario_quinzenal,pin,pix,banco,agencia,conta,tipo_conta,escala_id,cpf) SELECT 'Renato Farias Cunha',(SELECT id FROM public.funcoes_administrativas WHERE nome='Auxiliar Financeiro'),'administrativo',1300,'1234','13619399077','Banco do Brasil','3536-1','64948-9','corrente',(SELECT id FROM public.escalas_administrativas ORDER BY nome ASC LIMIT 1),'98543534607';
INSERT INTO public.funcionarios_administrativos (nome_completo,funcao_id,tipo_funcionario,salario_quinzenal,pin,pix,banco,agencia,conta,tipo_conta,escala_id,cpf) SELECT 'Kelly Cristina Prado',(SELECT id FROM public.funcoes_administrativas WHERE nome='Recepcionista'),'administrativo',1000,'1234','24751079956','Banco do Brasil','1409-1','80468-3','corrente',(SELECT id FROM public.escalas_administrativas ORDER BY nome DESC LIMIT 1),'84251354273';
INSERT INTO public.funcionarios_administrativos (nome_completo,funcao_id,tipo_funcionario,salario_quinzenal,pin,pix,banco,agencia,conta,tipo_conta,escala_id,cpf) SELECT 'José Raimundo Melo',(SELECT id FROM public.funcoes_administrativas WHERE nome='Auxiliar de Serviços Gerais'),'apoio',900,'1234','78498084105','Banco do Brasil','4845-2','44664-1','corrente',(SELECT id FROM public.escalas_administrativas ORDER BY nome ASC LIMIT 1),'18244935332';
INSERT INTO public.funcionarios_administrativos (nome_completo,funcao_id,tipo_funcionario,salario_quinzenal,pin,pix,banco,agencia,conta,tipo_conta,escala_id,cpf) SELECT 'Francisco Alves Neto',(SELECT id FROM public.funcoes_administrativas WHERE nome='Porteiro'),'apoio',950,'1234','48740164055','Banco do Brasil','1014-5','27146-4','corrente',(SELECT id FROM public.escalas_administrativas ORDER BY nome DESC LIMIT 1),'27868011254';

INSERT INTO public.registros_ponto_administrativo (funcionario_id,data,tipo_marcacao,horario_previsto,horario_real,diferenca_minutos,status,status_aprovacao)
SELECT f.id, d::date, m.tipo, m.prev, ((d::date + m.prev + make_interval(mins => m.dif)) AT TIME ZONE 'America/Fortaleza'), m.dif,
  CASE WHEN abs(m.dif) <= 5 THEN 'no_horario' WHEN m.dif > 5 AND m.dif < 30 AND m.tipo IN ('entrada_expediente','retorno_intervalo') THEN 'tolerancia'
       WHEN m.dif >= 30 AND m.tipo IN ('entrada_expediente','retorno_intervalo') THEN 'atraso' ELSE 'no_horario' END, 'aprovado'
FROM public.funcionarios_administrativos f
JOIN public.escalas_administrativas e ON e.id = f.escala_id
CROSS JOIN generate_series('2026-11-16'::date, '2026-12-12'::date, '1 day') d
CROSS JOIN LATERAL (VALUES
  ('entrada_expediente', e.entrada_prevista, (CASE WHEN random() < 0.08 THEN 35 ELSE floor(random()*12)::int - 4 END)),
  ('saida_intervalo', e.saida_intervalo_prevista, floor(random()*6)::int),
  ('retorno_intervalo', e.retorno_intervalo_previsto, floor(random()*8)::int - 2),
  ('saida_expediente', e.saida_prevista, floor(random()*10)::int)
) m(tipo, prev, dif)
WHERE extract(dow from d) BETWEEN 1 AND 5 AND d::date <> '2026-11-20' AND random() > 0.03;

INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260001','Júlia Silva Ferreira','98262045017','2000-04-22',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Júlia Silva Ferreira','20260001' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260002','Lucas Gabriel Oliveira Ferreira','86923226015','1997-12-11',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Lucas Gabriel Oliveira Ferreira','20260002' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260003','Larissa Lima Costa','21607337509','1999-04-08',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Lima Costa','20260003' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260004','Maria Eduarda Lima Rodrigues','54145868536','1995-02-09',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Maria Eduarda Lima Rodrigues','20260004' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260005','Ana Clara Carvalho Costa','01965569889','1996-07-19',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Ana Clara Carvalho Costa','20260005' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260006','Lucas Gabriel Costa Silva','60883561549','2004-06-22',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Lucas Gabriel Costa Silva','20260006' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260007','João Pedro Costa Nascimento','46564823665','2005-07-22',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'João Pedro Costa Nascimento','20260007' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260008','Felipe Sousa Carvalho','94680443600','2007-10-20',NULL,'adm',id,'ativo' FROM _t WHERE k='adm0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Felipe Sousa Carvalho','20260008' FROM _t WHERE k='adm0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260009','Camila Ferreira Almeida','77387214808','2005-11-20',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Camila Ferreira Almeida','20260009' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260010','Matheus Oliveira Lima','43320037994','2007-02-15',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Oliveira Lima','20260010' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260011','Larissa Carvalho Lima','67632016309','1997-12-17',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Carvalho Lima','20260011' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260012','Gabriel Silva Nascimento','31727889541','2007-08-20',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Gabriel Silva Nascimento','20260012' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260013','Felipe Nascimento Rodrigues','87277434897','2002-11-08',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Felipe Nascimento Rodrigues','20260013' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260014','Beatriz Almeida Oliveira','43455812228','1998-07-23',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Almeida Oliveira','20260014' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260015','Ana Clara Lima Oliveira','66587603653','2001-10-23',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Ana Clara Lima Oliveira','20260015' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260016','Maria Eduarda Carvalho Rodrigues','70546688985','1998-08-08',NULL,'adm',id,'ativo' FROM _t WHERE k='adm1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Maria Eduarda Carvalho Rodrigues','20260016' FROM _t WHERE k='adm1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260017','Beatriz Rodrigues Almeida','06562729882','1995-07-19',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Rodrigues Almeida','20260017' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260018','Pedro Henrique Silva Oliveira','62720465372','2002-06-11',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Pedro Henrique Silva Oliveira','20260018' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260019','Larissa Costa Rodrigues','41708053131','2007-11-02',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Costa Rodrigues','20260019' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260020','Maria Eduarda Lima Lima','09232719371','2002-12-09',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Maria Eduarda Lima Lima','20260020' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260021','Matheus Sousa Carvalho','91241904979','2005-07-13',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Sousa Carvalho','20260021' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260022','Felipe Lima Oliveira','93149190568','2003-07-22',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Felipe Lima Oliveira','20260022' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260023','Matheus Oliveira Nascimento','50671657232','2001-03-24',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Oliveira Nascimento','20260023' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260024','Júlia Costa Carvalho','87769453160','1999-08-08',NULL,'ped',id,'ativo' FROM _t WHERE k='ped0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Júlia Costa Carvalho','20260024' FROM _t WHERE k='ped0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260025','Gabriel Carvalho Carvalho','65075273513','2007-05-11',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Gabriel Carvalho Carvalho','20260025' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260026','Beatriz Carvalho Costa','80831367865','2007-04-23',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Carvalho Costa','20260026' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260027','Gabriel Almeida Almeida','01436349508','2002-09-17',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Gabriel Almeida Almeida','20260027' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260028','Matheus Rodrigues Nascimento','55744431390','2000-02-24',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Rodrigues Nascimento','20260028' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260029','Júlia Sousa Lima','37498941325','1999-04-12',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Júlia Sousa Lima','20260029' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260030','Ana Clara Costa Silva','82400842736','1996-01-19',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Ana Clara Costa Silva','20260030' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260031','Beatriz Almeida Almeida','75204711600','2002-02-19',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Almeida Almeida','20260031' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260032','Camila Silva Sousa','29413186901','2004-10-08',NULL,'ped',id,'ativo' FROM _t WHERE k='ped1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Camila Silva Sousa','20260032' FROM _t WHERE k='ped1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260033','Júlia Rodrigues Almeida','74964990990','2006-02-25',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Júlia Rodrigues Almeida','20260033' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260034','Lucas Gabriel Lima Costa','12328120644','2002-12-20',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Lucas Gabriel Lima Costa','20260034' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260035','Gabriel Costa Silva','34471349333','2001-02-18',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Gabriel Costa Silva','20260035' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260036','Lucas Gabriel Sousa Costa','21024994724','1996-08-23',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Lucas Gabriel Sousa Costa','20260036' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260037','Beatriz Rodrigues Costa','88771906550','2004-05-01',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Rodrigues Costa','20260037' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260038','João Pedro Lima Carvalho','90490278736','1999-03-19',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'João Pedro Lima Carvalho','20260038' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260039','Larissa Almeida Oliveira','75655125676','2006-08-10',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Almeida Oliveira','20260039' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260040','Camila Rodrigues Nascimento','07154516852','1995-11-28',NULL,'dir',id,'ativo' FROM _t WHERE k='dir0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Camila Rodrigues Nascimento','20260040' FROM _t WHERE k='dir0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260041','Júlia Almeida Rodrigues','03859770349','1999-09-05',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Júlia Almeida Rodrigues','20260041' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260042','Beatriz Almeida Almeida','10932480845','2001-02-08',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Almeida Almeida','20260042' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260043','João Pedro Almeida Oliveira','27484677361','2002-09-05',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'João Pedro Almeida Oliveira','20260043' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260044','Larissa Lima Carvalho','82146584033','1999-12-10',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Lima Carvalho','20260044' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260045','Pedro Henrique Carvalho Almeida','27875588600','2002-06-28',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Pedro Henrique Carvalho Almeida','20260045' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260046','Lucas Gabriel Lima Carvalho','63605766277','2002-01-05',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Lucas Gabriel Lima Carvalho','20260046' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260047','Júlia Carvalho Ferreira','17187026200','1996-08-26',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Júlia Carvalho Ferreira','20260047' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260048','Beatriz Ferreira Carvalho','61586578081','2004-02-08',NULL,'dir',id,'ativo' FROM _t WHERE k='dir1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Ferreira Carvalho','20260048' FROM _t WHERE k='dir1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260049','Camila Costa Lima','16117240074','2000-01-10',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Camila Costa Lima','20260049' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260050','Matheus Ferreira Rodrigues','23869222190','2004-07-20',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Ferreira Rodrigues','20260050' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260051','Camila Lima Almeida','92374740757','1999-11-18',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Camila Lima Almeida','20260051' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260052','Ana Clara Oliveira Almeida','59464743670','2002-02-08',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Ana Clara Oliveira Almeida','20260052' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260053','Larissa Carvalho Ferreira','94406409017','2004-12-16',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Carvalho Ferreira','20260053' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260054','Beatriz Lima Carvalho','53394210401','2007-08-02',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Beatriz Lima Carvalho','20260054' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260055','Pedro Henrique Ferreira Sousa','14562328517','2003-09-09',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Pedro Henrique Ferreira Sousa','20260055' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260056','Ana Clara Costa Almeida','45171236852','2000-02-26',NULL,'cont',id,'ativo' FROM _t WHERE k='cont0';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Ana Clara Costa Almeida','20260056' FROM _t WHERE k='cont0';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260057','Larissa Silva Costa','81754965172','2005-04-16',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Silva Costa','20260057' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260058','Maria Eduarda Carvalho Nascimento','59317461298','1995-01-10',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Maria Eduarda Carvalho Nascimento','20260058' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260059','Gabriel Oliveira Oliveira','38267586920','2006-12-05',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Gabriel Oliveira Oliveira','20260059' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260060','Larissa Oliveira Almeida','96405377300','2000-02-22',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Larissa Oliveira Almeida','20260060' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260061','Matheus Nascimento Ferreira','06431713982','1995-01-26',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Nascimento Ferreira','20260061' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260062','Matheus Lima Sousa','93183933500','2007-03-26',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Lima Sousa','20260062' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260063','Pedro Henrique Silva Costa','22842102010','2000-04-19',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Pedro Henrique Silva Costa','20260063' FROM _t WHERE k='cont1';
INSERT INTO public.alunos (matricula,nome,cpf,data_nascimento,email,curso_id,turma_id,situacao) SELECT '20260064','Matheus Silva Sousa','40268117780','2007-06-17',NULL,'cont',id,'ativo' FROM _t WHERE k='cont1';
INSERT INTO public.turma_alunos (turma_id,nome,matricula) SELECT id,'Matheus Silva Sousa','20260064' FROM _t WHERE k='cont1';
UPDATE public.registros_ponto SET status_aprovacao='pendente', aprovado_em=NULL, retroativo=true, justificativa='Esqueci de registrar no dia (dado fictício)'
WHERE id IN (SELECT id FROM public.registros_ponto WHERE data >= '2026-12-01' ORDER BY md5(id::text) LIMIT 12);
UPDATE public.registros_ponto_administrativo SET diferenca_minutos=40, horario_real=horario_real + make_interval(mins => 40 - diferenca_minutos), status='atraso', justificativa='Trânsito (dado fictício)'
WHERE id IN (SELECT id FROM public.registros_ponto_administrativo WHERE tipo_marcacao='entrada_expediente' ORDER BY md5(id::text) LIMIT 8);
COMMIT;
