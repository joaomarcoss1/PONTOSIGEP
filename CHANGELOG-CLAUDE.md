# Changelog — correções aplicadas (SIGEP Ponto Digital)

Este arquivo documenta tudo que foi corrigido nesta rodada, a partir do relatório de
auditoria completa entregue anteriormente. Todas as mudanças SQL foram testadas de
ponta a ponta contra um Postgres 16 real (as 26 migrations aplicadas em sequência,
mais testes funcionais de cada fluxo crítico) antes da entrega — não são apenas
revisão de código, foram executadas e verificadas.

## Como aplicar

1. **Banco de dados**: a nova migration `supabase/migrations/20260624000000_security_hardening.sql`
   precisa ser aplicada ao seu projeto Supabase (`supabase db push` ou colar no SQL
   Editor). Ela é aditiva/idempotente — não apaga dados, só re-cria funções e ajusta
   permissões/RLS.
2. **Storage**: o bucket `justificativas` passa a ser **privado**. Isso é automático
   na migration; nenhuma ação manual necessária.
3. **Edge Functions**: `registrar-ponto` foi atualizada (não compara mais PIN em
   texto puro) e uma nova função `coord-anexo-url` foi criada — faça o deploy de
   ambas (`supabase functions deploy registrar-ponto coord-anexo-url`).
4. **Frontend**: `npm install` (uma dependência `xlsx` foi removida) e `npm run build`
   normalmente.

## Segurança (achados críticos do relatório anterior)

- **PIN deixou de ser armazenado em texto puro.** Hash via `pgcrypto` (bcrypt),
  aplicado automaticamente por trigger sempre que um PIN é criado/alterado — os
  formulários de admin continuam exatamente iguais, não precisam mudar nada.
- **Bloqueio por tentativas**: 5 PINs errados seguidos bloqueiam a credencial por 15
  minutos (`professores`/`funcionarios_administrativos`). Testado ao vivo: 5 erros →
  bloqueado; PIN correto durante o bloqueio também é rejeitado; redefinir o PIN
  destrava automaticamente.
  - Detalhe técnico relevante: a primeira versão dessa lógica tinha um bug real que só
    apareceu no teste com banco de dados de verdade — o `UPDATE` que incrementava as
    tentativas era desfeito pelo `ROLLBACK` do próprio erro "credenciais inválidas"
    (mesma transação). Corrigido usando uma conexão de loopback (`dblink`) para que o
    contador sobreviva ao rollback — e de forma *best-effort*: se `dblink` não puder
    ser habilitado no seu projeto, a validação do PIN continua 100% correta, só o
    bloqueio por tentativas fica inativo.
- **`get_historico_professor` não validava PIN nenhum** — era o achado mais crítico
  do relatório (vazava histórico e valores pagos de qualquer professor bastando saber
  o UUID). Agora exige PIN, igual às outras funções da família. Isso mudou a UX de
  "ver histórico" em `BaterPonto.tsx`: antes aparecia assim que o professor era
  selecionado, agora aparece só depois que o PIN é digitado (com debounce de 500ms
  para não gastar tentativas a cada tecla).
- **`permuta_aprovar` não tinha checagem de admin nem PIN**, e nunca tinha recebido
  `GRANT`/`REVOKE` — ficava executável por `anon` por padrão. Corrigido: agora exige
  `has_role(admin)`, e o acesso de `anon` foi revogado explicitamente (**atenção**: a
  forma ingênua `REVOKE ... FROM PUBLIC` não bastou — testei e confirmei que o
  Supabase concede `EXECUTE` a `anon`/`authenticated` diretamente via privilégios
  padrão do projeto, não via `PUBLIC`; a revogação precisa nomear `anon`
  explicitamente, como o restante do projeto já fazia em outras migrations). Também
  corrigi um bug de cálculo nessa função: o valor pago dividia por 60 incorretamente
  em vez de usar `quantidade_horarios × valor_hora_aula` como em todo o resto do
  sistema.
- **`_backup_registros_ponto_sigep`** (a única tabela sem RLS do projeto) agora tem
  RLS habilitado, admin-only.
