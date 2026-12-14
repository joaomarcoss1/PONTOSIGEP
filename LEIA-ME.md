# Sistema SIGEP — Ponto Digital, Folha e SIGEP Conecta (sem dados)

Pacote com o **sistema completo, sem nenhum dado**: nenhum professor, aluno,
funcionário, ponto, protocolo, documento, evento, senha, PIN ou chave.

Versão do código: commit `e2c9396` (a mesma publicada em pontosigep.vercel.app).
Estrutura do banco: extraída do banco em produção em 14/12/2026.

## O que tem aqui

| Pasta / arquivo | Conteúdo |
|---|---|
| `src/` | Aplicação web (React + Vite + TypeScript): Ponto Digital, área administrativa, folha de pagamento, coordenação, permutas, provas e o portal do aluno **SIGEP Conecta** (protocolos, documentos com assinatura, eventos com Pix). |
| `supabase/functions/` | Funções do servidor (Edge Functions): registrar-ponto, aprovar-registro, check-faltas, coord-anexo-url, create-admin, prova-enviar, prova-checklist, prova-gerar, send-push, vapid-public-key. |
| `supabase/config.toml` | Configuração das funções (troque `project_id` pelo do seu projeto). |
| `banco/estrutura.sql` | **Estrutura completa do banco, sem registros**: 55 tabelas, 154 funções, chaves e índices, 17 gatilhos, segurança por linha e 94 regras de acesso, permissões, 8 pastas de arquivos (vazias) e 2 rotinas agendadas. |
| `vercel.json` | Rotas e cache para hospedagem na Vercel. |
| `.env.example` | Modelo das variáveis de ambiente (sem valores). |

O histórico de migrações (`supabase/migrations`) **não foi incluído** de
propósito: as migrações antigas continham dados reais de professores. O arquivo
`banco/estrutura.sql` substitui todas elas com a estrutura atual.

## Como instalar do zero

1. **Banco (Supabase)**
   1. Crie um projeto no Supabase.
   2. Em *Database → Extensions*, ative **pg_cron** e **pg_net**.
   3. Em *SQL Editor*, rode o arquivo `banco/estrutura.sql` inteiro.
      Ele foi testado num banco vazio e roda sem erros.

2. **Funções do servidor**
   1. Troque `project_id` em `supabase/config.toml`.
   2. Publique as funções: `supabase functions deploy --project-ref SEU_PROJECT_ID`.
   3. Cadastre os segredos (Supabase → Edge Functions → Secrets):
      `VAPID_PUBLIC_KEY`, `VAPID_PRIVATE_KEY`, `VAPID_SUBJECT` (notificações) e
      `CRON_SECRET` (rotina de faltas). As variáveis `SUPABASE_*` já vêm do Supabase.

3. **Aplicação web**
   1. Copie `.env.example` para `.env` e preencha com a URL e a chave pública do projeto.
   2. `npm install`, depois `npm run build` (ou `npm run dev` para testar).
   3. Na Vercel: importe o repositório e cadastre as mesmas três variáveis `VITE_*`.

4. **Primeiro acesso**
   - Crie o primeiro administrador pela função `create-admin` (ou cadastre um
     usuário no Supabase Auth e dê a ele o papel `admin` na tabela `user_roles`).
   - Depois, pela própria área administrativa: cursos e turmas, matérias,
     professores (com CPF e PIN), grade de horários, funcionários do
     administrativo/apoio, tipos de protocolo, modelos de documento, e-mail
     (chave do Resend) e dados do Pix.

## Observações

- Sem dados, o sistema abre vazio: tipos de protocolo, modelos de documento,
  setores e configurações (raio do GPS, e-mail, Pix) precisam ser cadastrados
  na área administrativa.
- Os únicos CPFs/matrículas que aparecem no código são **fictícios**, usados
  nos testes automáticos e na prévia dos modelos de documento.
