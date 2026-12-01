# TennisHub — Agendamento de Quadras de Tênis

[![CI](https://github.com/TallesH13/tennishub/actions/workflows/ci.yml/badge.svg)](https://github.com/TallesH13/tennishub/actions/workflows/ci.yml)

Sistema web (Flutter) para agendamento de quadras de tênis. Projeto da disciplina **CSI405 – Gerência de Projetos de Software** (UFOP / ICEA / DECSI, 2026/2).

- **Clientes**: consultam quadras e horários e agendam 1 hora (máx. 2 por dia) informando nome e telefone — **sem login**.
- **Proprietário**: faz login e gerencia quadras, horários, agendamentos e relatórios de locações.

## Equipe

Lucas Lucio Silva Caixeta · Mateus Serretti Mendes Peixoto · Samuel Patrick Lopes de Oliveira · Talles Henrique Furtunato Lima · Tulio Vilela Lopes

## Documentação

- [Requisitos](docs/requisitos.md) — requisitos funcionais e não funcionais, premissas e restrições
- [Histórias de usuário e cenários de teste](docs/historias-de-usuario.md)
- [Testes automatizados](docs/testes.md) — cenários do MVP ligados aos testes, e como medir a cobertura
- [Segurança e privacidade](docs/seguranca.md) — revisão OWASP, dados pessoais (LGPD) e retenção

## Estrutura

```
app/    Flutter Web (cliente e painel do proprietário)
api/    Backend REST em Node.js + TypeScript, com migrations (PostgreSQL)
docs/   Requisitos e histórias de usuário
```

## Tecnologias

- Frontend: Flutter (Web)
- Backend: Node.js + TypeScript (API REST)
- Banco de dados: PostgreSQL no Neon Serverless
- Execução: aplicação e API locais, sem hospedagem

## Integração contínua

Todo Pull Request para a `develop` ou a `main` executa o pipeline do GitHub Actions (`.github/workflows/ci.yml`): formatação, análise estática, testes e build do app Flutter, e lint, build e testes da API. As branches `develop` e `main` só recebem merge com o check **CI OK** aprovado.

## Qualidade e segurança

Uma rotina única confere qualidade e segurança. Ela roda no seu computador e no GitHub Actions (workflow "Qualidade e segurança") com os mesmos comandos:

```bash
.github/scripts/quality.sh                    # tudo
.github/scripts/quality.sh app --with-build   # app, incluindo o build web
.github/scripts/quality.sh api --install      # API (instala as dependências antes)
.github/scripts/quality.sh --help             # todas as opções
```

| Verificação | O que confere |
|---|---|
| Segredos | Chaves privadas, tokens, senhas escritas no código, endereços de banco com senha (como os do Neon) e arquivos `.env` versionados. Também examina o resultado do build web. |
| Políticas do código | Sem endereço fixo no app, sem `print` com dados pessoais, SQL só com parâmetros, sem `Math.random` para códigos, CORS restrito, TLS do banco ligado e sem segredo nos logs (RNF05, RNF07). |
| Cobertura de testes | Mínimo de 85% das linhas e de 90% da lógica de negócio (domínio, dados, estado e formatação). Arquivos que nenhum teste carrega contam como 0%. Ajuste com `COVERAGE_MIN_TOTAL` e `COVERAGE_MIN_LOGIC`. |
| Análise e testes | Formatação, `flutter analyze` com lints de segurança, testes do app e, na API, tipos, lint e testes de unidade. |
| Dependências | Na API, `npm audit`: bloqueia vulnerabilidade alta ou crítica em produção e avisa sobre as críticas em ferramentas de desenvolvimento. No app, lista as dependências diretas desatualizadas. O Dependabot abre Pull Requests de atualização toda semana. |

Cada passo termina em `ok`, `AVISO` (não bloqueia) ou `FALHA`. Para ignorar uma linha de propósito, escreva `secret-scan:ignore` (segredos) ou `policy-ignore: motivo` (políticas) nela. Os próprios scripts têm testes: `.github/scripts/tests/run-tests.sh`.

Se um segredo de verdade for versionado, troque-o no serviço de origem (por exemplo, redefina a senha do banco no Neon) antes de apagá-lo do código: ele continua no histórico do Git.

## Pré-requisitos

- Flutter (canal stable) e Google Chrome
- Node.js 24 (LTS) e npm
- Conta gratuita no Neon (banco de dados)
- PostgreSQL 16 local (testes automatizados e plano B)

## Como rodar (apresentação)

Um comando sobe tudo em um endereço só: a API serve o app já compilado, então o navegador não precisa de CORS.

### 1. Primeira vez, em uma máquina limpa

1. Instale o **Node.js 24**, o **Flutter** (canal stable) e o **Google Chrome**. Confira com `node -v` e `flutter doctor` (bastam os itens Flutter e Chrome).
2. Clone o repositório e entre na pasta:
   ```bash
   git clone https://github.com/TallesH13/tennishub.git
   cd tennishub
   ```
3. Copie `api/.env.example` para `api/.env` e preencha:
   - `DATABASE_URL` e `DATABASE_URL_DIRECT`: as duas conexões do Neon (veja [api/README.md](api/README.md#conectando-ao-neon));
   - `SESSION_SECRET`: gere com `node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"`;
   - `OWNER_NAME`, `OWNER_EMAIL` e `OWNER_PASSWORD`: o login do proprietário na demonstração.

### 2. Subir o sistema

No Windows (PowerShell):

```powershell
.\demo.ps1
```

No Linux ou macOS:

```bash
./demo.sh
```

O comando instala as dependências da API na primeira vez e depois:

1. confere a conexão com o banco e "acorda" o Neon (no plano gratuito, a primeira consulta é lenta);
2. aplica as migrations;
3. carrega os dados de exemplo (3 quadras, horários e 2 reservas), sem duplicar se já existirem;
4. gera o build do app (`flutter build web --release --dart-define=API_MODE=http`);
5. sobe a API servindo o app;
6. mede o tempo de resposta da grade de horários (meta: até 1,5 s).

No fim, abra no Chrome o endereço mostrado (padrão: `http://127.0.0.1:3000`). O painel do proprietário fica em `/#/login`. Para encerrar, aperte `Ctrl+C`.

Se o Windows bloquear o script, rode `powershell -ExecutionPolicy Bypass -File .\demo.ps1`.

| Opção | Efeito |
|---|---|
| `--reset` | Apaga todos os dados e recria os de exemplo antes de subir. Use antes de apresentar. |
| `--skip-build` | Não recompila o app; usa o `app/build/web` que já existe. |

Exemplo: `.\demo.ps1 --reset` ou `./demo.sh --reset --skip-build`.

### Antes de apresentar

- [ ] Internet conferida e `.\demo.ps1 --reset` rodado uns minutos antes: o passo 1 já acorda o Neon e o passo 6 confere o tempo da grade.
- [ ] Login do proprietário testado em `/#/login`.
- [ ] Plano B pronto (abaixo).

### Plano B

- **Sem internet ou com o Neon fora:** instale o PostgreSQL 16 local, crie o banco `tennishub` e troque no `api/.env`:
  ```
  DATABASE_URL=postgres://postgres:postgres@localhost:5432/tennishub
  DATABASE_URL_DIRECT=
  ```
  O mesmo comando aplica as migrations e os dados de exemplo no banco local.
- **Sem Flutter na máquina:** gere o build em outra máquina (`flutter build web --release --dart-define=API_MODE=http`, na pasta `app`), copie a pasta `app/build/web` e rode com `--skip-build`.
- **Problema na máquina:** uma segunda máquina com o projeto já instalado e um vídeo gravado da demonstração.

### Comandos avulsos (na pasta `api`)

| Comando | O que faz |
|---|---|
| `npm run db:check` | Confere a conexão e mostra o tempo das duas primeiras consultas |
| `npm run db:reset -- --yes` | Apaga todos os dados e recria os de exemplo (as migrations ficam) |
| `npm run dev` | Só a API, recarregando a cada alteração (serve o app se houver build) |

Para desenvolver o app com dados falsos, sem a API, veja [app/README.md](app/README.md).

## Licença

[MIT](LICENSE)