- **`vw_ajustes_pagamento`** (view que ignorava o RLS de `registros_ponto`/
  `professores`) teve o acesso de `authenticated`/`anon` revogado — ela não é usada
  por nenhuma tela do app, só existia para conferência manual.
- **Bucket `justificativas` (anexos de ponto retroativo) era público** — qualquer um
  com o link baixava o arquivo sem checar RLS. Agora é privado; a visualização usa
  URL assinada de 5 minutos (`src/lib/attachments.ts` no painel admin; uma nova Edge
  Function `coord-anexo-url` faz o mesmo para a tela de Coordenação, que não usa
  sessão real do Supabase Auth).
- **`coord_professor_update`** (coordenador altera o valor da hora-aula de um
  professor) agora registra em `payroll_adjustment_audit_logs`, como todo o resto da
  folha já fazia.
- PIN parou de ser buscado do servidor nas telas de admin (`Professores.tsx`,
  `Administrativo.tsx`, `Relatorios.tsx`, `FolhaPagamento.tsx`, `FolhaAdministrativo.tsx`):
  as listagens agora pedem só as colunas necessárias (nunca `pin`), e uma nova coluna
  gerada `tem_pin` (boolean) substitui a antiga checagem `p.pin && ...`. Os campos de
  PIN nos formulários de edição viraram `type="password"` e começam em branco
  (deixar em branco ao editar mantém o PIN atual).
- **Bug real de migration encontrado e corrigido**: o arquivo
  `20260616001454_...sql` tinha marcadores de bloco de código Markdown
  ( ` ```sql ` / ` ``` ` ) colados literalmente dentro do `.sql`, o que quebraria a
  aplicação da migration via `psql`/Supabase CLI. Removido.

## Correção de bugs de folha de pagamento

- `RegistrosDocentes.tsx`: editar os horários de um registro agora recalcula
  `valor_total` (antes ficava desatualizado) e usa a duração configurável
  (`minutos_por_horario`) em vez de `50` fixo no código.
- `FeriadosAjustes.tsx`: removida a recomputação de `valor_total`/`carga_horaria`
  feita no navegador logo após gerar registros (redundante — as funções do banco já
  calculam certo). O botão "Recalcular ajustes de pagamento" agora chama a RPC
  `recalcular_ajustes_pagamento` (já existia no banco, criada em uma migration
  anterior, mas nunca estava sendo usada pelo front — o front ainda fazia N updates
  paralelos manualmente).

## Estrutura / limpeza de código

- Nova lib compartilhada `src/lib/exportSigep.ts` para geração de PDF/Excel com a
  identidade visual da SIGEP — `FolhaPagamento.tsx` foi migrada para usá-la,
  eliminando ~350 linhas duplicadas (4 funções quase idênticas viraram 2 chamadas
  parametrizadas). O padrão está pronto para estender aos outros pontos de geração
  (`FolhaAdministrativo.tsx`, `Administrativo.tsx`, `Coordenador.tsx`) que não foram
  tocados nesta rodada para não arriscar regressão visual sem poder testar
  visualmente.
- `JuncoesDisciplinas.tsx` e `JuncoesTurmas.tsx` (~95% duplicadas) viraram wrappers
  finos sobre um componente genérico novo, `src/components/juncoes/JuncaoManager.tsx`.
- Removidos: `src/pages/Index.tsx` (placeholder do Lovable, nunca usado),
  o componente `TabFolha` morto dentro de `Administrativo.tsx` (~180 linhas,
  substituído por `FolhaAdministrativo.tsx` mas nunca removido), e a dependência
  `xlsx` duplicada (o projeto usa `xlsx-js-style`, que já inclui tudo).

## Responsividade / design / interações

- `useConfirm()` (novo hook, `src/hooks/useConfirm.tsx`): substitui o `window.confirm()`
  nativo por um diálogo consistente com o design do app, aplicado nas ações de
  excluir de `Professores.tsx`, `Materias.tsx`, `Turmas.tsx`, `JuncaoManager.tsx`,
  `RegistrosDocentes.tsx` e `Administrativo.tsx` (funcionários).
