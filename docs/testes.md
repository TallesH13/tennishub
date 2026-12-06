# Testes automatizados: cenários do MVP e onde estão cobertos

Esta tabela liga cada cenário das histórias de usuário do MVP ([historias-de-usuario.md](historias-de-usuario.md)) ao teste automatizado que o comprova (#30). Os testes da API ficam em `api/test` e rodam com PostgreSQL de verdade; os do app ficam em `app/test` e usam o backend falso.

Todos rodam no CI em todo Pull Request para a `develop` e a `main`, e o check obrigatório **CI OK** reprova o PR quando algum falha.

## Como rodar

| Parte | Comando | Observação |
|---|---|---|
| API, tudo | `cd api && npm test` | Precisa da `TEST_DATABASE_URL` (banco terminado em `_test`) |
| API, com cobertura | `cd api && npm run test:coverage` | Relatório em `api/coverage/` (abra `index.html`) |
| App | `cd app && flutter test --coverage` | Relatório em `app/coverage/lcov.info` |
| Metas de cobertura do app | `.github/scripts/quality.sh app` | 85% no total e 90% na lógica de negócio |

## Cenários × testes

Legenda dos arquivos: **[API]** `api/test/integration/…` · **[App]** `app/test/…`

### HU01: login do proprietário

| Cenário | Testes |
|---|---|
| 1. Login válido | [API] `auth.test.ts`: realiza login válido e permite acessar `/api/owner/*` · [App] `features/auth/presentation/pages/login_page_test.dart` e `state/auth_controller_test.dart` |
| 2. Credenciais inválidas, sem revelar o campo | [API] `auth.test.ts`: e-mail inexistente e senha errada com a mesma mensagem (401); bloqueio após 5 falhas (429) · [App] `login_page_test.dart` |
| 3. Sessão expirada | [API] `auth.test.ts`: expira após 30 minutos de inatividade; `e2e.test.ts`: sessão expirada no meio do fluxo · [App] `core/session/owner_session_test.dart` e `core/router/auth_redirect_test.dart` |

### HU04: consulta de quadras e horários

| Cenário | Testes |
|---|---|
| 1. Quadras disponíveis no dia | [API] `availability.test.ts`: `GET /api/courts?date=` lista só quadras com horário livre; janela de 30 dias (D08) · [App] `features/courts/presentation/pages/public_home_page_test.dart` |
| 2. Horários de 1 hora da quadra | [API] `availability.test.ts`: horários de cada quadra e de uma quadra; tempo abaixo de 1,5 s com 10 quadras (RNF03) · [App] `public_home_page_test.dart`, `state/availability_controller_test.dart` |

### HU05: agendamento e cancelamento pelo cliente

| Cenário | Testes |
|---|---|
| 1. Agendamento com horário disponível | [API] `bookings.test.ts`: cria reserva de 1 hora com código; `e2e.test.ts` · [App] `features/bookings/presentation/booking_flow_test.dart` |
| 2. Horário indisponível | [API] `bookings.test.ts`: 409 `SLOT_UNAVAILABLE`; `concurrency.test.ts`: 25 pedidos simultâneos, só 1 aceito · [App] `booking_flow_test.dart` |
| 3. Limite de 2 reservas no dia | [API] `daily-limit.test.ts`: 3ª reserva recusada, telefones em formatos diferentes, 5 pedidos simultâneos geram no máximo 2 · [App] `booking_controller_test.dart` |
| 4. Cancelamento com telefone e código | [API] `customer-bookings.test.ts`: cancela no prazo, recusa a menos de 2 horas, 429 após 10 falhas; `e2e.test.ts` · [App] `features/bookings/presentation/pages/my_booking_page_test.dart` e `state/my_booking_controller_test.dart` |
| Remarcação (RF04) | [API] `customer-bookings.test.ts`: remarca mantendo o código, horário ocupado, limite no dia de destino · [App] `my_booking_page_test.dart` |

### HU09: consulta de agendamentos pelo proprietário

| Cenário | Testes |
|---|---|
| 1. Lista com filtros de período, quadra e cliente | [API] `owner-bookings-list.test.ts`: cada filtro e todos combinados, busca sem acento e por telefone, paginação, sem resultados · [App] `features/bookings/presentation/pages/admin_bookings_page_test.dart`, `state/owner_bookings_controller_test.dart` |

### HU10: ajuste ou cancelamento pelo proprietário

| Cenário | Testes |
|---|---|
| 1. Realocar ou cancelar com motivo | [API] `owner-bookings.test.ts`: realoca mantendo o código e devolve o contato do cliente, destino ocupado, motivo obrigatório, histórico · [App] `admin_bookings_page_test.dart` |

O aviso ao cliente é feito pelo proprietário, por telefone, com o contato que a tela mostra (D05). Não há envio automático de mensagem no MVP.

### HU11: relatório de locações

| Cenário | Testes |
|---|---|
| 1. Relatório em PDF por período e cliente | [API] `reports.test.ts`: só locações realizadas, totais por quadra, filtros, período inválido, PDF com cabeçalho e totais; `e2e.test.ts` · [App] `features/reports/…` (página, estado, filtro, totais e PDF) |

### HU18: quadras e horários

| Cenário | Testes |
|---|---|
| 1. Cadastro de quadra | [API] `courts.test.ts`: cadastra com e sem valor por hora e lista na área pública; `schedule.test.ts`: dias, faixa e vigência · [App] `features/courts/presentation/pages/admin_courts_page_test.dart` |
| 2. Edição de quadra e horários | [API] `courts.test.ts`: edita e reflete na listagem; `schedule.test.ts`: vigência futura e bloqueios · [App] `admin_courts_page_test.dart`, `state/court_admin_providers_test.dart` |
| 3. Remoção de quadra | [API] `courts.test.ts`: remoção lógica e bloqueio com reservas ativas (D11) |

## Regras críticas (RNF01, RF02, RF03)

| Regra | Testes |
|---|---|
| Reserva de exatamente 1 hora, em hora cheia | [API] `schema.test.ts`, `e2e.test.ts`, `customer-bookings.test.ts` |
| 3ª reserva do dia recusada | [API] `daily-limit.test.ts` |
| Telefones com formatos diferentes são o mesmo cliente | [API] `daily-limit.test.ts` (D07) |
| 20 ou mais pedidos ao mesmo horário geram 1 sucesso | [API] `concurrency.test.ts` (25 pedidos), `schema.test.ts` (20 inserções no banco) |
| 5 ou mais pedidos do mesmo telefone no dia geram no máximo 2 | [API] `daily-limit.test.ts` |
| Todas as rotas do proprietário respondem 401 sem credencial | [API] `access.test.ts`: lê as rotas registradas, então uma rota nova entra no teste sozinha |
| Nenhuma rota pública vaza nome, telefone ou código | [API] `access.test.ts`, `availability.test.ts`, `customer-bookings.test.ts` |

## Cobertura

A cobertura de cada execução do CI fica guardada por 30 dias como artefato (**cobertura-api** e **cobertura-app**), em Actions > execução > Artifacts.

| Parte | Meta | Onde é conferida |
|---|---|---|
| API | 80% das linhas, funções e instruções, e 75% dos desvios | `npm run test:coverage` (o Vitest reprova abaixo da meta) |
| App | 85% no total e 90% na lógica de negócio | `.github/scripts/check-coverage.sh`, no workflow Qualidade |

### Resultado registrado

Medição do CI em 01/12/2026, no PR #80 (`npm run test:coverage`, 265 testes da API em 30 arquivos, todos passando):

| API | Resultado | Meta |
|---|---|---|
| Linhas | 91,68% (2.712 de 2.958) | 80% |
| Instruções | 91,68% | 80% |
| Funções | 95,52% (235 de 246) | 80% |
| Desvios | 88,88% (672 de 756) | 75% |

No app, a verificação "cobertura mínima" do workflow Qualidade passou na mesma execução (metas de 85% no total e 90% na lógica de negócio).

### Medição da versão de entrega (06/12/2026)

Rodada local com PostgreSQL 16, na versão de entrega:

| Parte | Testes | Cobertura | Meta |
|---|---|---|---|
| API | 271 de 271 passando (31 arquivos) | 92,2% das linhas, 89,4% dos desvios, 95,6% das funções | 80% das linhas e 75% dos desvios |
| App | 394 de 394 passando | 94,8% no total e 98,3% na lógica de negócio | 85% no total e 90% na lógica |
