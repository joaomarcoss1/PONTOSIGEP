# Folha de pagamento
- [x] Cadastrar CEJUSC para Suelen com seis horas fixas recorrentes desde outubro de 2026 e incluir nas folhas docente e unificada; cadastro confirmado no banco e oito testes de cálculo aprovados.
- [x] Conciliar aulas, parcelas fixas e coordenação nas folhas docente e unificada; distinguir as parcelas na prévia e nas exportações.
- [x] Preservar todos os pagamentos existentes e manter a folha unificada disponível.
- [x] Conferir a planilha de setembro contra os registros reais, sem modificar registros financeiros.
- [ ] Conferir a geração de PDF e Excel na área administrativa com uma sessão autorizada (bloqueio: não há sessão de administrador disponível para este teste).

# Visibilidade dos dados
- [x] Conferir no banco os cadastros, registros e folhas do administrativo/apoio sem alterar dados.
- [x] Corrigir consultas de colunas inexistentes que ocultavam funcionários, folha, professores e relatórios.
- [x] Trocar exclusão de funcionário por desativação para preservar seus pontos e folhas vinculados.
- [x] Listar todos os pontos docentes no relatório e na auditoria, sem corte nos primeiros 1.000 registros.
- [ ] Validar as telas administrativas com sessão de administrador (bloqueio: não há conta vinculada para acesso autorizado nesta sessão).

# Grade e ponto docente
- [x] Transferir Fundamentos da Educação Inclusiva para Milena Silva e Extensão do 3º e 7º períodos de Pedagogia para Tercilia, preservando o histórico de Cristiane.
- [x] Exibir no ponto os horários do turno definido na grade, sem classificar automaticamente toda disciplina prática como vespertina.
# F6 + F7 — Protocolos acadêmicos e documentos com assinatura
- [x] Migrations A–D (papéis, alunos/setores, protocolos com os 6 tipos, documentos/assinatura/validação), aditivas e idempotentes; cenário completo de fluxos, RLS e permissões testado em Postgres local (PGlite).
- [x] AuthContext com papéis/setores/aluno; login não derruba quem não é admin; rotas por papel.
- [x] Central do Aluno: entrada, primeiro acesso, novo protocolo (assistente com anexos e rascunho), acompanhamento, pendências, cancelamento, documentos e perfil.
- [x] Equipe: fila por setor/curso, análise e tramitação com campos da etapa, assinaturas com reautenticação, PDF determinístico com QR e manifesto.
- [x] Validação pública /validar com selo e comparação de SHA-256.
- [x] Admin › Secretaria: protocolos, alunos (importação CSV/XLSX), equipe e setores, tipos, documentos emitidos, links/QR.
- [x] Testes Vitest das bibliotecas puras (cpf, prazos, número, validação, horas AC, código, máscaras, renderPdf, importação).
- [x] Migrations A–D aplicadas em produção em 05/11/2026 e registradas em supabase_migrations.schema_migrations (schema conferido antes, sem conflitos).
- [x] Verificação em produção: aluno A só vê o próprio protocolo; coordenação de ped não vê nem tramita protocolo de dir; anon só executa documento_validar; nenhum dado de teste ficou gravado.
- [ ] Conferir em Auth se a confirmação de e-mail está ligada (a tela trata os dois casos).
- [ ] Regenerar os tipos do Supabase no Lovable e trocar `academicoDb` por `supabase`.
- [x] Bucket justificativas privado e leitura de coordenadores restrita ao admin (migration 20261105130000, aplicada).
- [ ] Merge no main (autorizado; push bloqueado pela ferramenta, rodar o comando manualmente se preciso).