- `ListSkeleton` (novo componente, `src/components/ListSkeleton.tsx`): estado de
  carregamento consistente, aplicado nas mesmas telas acima (antes não mostravam
  nada enquanto os dados carregavam).
- `FolhaPagamento.tsx`: a tabela de preview não tinha versão mobile (diferente de
  `FolhaAdministrativo.tsx`, que já tinha). Adicionado o mesmo padrão de cards para
  telas pequenas.
- `Dashboard.tsx`: o polling de 60s agora pausa com a aba em segundo plano e força
  uma atualização ao voltar para a aba, em vez de continuar batendo no banco à toa.

## O que ficou fora do escopo desta rodada (documentado para transparência)

- Extensão do `lib/exportSigep.ts` para `FolhaAdministrativo.tsx`, `Administrativo.tsx`
  (aba Relatórios) e `Coordenador.tsx` — o padrão já existe, só falta portar.
- `window.confirm()`/`window.prompt()` ainda aparecem em alguns fluxos secundários
  (ex.: `FeriadosAjustes.tsx` cancelamento de ajuste).
- TypeScript `strict`/`noImplicitAny` continuam desligados (mudança de escopo maior,
  tocaria centenas de linhas).
- Não foram criados módulos financeiros novos (contas a pagar/receber, fluxo de
  caixa, conciliação bancária) — como combinado, o foco foi corrigir e polir o que já
  existe.

---

# Rodada 2 — Redesign premium (design, animações, interatividade)

Segunda rodada, a partir do pedido de "reestruturação e melhoria completa do
design... premium, com animações e interatividade... profissional, sofisticado e
elegante". Diferente da rodada 1 (correções), aqui o trabalho foi validado
**visualmente** — subi o servidor de desenvolvimento e usei Playwright/Chromium
(já disponíveis neste ambiente) para renderizar e capturar screenshots reais de
cada tela antes/depois, em vez de confiar só na leitura do código.

## Decisão de direção

Mantive a identidade institucional da SIGEP (verde/dourado, já usada em todos os
documentos oficiais gerados pelo sistema) como base, e elevei a **execução** ao
redor dela — tipografia editorial (Playfair Display para títulos, mantendo Plus
Jakarta Sans para UI), profundidade (glassmorphism, sombras em camadas, glow
colorido), gradientes mesh animados e micro-interações consistentes — em vez de
trocar a marca por uma paleta genérica. Se a intenção era outra (rebranding
completo), é só pedir.

## Sistema de design (`src/index.css`, `tailwind.config.ts`)

- Nova camada de tokens: `--primary-deep`, `--gold`/`--gold-glow`,
  `--shadow-premium`, `--shadow-glow-primary`, `--shadow-glow-gold`,
  `--gradient-mesh` (o painel verde-com-toques-dourados usado nos heros),
  `--gradient-gold-line` (divisor fino dourado).
- Fonte de destaque `font-display` (Playfair Display, serifada) para títulos —
  antes só existia Plus Jakarta Sans para tudo.
- Utilitários novos: `.mesh-hero`, `.noise-overlay` (textura de grão sutil),
  `.orb` (blobs flutuantes desfocados), `.premium-card` (glass + friso dourado +
  sombra em camadas), `.btn-premium` (glow + elevação no hover), `.input-premium`
  (anel de foco dourado), `.text-shimmer-gold`, `.lift-hover`, `.gold-divider`.
- Novas animações: `float`, `float-slow`, `gradient-x`, `glow-pulse`,
  `shimmer-sweep`, `scale-in`, easing `ease-premium` (`cubic-bezier(0.16,1,0.3,1)`,
  a curva usada em quase toda transição nova).

## Telas públicas (professor/coordenação) — redesign completo

