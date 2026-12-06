# TennisHub — Agendamento de Quadras de Tênis

[![CI](https://github.com/TallesH13/tennishub/actions/workflows/ci.yml/badge.svg)](https://github.com/TallesH13/tennishub/actions/workflows/ci.yml)

Sistema web em Flutter para agendamento de quadras de tênis. Trabalho prático da disciplina **CSI405 – Gerência de Projetos de Software** (UFOP / ICEA / DECSI, 2026/2), professor Igor Muzetti Pereira.

- **Clientes** consultam quadras e horários e agendam 1 hora (no máximo 2 por dia) informando nome e telefone, **sem login**.
- **O proprietário** faz login e gerencia quadras, horários, agendamentos e relatórios de locações.

![Tela inicial do cliente: escolha do dia e grade de horários das quadras](docs/capturas/01-inicio.png)

## Sumário

- [Funcionalidades](#funcionalidades)
- [Documentos do projeto (PMBOK)](#documentos-do-projeto-pmbok)
- [Decisões finais do projeto](#decisões-finais-do-projeto)
- [Escopo entregue e o que ficou para depois](#escopo-entregue-e-o-que-ficou-para-depois)
- [Qualidade em números](#qualidade-em-números)
- [Arquitetura](#arquitetura)
- [Como rodar](#como-rodar)
- [Como testar o sistema](#como-testar-o-sistema)
- [Equipe](#equipe)

## Funcionalidades

**Cliente (sem login)**

- Consulta as quadras e os horários livres do dia, com atualização automática (RF01).
- Reserva 1 hora informando nome e telefone e recebe um código de 8 caracteres (RF02).
- No máximo 2 reservas por telefone no mesmo dia (RF03).
- Em "Minha reserva", consulta, cancela ou remarca com o código e o telefone, até 2 horas antes do jogo (RF04).

**Proprietário (com login)**

- Entra com e-mail e senha; a sessão expira após 30 minutos sem uso (RF05).
- Cadastra, edita e remove quadras, com valor por hora opcional (RF06).
- Define os dias e horários de cada quadra, com data de início e bloqueios pontuais (RF07).
- Consulta os agendamentos com filtros de período, quadra e cliente (RF08).
- Realoca ou cancela um agendamento com motivo e vê o telefone do cliente para avisá-lo (RF09).
- Emite o relatório de locações por período, na tela e em PDF (RF10).

| Painel do proprietário | Agendamentos |
|---|---|
| ![Painel do proprietário](docs/capturas/02-admin.png) | ![Lista de agendamentos com filtros](docs/capturas/04-agendamentos.png) |
| **Quadras** | **Relatório de locações** |
| ![Cadastro de quadras](docs/capturas/03-quadras.png) | ![Relatório de locações com totais por quadra](docs/capturas/05-relatorio.png) |

Telas do protótipo, com todos os estados (vazio, carregando, erro): [docs/prototipo.md](docs/prototipo.md).

## Documentos do projeto (PMBOK)

Versão final de todos os artefatos pedidos no trabalho, coerentes entre si e atualizados até o encerramento (06/12/2026):

| Artefato | Versão | Documento |
|---|---|---|
| Documento de Visão | 7.0 | [docs/gerencia/documento-de-visao.md](docs/gerencia/documento-de-visao.md) |
| Documento de requisitos | 7.0 | [docs/requisitos.md](docs/requisitos.md) e [histórias de usuário](docs/historias-de-usuario.md) |
| Estrutura Analítica do Projeto (EAP) | 2.0 | [docs/gerencia/eap.md](docs/gerencia/eap.md) |
| Cronograma | 3.0 | [docs/gerencia/cronograma.md](docs/gerencia/cronograma.md) |
| Plano de gerenciamento de riscos | 1.2 | [docs/gerencia/plano-de-riscos.md](docs/gerencia/plano-de-riscos.md) |
| Plano de gerenciamento da qualidade | 1.0 | [docs/gerencia/plano-de-qualidade.md](docs/gerencia/plano-de-qualidade.md) |
| Planilha de custos | 2.0 | [docs/gerencia/planilha-de-custos.md](docs/gerencia/planilha-de-custos.md) ([.xlsx](docs/gerencia/planilha-de-custos.xlsx)) |
| Encerramento e lições aprendidas | — | [docs/gerencia/encerramento.md](docs/gerencia/encerramento.md) |

Documentação técnica: [contrato da API](docs/api.md) · [modelo de dados](docs/modelo-de-dados.md) · [testes](docs/testes.md) · [segurança e LGPD](docs/seguranca.md) · [usabilidade e navegadores](docs/usabilidade.md) · [roteiro da demonstração](docs/demonstracao.md).

## Decisões finais do projeto

O sistema é entregue do jeito que está nesta versão, e estas são as decisões que o definem:

| Tema | Decisão |
|---|---|
| Stack | Flutter Web no app, Node.js + TypeScript (Fastify) na API, PostgreSQL no banco |
| Banco | Neon Serverless (plano gratuito); PostgreSQL local para os testes e como plano B, trocando só a `DATABASE_URL` |
| Execução | Sem hospedagem: app e API rodam na máquina do grupo com um comando, no mesmo endereço (sem CORS) |
| Segurança | Senha com bcrypt, sessão assinada de 30 minutos em cookie `HttpOnly`, nenhum segredo no repositório; HTTP em `localhost` e HTTPS previsto para uma implantação real |
| Regras | Reserva de exatamente 1 hora; 2 por dia contadas pelo **dia do jogo** e pelo telefone; cancelamento até 2 horas antes; uma reserva por horário garantida no banco |
| Avisos ao cliente | Sem notificação automática: o proprietário vê o telefone e liga (RNF02) |
| Relatório | Locações já realizadas, em tela e em PDF, com valor pelo preço por hora da quadra |
| Processo | Branch por issue, Pull Request para a `develop` com CI obrigatório, promoção para a `main` a cada entrega |

As premissas completas (D01 a D18) estão nos [requisitos](docs/requisitos.md#premissas-adicionais-da-equipe).

## Escopo entregue e o que ficou para depois

**Entregue:** todos os requisitos do MVP (RF01 a RF10) e os requisitos não funcionais de concorrência, desempenho, manutenibilidade, segurança, compatibilidade com Chrome, Firefox e Edge (30 de 30 verificações aprovadas) e privacidade, com execução local por um comando.

**O que ficou para uma próxima versão.** O grupo escolheu cedo, no marco de 10/11, concentrar o semestre em entregar bem o que o enunciado pede, com as regras garantidas no banco e cobertas por testes, em vez de abrir mais frentes com menos qualidade. Os itens abaixo foram planejados, mas não couberam no prazo da disciplina, e estão documentados para continuar o produto:

- **Módulos complementares** propostos pelo grupo (instrutores e aulas, controle de pagamento no local, loja, almoxarifado e gamificação), no backlog das issues #36 a #42.
- **Teste de usabilidade com 5 pessoas de fora da equipe** (RNF08): o roteiro está pronto em [docs/usabilidade.md](docs/usabilidade.md) e o fluxo foi validado pela equipe.
- **Notificação automática**, **implantação com HTTPS** e **rotina de anonimização de dados**: descritas como próximos passos no [encerramento](docs/gerencia/encerramento.md#6-limitações-e-próximos-passos).

## Qualidade em números

| Item | Resultado |
|---|---|
| Testes automatizados | 665 (271 na API, com PostgreSQL real, e 394 no app), todos passando |
| Cobertura | API: 92% das linhas · App: 95% no total e 98% na lógica de negócio |
| Concorrência | 25 pedidos simultâneos ao mesmo horário geram exatamente 1 reserva |
| Tempo da grade de horários | 212 ms com o Neon (meta: até 1.500 ms) |
| Segurança | Nenhum segredo no repositório, nenhuma vulnerabilidade alta ou crítica em produção, todas as rotas do proprietário com 401 sem login |

Cada cenário das histórias de usuário está ligado ao seu teste em [docs/testes.md](docs/testes.md). Todo Pull Request passa pelo CI (formatação, análise estática, testes e build do app; lint, build e testes da API) e pela rotina de qualidade e segurança (segredos, políticas de código, cobertura mínima e auditoria de dependências): `.github/scripts/quality.sh --help`.

### Rastreabilidade: requisito, issue e teste

| Requisito | Issues (API · App) | Testes principais |
|---|---|---|
| RF01 Consulta de quadras e horários | #13 · #22 | `availability.test.ts`, `public_home_page_test.dart` |
| RF02 Agendamento de 1 hora | #14 · #23 | `bookings.test.ts`, `booking_flow_test.dart` |
| RF03 Limite de 2 por dia | #15 · #23 | `daily-limit.test.ts` |
| RF04 Cancelar e remarcar pelo cliente | #17 · #24 | `customer-bookings.test.ts`, `my_booking_page_test.dart` |
| RF05 Login do proprietário | #10 · #25 | `auth.test.ts`, `login_page_test.dart` |
| RF06 Gestão de quadras | #11 · #26 | `courts.test.ts`, `admin_courts_page_test.dart` |
| RF07 Horários das quadras | #12 · #26 | `schedule.test.ts` |
| RF08 Consulta de agendamentos | #18 · #27 | `owner-bookings-list.test.ts`, `admin_bookings_page_test.dart` |
| RF09 Realocação pelo proprietário | #19 · #28 | `owner-bookings.test.ts` |
| RF10 Relatório de locações | #20 · #29 | `reports.test.ts`, `reports_page_test.dart` |
| RNF01 Concorrência | #16, #30 | `concurrency.test.ts`, `schema.test.ts` |
| RNF03 Tempo da grade | #13, #33 | `availability.test.ts`, passo 6 do `demo` |
| RNF05 e RNF07 Segurança e privacidade | #32 | `access.test.ts`, `security.test.ts` |
| RNF06 Navegadores | #31 | Checklist manual em [docs/usabilidade.md](docs/usabilidade.md): 30 de 30 aprovados em Chrome, Firefox e Edge |

## Arquitetura

```mermaid
flowchart LR
    navegador["Navegador<br/>Chrome, Firefox, Edge"]
    subgraph local["Máquina da apresentação (localhost)"]
        api["API Node.js + Fastify<br/>/api/* (REST, JSON)"]
        app["Build do Flutter Web<br/>servido na raiz /"]
    end
    neon[("PostgreSQL no Neon<br/>(plano B: PostgreSQL local)")]

    navegador -- "HTTP, mesmo endereço (sem CORS)" --> api
    api --> app
    api -- "TLS, SQL com parâmetros" --> neon
```

- **App (`app/`):** Flutter Web com Riverpod e go_router, organizado por funcionalidade: `domain` (modelos), `data` (repositórios HTTP e falsos) e `presentation` (telas e estado).
- **API (`api/`):** Node.js 24, TypeScript e Fastify. Rotas (validação com Zod) → serviços (regras) → repositórios (SQL). Contrato em [docs/api.md](docs/api.md).
- **Banco:** PostgreSQL com migrations versionadas ([modelo de dados](docs/modelo-de-dados.md)). Regras críticas também no banco: índice único por horário, duração de 1 hora e dia do jogo no fuso de São Paulo.

```
app/    Flutter Web (área do cliente e painel do proprietário)
api/    API REST em Node.js + TypeScript, com migrations e dados de exemplo
docs/   Documentos do projeto, requisitos, testes, segurança e protótipo
```

## Como rodar

Um comando sobe tudo em um endereço só: a API serve o app já compilado.

### Pré-requisitos

| Ferramenta | Versão | Para quê |
|---|---|---|
| Git | qualquer recente | Clonar o repositório |
| Node.js e npm | 24 | API |
| Flutter (canal stable) | 3.50 ou mais recente (Dart 3.14) | Gerar o app web |
| Google Chrome | atual | Usar o sistema (Firefox e Edge também servem) |
| Banco | Neon (conta gratuita) **ou** PostgreSQL 16 | Dados do sistema |

Os testes automatizados da API precisam de um banco de testes: PostgreSQL local ou um banco `_test` no Neon.

O CI e os testes do grupo usam o PostgreSQL 16. No Windows, o comando abaixo instala a 16; no Linux, o `apt` instala a versão padrão da distribuição (se houver o pacote `postgresql-16`, prefira-o).

### 0. Instalar as ferramentas

Se já tiver tudo, confira as versões e pule para o passo 1:

```bash
git --version && node --version && flutter --version && psql --version
```

#### Linux (Ubuntu ou Debian)

```bash
# Git e PostgreSQL
sudo apt update
sudo apt install -y git curl unzip postgresql

# Node.js 24, pelo fnm (gerenciador de versões do Node)
curl -fsSL https://fnm.vercel.app/install | bash
source ~/.bashrc
fnm install 24 && fnm default 24

# Flutter
sudo snap install flutter --classic
flutter --version
```

Instale o Google Chrome pelo pacote `.deb` do site oficial (https://www.google.com/chrome/).

Para usar o PostgreSQL local, defina a senha do usuário `postgres` e crie os bancos do sistema e dos testes:

```bash
sudo -u postgres psql -c "ALTER USER postgres PASSWORD 'postgres';"
createdb -h localhost -U postgres tennishub        # senha: postgres
createdb -h localhost -U postgres tennishub_test
```

#### Windows (PowerShell)

```powershell
winget install --id Git.Git -e
winget install --id Schniz.fnm -e
winget install --id Google.Chrome -e
winget install --id PostgreSQL.PostgreSQL.16 -e   # só para o banco local
```

Feche e abra o PowerShell. Depois, ative o fnm e instale o Node.js 24:

```powershell
if (-not (Test-Path $PROFILE)) { New-Item $PROFILE -Force }
Add-Content $PROFILE 'fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression'
. $PROFILE
fnm install 24; fnm default 24
```

Flutter: baixe o `.zip` do canal stable na página de instalação manual (https://docs.flutter.dev/install/manual), extraia em `%USERPROFILE%\dev\flutter` (evite `Arquivos de Programas`) e adicione `%USERPROFILE%\dev\flutter\bin` à variável de ambiente `Path`. Abra um PowerShell novo e confira com `flutter --version`.

Para usar o PostgreSQL local, crie os bancos (use a senha definida na instalação do PostgreSQL):

```powershell
& "C:\Program Files\PostgreSQL\16\bin\createdb.exe" -U postgres tennishub
& "C:\Program Files\PostgreSQL\16\bin\createdb.exe" -U postgres tennishub_test
```

Se o PowerShell bloquear scripts, rode antes `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`.

### 1. Configurar (primeira vez)

```bash
git clone https://github.com/TallesH13/tennishub.git
cd tennishub
cp api/.env.example api/.env       # no Windows: Copy-Item api\.env.example api\.env
```

Preencha o `api/.env`:

- **Banco no Neon:** `DATABASE_URL` (conexão com pooler) e `DATABASE_URL_DIRECT` (conexão direta), copiadas do painel do Neon ([detalhes](api/README.md#conectando-ao-neon)).
- **Ou banco local:** `DATABASE_URL=postgres://postgres:postgres@localhost:5432/tennishub`, com a `DATABASE_URL_DIRECT` vazia (troque `postgres:postgres` pelo usuário e pela senha da sua instalação).
- `TEST_DATABASE_URL`: banco usado pelo `npm test`, com nome terminado em `_test` (no local: `postgres://postgres:postgres@localhost:5432/tennishub_test`). Os testes apagam e recriam as tabelas dele.
- `SESSION_SECRET`: gere com `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`.
- `OWNER_NAME`, `OWNER_EMAIL` e `OWNER_PASSWORD` (mínimo de 8 caracteres): o login do proprietário.

### 2. Subir o sistema

```bash
./demo.sh --reset          # Linux ou macOS
.\demo.ps1 --reset         # Windows (PowerShell)
```

O comando instala as dependências da API na primeira vez e depois:

1. confere a conexão com o banco (no Neon, "acorda" o banco, cuja primeira consulta é lenta no plano gratuito);
2. aplica as migrations;
3. carrega os dados de exemplo: 3 quadras com horários, 2 reservas para amanhã e 29 locações realizadas nos últimos 14 dias (para o relatório);
4. gera o build do app (`flutter build web --release --dart-define=API_MODE=http`);
5. sobe a API servindo o app;
6. mede o tempo de resposta da grade de horários (meta: até 1,5 s).

Abra **http://127.0.0.1:3000** no Chrome. O painel do proprietário fica em **http://127.0.0.1:3000/#/login**. Para encerrar, `Ctrl+C`.

| Opção | Efeito |
|---|---|
| `--reset` | Apaga todos os dados e recria os de exemplo antes de subir |
| `--skip-build` | Usa o `app/build/web` que já existe, sem recompilar |

Se o Windows bloquear o script: `powershell -ExecutionPolicy Bypass -File .\demo.ps1`.

### Comandos avulsos (na pasta `api`)

| Comando | O que faz |
|---|---|
| `npm test` | Todos os testes da API (precisa da `TEST_DATABASE_URL`, banco terminado em `_test`) |
| `npm run db:check` | Confere a conexão e mostra o tempo das duas primeiras consultas |
| `npm run db:reset -- --yes` | Apaga os dados e recria os de exemplo (as migrations ficam) |
| `npm run dev` | Só a API, recarregando a cada alteração |

No app: `cd app && flutter test`. Para desenvolver o app com dados falsos, sem a API, veja [app/README.md](app/README.md).

## Como testar o sistema

Roteiro rápido, com os dados de exemplo (use um telefone fictício, como `(31) 98888-1111`):

1. **Consulta (RF01):** na tela inicial, troque o dia para amanhã e veja os horários livres, ocupados e fechados.
2. **Reserva (RF02):** escolha um horário livre, informe nome completo e telefone e anote o **código** da confirmação.
3. **Limite de 2 por dia (RF03):** faça uma segunda reserva no mesmo dia com o mesmo telefone e tente uma terceira: o sistema recusa.
4. **Horário ocupado (RNF01):** tente reservar amanhã às 10h na Quadra 1, já ocupado pelos dados de exemplo.
5. **Minha reserva (RF04):** com o código e o telefone, consulte, remarque e cancele.
6. **Login (RF05):** em `/#/login`, entre com o e-mail e a senha do `api/.env`; teste também uma senha errada.
7. **Quadras e horários (RF06, RF07):** crie uma quadra, edite o horário de funcionamento e crie um bloqueio; confira na área pública.
8. **Agendamentos (RF08, RF09):** filtre por dia e por cliente (sem acento funciona), realoque uma reserva com motivo e veja o telefone para avisar o cliente.
9. **Relatório (RF10):** em Relatórios, use "Mês passado" ou "Este mês", toque em "Gerar relatório" e baixe o PDF.

O roteiro completo da apresentação, com tempos e plano B, está em [docs/demonstracao.md](docs/demonstracao.md).

## Equipe

Lucas Lucio Silva Caixeta · Mateus Serretti Mendes Peixoto · Samuel Patrick Lopes de Oliveira · Talles Henrique Furtunato Lima (gerente de projeto) · Tulio Vilela Lopes

## Licença

[MIT](LICENSE)