- **`HeroPanel`** (novo componente, `src/components/bater-ponto/HeroPanel.tsx`):
  painel de marca para telas largas — gradiente mesh animado, orbes flutuantes,
  relógio ao vivo, headline editorial com destaque dourado, nota de confiança.
  Reutilizável via props (`eyebrow`, `heading`, `description`, `note`, `noteIcon`).
- **`BaterPonto.tsx`**: no desktop, o formulário era só um card centralizado
  flutuando num mar de espaço vazio — agora é um layout dividido em duas colunas
  (`HeroPanel` + formulário), com o card do formulário em `.premium-card` e botão
  de registrar em `.btn-premium`.
- **`Login.tsx`**, **`CoordenadorLogin.tsx`**, **`Permuta.tsx`**: mesmo tratamento
  de duas colunas com `HeroPanel` (copy própria por tela), cards premium,
  transições de estado (`AnimatePresence`) entre login/esqueci-senha/confirmação.
- **`NotFound.tsx`**: era o placeholder padrão do Lovable, em inglês
  ("Oops! Page not found"), destoando do resto do app em português — reescrito
  com o mesmo `mesh-hero`, número 404 em shimmer dourado, mensagem em PT-BR.

## Painel administrativo

- **`AdminLayout.tsx`**: achado estrutural relevante — o painel admin **não tinha
  sidebar em telas grandes**, só um menu hambúrguer (drawer) igual ao mobile,
  mesmo em desktop. Adicionada uma sidebar persistente (`lg+`) com gradiente
  institucional, indicador de item ativo animado (`layoutId` do framer-motion,
  barra dourada que desliza entre itens) e rodapé com "Sair". O drawer mobile e a
  barra inferior de navegação (telas pequenas) continuam exatamente como antes.
- **`Dashboard.tsx`**: cards de KPI ganharam cor própria por categoria (chips com
  gradiente sutil — verde para professores, laranja para matérias, âmbar para
  turmas etc.), números em `font-display`, `.lift-hover` nos cards de gráfico, e
  os dois botões de ação rápida ganharam glow colorido (`--shadow-glow-primary`/
  `--shadow-glow-gold`) em vez de sombra genérica.
- Varredura de tipografia: título principal (`text-2xl font-bold` →
  `text-2xl font-display font-bold`) aplicado consistentemente em Professores,
  Matérias, Turmas, Registros, Relatórios, Folha de Pagamento, Feriados/Ajustes,
  Configurações e Administrativo — mesma identidade editorial em todo o painel.
- `ThemeToggle`: ícone sol/lua agora anima (rotação + fade) na troca em vez de
  trocar instantaneamente.
- `Button` (componente base do design system): variante padrão ganhou elevação
  sutil no hover (`hover:shadow-md hover:-translate-y-px`) — beneficia todo botão
  primário do app automaticamente, sem precisar tocar em cada tela.
- Spinner de carregamento global (`PageFallback` em `App.tsx`): trocado de um
  círculo girando simples para um spinner em camadas (trilha + arco + pulso).

## Verificação visual (não só leitura de código)

Capturei screenshots reais via Playwright em mobile (390px) e desktop (1440–1680px)
de: Bater Ponto, Login, Login (esqueci senha), Coordenador Login, Permuta,
Dashboard, Professores e 404 — antes e depois de cada mudança relevante, incluindo
dois bugs visuais pegos só por causa disso: um card com `FOR UPDATE` mal posicionado
(não é bug visual, é da rodada 1) e um layout desktop que "esticava" o card mobile
em vez de ocupar o espaço com conteúdo de verdade. As páginas administrativas que
dependem de dados reais (gráficos do Dashboard, listas) não puderam ser
verificadas com dados de verdade neste ambiente (a rede para o Supabase real não
está acessível aqui), mas a estrutura, o layout e os estados vazios/carregando
foram confirmados visualmente.

## O que ficou fora desta rodada de design

- Páginas administrativas de CRUD mais densas (Materias, Turmas, GradeHorarios,
  Registros, FolhaPagamento, Administrativo, Configuracoes, Relatorios,
  FeriadosAjustes, Coordenador) receberam a tipografia e os tokens globais
  (que já elevam cards, botões, inputs automaticamente por herdarem do design
  system), mas não passaram por um redesenho estrutural individual como
  BaterPonto/Login/Dashboard — o padrão está pronto (`HeroPanel`, `.premium-card`,
  `.btn-premium`, `ListSkeleton`, `useConfirm`) para estender a qualquer uma
  delas quando fizer sentido.
- Gráficos do Dashboard (Recharts) mantêm o estilo padrão da biblioteca — dá para
  aplicar a paleta dourada/verde e tooltips customizados se quiser ir além.
- Não adicionei modo de alto contraste nem uma segunda paleta alternativa —
  só o par claro/escuro que já existia, com os novos tokens espelhados em ambos.

## Rodada 3 — Módulo de Provas (envio, checklist e geração personalizada)

Nova funcionalidade completa: professores enviam a prova em PDF para impressão,
o sistema valida automaticamente contra o modelo padrão da SIGEP e, uma vez
aprovada, gera uma cópia personalizada por aluno da turma (nome inserido
automaticamente), além de um PDF único para impressão em lote.

### Banco de dados (`supabase/migrations/20260626000000_provas.sql`)
- `prova_modelos` — modelo padrão (checklist em JSON, campos/âncoras para
  auto-inserção, arquivo de referência), com `ativo` controlando qual modelo
  é aplicado nas validações.
- `turma_alunos` — lista de alunos (nome + matrícula) por turma.
- `provas` — cada envio do professor, com `status` (aprovada/rejeitada/cancelada)
  e o resultado do checklist gravado (quesito a quesito).
- `prova_geracoes` / `prova_geracao_arquivos` — lotes de geração e os arquivos
  individuais/em lote gerados para cada turma.
- `provas_audit_logs` — trilha de auditoria de envios e gerações.
- RLS em todas as tabelas (só admin lê/escreve diretamente; o professor só
  interage via Edge Functions com a service role — mesmo padrão de
  `registrar-ponto`). Três buckets de Storage privados
  (`provas-modelos`, `provas-envios`, `provas-geradas`) com policies restritas
  por caminho/tipo/tamanho.
- `app_settings.data.provas` guarda a janela de ativação (`ativo`,
  `data_inicio`, `data_fim`) — mesmo padrão já usado para geofence, horários
  etc. Testado end-to-end contra um Postgres 16 local com as 27 migrations
  aplicadas em sequência (incluindo esta).

### Motor de validação (checklist) e geração de PDF
- `supabase/functions/_shared/checklist.ts` — motor de regras (texto
  obrigatório, presença de padrão via regex, soma de pontuação das questões
  etc.), com o checklist padrão calibrado a partir do modelo oficial
  "Modelo_de_PROVA_SIGEP_2026.2.docx" enviado pela SIGEP (cabeçalho
  institucional, tabela Curso/Disciplina/Período/Data/Avaliação/Professor,
  bloco de INSTRUÇÕES, questões numeradas "Nª Questão (X,X ponto)" somando
  10,0). Testado com o texto real extraído do modelo (aprova a prova real e
  bloqueia corretamente quando falta o cabeçalho, quando a pontuação não bate
  ou quando falta o bloco de instruções — cada falha aponta o quesito exato).
- `supabase/functions/_shared/pdfEngine.ts` — leitura de texto/posições do PDF
  (via `unpdf`, build de `pdfjs` para runtimes serverless/edge) e overlay/merge
  de PDFs (via `pdf-lib`). A inserção de cada campo (professor, curso,
  disciplina, período, data, avaliação e nome do aluno) localiza a posição do
  rótulo correspondente no PDF enviado pelo professor e sobrepõe o valor
  autoritativo vindo do formulário/banco — corrigindo automaticamente qualquer
  divergência do que o professor digitou manualmente no arquivo.
- **Observação técnica importante:** o `pdfjs` desanexa (`detach`) o buffer do
  PDF original ao extrair o texto — se reutilizado ingenuamente, quebraria a
  geração em lote (cada aluno reaproveita os mesmos bytes originais). Isso foi
  pego durante os testes locais (não em produção) e corrigido clonando os
  bytes antes de cada extração.

### Edge Functions
- `prova-checklist` — valida um PDF já enviado ao bucket, sem criar registro
  (usado para feedback imediato no formulário do professor).
- `prova-enviar` — fluxo completo do professor: valida PIN (`_prof_validate`,
  mesmo padrão de bloqueio por tentativas do resto do sistema), confere a
  janela de ativação, roda o checklist e só grava a prova como `aprovada` se
  passar em tudo; se falhar, remove o arquivo enviado e retorna a mensagem do
  quesito que bloqueou.
- `prova-gerar` — exclusiva do admin (JWT + `has_role admin`): busca os
  alunos ativos da turma, gera uma cópia personalizada por aluno, um PDF único
  em lote, e grava tudo em `prova_geracoes`/`prova_geracao_arquivos`.

### Frontend
- `/enviar-prova` — tela do professor (PIN-gated, mesmo padrão de
  Bater Ponto), com `HeroPanel` dedicado, seleção de disciplina/turma
  filtrada pelo professor, upload do PDF com validação em tempo real
  (checklist quesito a quesito, com bloqueio visual do envio até corrigir) e
  histórico "Minhas provas enviadas".
- `/admin/provas` — nova seção no painel administrativo (nav "Provas" no
  `AdminLayout`), em 4 abas: **Envios** (lista, checklist expandido, botão
  "Gerar provas" com download do PDF em lote), **Alunos** (importação de lista
  por turma via Excel/CSV ou PDF, com prévia editável antes de confirmar),
  **Modelo** (cadastro/edição do modelo padrão e do checklist) e
  **Configuração** (período de ativação da função, com indicador ao vivo de
  aberto/fechado).
- `src/lib/rosterImport.ts` — parser de lista de alunos por Excel/CSV
  (`xlsx-js-style`, já usado no projeto) e por PDF (`pdfjs-dist`, novo,
  client-side), com heurísticas para nome + matrícula e testado com dados
  sintéticos (cabeçalho, sem cabeçalho, numeração "1.", "01)", etc.).
- Reaproveita integralmente os tokens/componentes da Rodada 2
  (`HeroPanel`, `.premium-card`, `.btn-premium`, `.input-premium`,
  `ListSkeleton`, `useConfirm`) — nenhum padrão visual novo foi inventado.

### Verificação
- `npx tsc --noEmit` e `npm run build` limpos.
- Migration aplicada com sucesso num Postgres 16 local junto com as outras 26
  (bootstrap de `auth`/`storage`/roles + extensões `pgcrypto`, `dblink`,
  `pg_cron`), incluindo teste funcional de RLS (admin lê, professor anônimo
  não, `anon` não tem nem GRANT na tabela `provas`).
- Motor de checklist testado com o texto real extraído do modelo .docx
  enviado pela SIGEP (via `unzip` + parser de `document.xml`).
- Pipeline de overlay/merge testado com um PDF sintético reproduzindo os
  mesmos rótulos do modelo real: todas as âncoras foram encontradas, os 6
  campos foram inseridos na posição certa, o nome de cada aluno foi
  confirmado presente no PDF gerado (re-extraindo o texto), e o PDF em lote
  saiu com o número certo de páginas.
- Telas verificadas visualmente via Playwright/Chromium (desktop e mobile),
  com a API do Supabase simulada (o ambiente de sandbox não tem acesso à rede
  externa) — formulário do professor, e as 4 abas do admin (Envios com
  checklist expandido, Alunos, Modelo, Configuração).

### O que fica para uma v2 (fora do escopo combinado para agora)
- Editor de prova "do zero" no estilo GradePen/GradeFácil (o usuário confirmou
  que a v1 é só envio de arquivo + checklist; o editor visual fica para depois).
- O checklist e as âncoras de auto-inserção foram calibrados a partir do
  modelo real enviado, mas continuam 100% editáveis pelo admin (aba Modelo) —
  qualquer ajuste de formatação no modelo oficial não exige alteração de código.
