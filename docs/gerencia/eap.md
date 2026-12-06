# Estrutura Analítica do Projeto (EAP) — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · Versão 2.0 · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

## Histórico da revisão

| Data | Versão | Descrição | Autor |
|---|---|---|---|
| 06/10/2026 | 1.0 | EAP organizada nos pacotes 1.1 a 1.6, base do cronograma (atividade 1.1.1) | Tulio Lopes, Talles Lima |
| 06/12/2026 | 2.0 | Versão final: pacote 1.3.1 com a stack definida, 1.6.1 trocado por empacotamento local (sem hospedagem), pacotes de infraestrutura (1.4.0) e de revisão de segurança (1.5.4) incluídos pelo replanejamento, dicionário com a situação de cada entrega | Talles Lima |

## Objetivo

A EAP decompõe todo o trabalho necessário para entregar o TennisHub em entregas e pacotes de trabalho. Ela é a linha de base do escopo: o [cronograma](cronograma.md) e a [planilha de custos](planilha-de-custos.md) são estimados a partir destes pacotes, e os planos de [riscos](plano-de-riscos.md) e de [qualidade](plano-de-qualidade.md) se referem a eles. O que não está na EAP não faz parte do projeto, como os módulos complementares (RF11 a RF17), que ficaram no backlog.

## Diagrama

```mermaid
flowchart TD
    P["1 TennisHub"]
    P --> G["1.1 Gerência do projeto"]
    P --> R["1.2 Requisitos e análise"]
    P --> D["1.3 Design"]
    P --> V["1.4 Desenvolvimento"]
    P --> T["1.5 Testes e qualidade"]
    P --> E["1.6 Implantação e entrega"]

    G --> G1["1.1.1 EAP e dicionário"]
    G --> G2["1.1.2 Cronograma"]
    G --> G3["1.1.3 Planilha de custos"]
    G --> G4["1.1.4 Plano de riscos"]
    G --> G5["1.1.5 Plano de qualidade"]
    G --> G6["1.1.6 Marcos e controle"]

    R --> R1["1.2.1 a 1.2.3 Documento de Visão,<br/>requisitos e histórias"]

    D --> D1["1.3.1 Modelo de dados e arquitetura"]
    D --> D2["1.3.2 Fluxos e wireframes"]
    D --> D3["1.3.3 Protótipo de alta fidelidade"]

    V --> V0["1.4.0 Infraestrutura do projeto"]
    V --> V1["1.4.1 Área do cliente (telas)"]
    V --> V2["1.4.2 Painel do proprietário (telas)"]
    V --> V3["1.4.3 Núcleo de agendamento (API)"]
    V --> V4["1.4.4 API do proprietário"]
    V --> V5["1.4.5 Relatório de locações"]
    V --> V6["1.4.6 Integração telas e API"]

    T --> T1["1.5.1 Testes unitários e de concorrência"]
    T --> T2["1.5.2 Usabilidade e navegadores"]
    T --> T3["1.5.3 Correção de defeitos"]
    T --> T4["1.5.4 Revisão de segurança e LGPD"]

    E --> E1["1.6.1 Empacotamento local e demonstração"]
    E --> E2["1.6.2 Documentação final no GitHub"]
```

## Estrutura em lista

- **1 TennisHub – Sistema de Agendamento de Quadras de Tênis**
  - **1.1 Gerência do projeto**
    - 1.1.1 EAP e dicionário da EAP
    - 1.1.2 Cronograma
    - 1.1.3 Planilha de custos
    - 1.1.4 Plano de gerenciamento de riscos
    - 1.1.5 Plano de gerenciamento da qualidade
    - 1.1.6 Marcos e controle (linha de base, decisão sobre módulos complementares, acompanhamento por ciclos)
  - **1.2 Requisitos e análise**
    - 1.2.1 a 1.2.3 Documento de Visão, requisitos, histórias de usuário e cenários de teste
  - **1.3 Design**
    - 1.3.1 Modelo de dados e arquitetura (PostgreSQL no Neon + API REST em Node.js/TypeScript)
    - 1.3.2 Fluxos e wireframes Web
    - 1.3.3 Protótipo de alta fidelidade
  - **1.4 Desenvolvimento**
    - 1.4.0 Infraestrutura do projeto (repositório, integração contínua, projetos da API e do app)
    - 1.4.1 Área do cliente: telas (RF01 a RF04)
    - 1.4.2 Painel do proprietário: telas (RF05 a RF09)
    - 1.4.3 Núcleo de agendamento na API (RF02, RF03, RF04, RNF01)
    - 1.4.4 API do proprietário (RF05 a RF09)
    - 1.4.5 Relatório de locações: API e tela (RF10)
    - 1.4.6 Integração telas e API
  - **1.5 Testes e qualidade**
    - 1.5.1 Testes unitários, de integração e de concorrência (RNF01, RF03)
    - 1.5.2 Teste de usabilidade e de navegadores (RNF06, RNF08)
    - 1.5.3 Correção de defeitos
    - 1.5.4 Revisão de segurança e privacidade (RNF05, RNF07)
  - **1.6 Implantação e entrega**
    - 1.6.1 Empacotamento para execução local e demonstração (comando único, plano B)
    - 1.6.2 Documentação final no repositório do GitHub (artefatos atualizados e README)

## Dicionário da EAP

A coluna "Responsável" é a do planejamento. A coluna "Situação na entrega" registra quem executou cada issue e o Pull Request mesclado no GitHub.

| Código | Pacote de trabalho | Entrega | Responsável | Critério de aceitação | Situação na entrega (evidência) |
|---|---|---|---|---|---|
| 1.1.1 | EAP e dicionário | Este documento | Tulio, Talles | Todos os pacotes com entrega, responsável e critério | Concluído ([eap.md](eap.md)) |
| 1.1.2 | Cronograma | Cronograma com atividades, dependências, durações e responsáveis | Tulio | Atividades ligadas aos pacotes da EAP, caminho crítico e reserva | Concluído ([cronograma.md](cronograma.md)) |
| 1.1.3 | Planilha de custos | Estimativa bottom-up e controle por valor agregado | Talles | Custos alinhados à EAP e ao cronograma | Concluído ([planilha-de-custos.md](planilha-de-custos.md)) |
| 1.1.4 | Plano de riscos | Riscos com probabilidade, impacto, respostas e responsáveis | Talles | Riscos revisados a cada ciclo | Concluído ([plano-de-riscos.md](plano-de-riscos.md)) |
| 1.1.5 | Plano de qualidade | Critérios e métricas do projeto e do produto | Talles | Métricas verificáveis e medidas | Concluído ([plano-de-qualidade.md](plano-de-qualidade.md)) |
| 1.1.6 | Marcos e controle | Linha de base, decisão sobre módulos complementares, ciclos e issues | Talles | Decisões registradas | Concluído (decisão de 10/11: módulos fora do escopo; 4 ciclos no GitHub; premissas na issue #1) |
| 1.2.1–1.2.3 | Visão e requisitos | Documento de Visão, requisitos, histórias e cenários | Equipe | Requisitos do enunciado cobertos e premissas declaradas | Concluído ([Visão 7.0](documento-de-visao.md), [requisitos](../requisitos.md), [histórias](../historias-de-usuario.md)) |
| 1.3.1 | Modelo de dados e arquitetura | Migrations do PostgreSQL e arquitetura da API | Samuel | Regras críticas garantidas no banco (índice único, 1 hora, dia do jogo) | Concluído (issue #5: Samuel, PR #53, aberto pelo Tulio; [modelo de dados](../modelo-de-dados.md)) |
| 1.3.2 | Fluxos e wireframes | Fluxos das telas do cliente e do proprietário | Lucas | Fluxos cobrindo RF01 a RF10 | Concluído (issue #9: Mateus e Lucas, PR #56) |
| 1.3.3 | Protótipo | Protótipo de alta fidelidade | Mateus, Lucas | Telas e estados (vazio, carregando, erro) de todo o MVP | Concluído (issue #9: Mateus, PR #56; [protótipo](../prototipo.md)) |
| 1.4.0 | Infraestrutura | Repositório protegido, CI, projetos da API e do app | Tulio, Mateus | CI obrigatório verde antes de cada merge | Concluído (Tulio: #3; #4, PR #45; #8, PR #54. Mateus: #6, PR #46; #21, PR #57. Samuel: #7, junto do PR #53) |
| 1.4.1 | Área do cliente | Consulta, reserva, confirmação com código e "Minha reserva" | Lucas | Cenários HU04 e HU05 passando | Concluído (Lucas: #22, PR #71, e #23, PR #72; Samuel: #24, PR #79) |
| 1.4.2 | Painel do proprietário | Login, quadras, horários, agendamentos e realocação | Mateus | Cenários HU01, HU09, HU10 e HU18 passando | Concluído (Mateus: #25, PR #70; #26, PR #73; #27 e #28, PR #77) |
| 1.4.3 | Núcleo de agendamento | Reserva de 1 hora, limite de 2 por dia, concorrência, cancelar e remarcar | Samuel | Nenhuma reserva duplicada sob pedidos simultâneos | Concluído (Samuel: #13 a #17, PRs #65 a #69) |
| 1.4.4 | API do proprietário | Login, quadras, horários, consulta e realocação | Tulio | Rotas do proprietário respondem 401 sem login | Concluído (Tulio: #10, PR #55; #11, PR #63; #12, PR #64. Samuel: #18, PR #75; #19, PR #74) |
| 1.4.5 | Relatório de locações | Relatório por período, cliente e quadra, em tela e PDF | Talles | Só locações realizadas, totais por quadra, PDF com o mesmo filtro | Concluído (Samuel: #20, API e PDF, PR #76; Talles: #29, tela, PR #51) |
| 1.4.6 | Integração | App consumindo a API real | Mateus, Samuel, Tulio, Talles | Fluxo completo de ponta a ponta | Concluído (Mateus: camada de dados, #21, PR #57; Samuel: teste de ponta a ponta `e2e.test.ts`, PR #80) |
| 1.5.1 | Testes automatizados | Testes de unidade, integração e concorrência | Talles, Samuel | Cada cenário do MVP com teste; cobertura mínima atingida | Concluído (issue #30: Samuel, PR #80; [testes](../testes.md)) |
| 1.5.2 | Usabilidade e navegadores | Roteiro e resultados | Lucas, Talles | 80% concluem em 2 minutos; Chrome, Firefox e Edge | Parcial (issue #31, Lucas, PRs #86 e #89): Chrome, Firefox e Edge com 30 de 30 verificações aprovadas; medição com 5 pessoas de fora não feita ([usabilidade](../usabilidade.md)) |
| 1.5.3 | Correção de defeitos | Defeitos corrigidos com teste | Equipe | Nenhum defeito crítico aberto | Concluído (Samuel: revisão de segurança, PR #81; Talles: PR #88 e correção dos dados de exemplo) |
| 1.5.4 | Segurança e LGPD | Revisão OWASP Top 10 e dados pessoais | Tulio | Nenhum achado crítico aberto | Concluído (issue #32: Samuel, PR #81; [segurança](../seguranca.md)) |
| 1.6.1 | Empacotamento local | Um comando sobe banco, migrations, dados, build e API | Tulio, Samuel | Sistema abre em um endereço só, com plano B | Concluído (issue #33: Samuel, PR #78; `demo.sh` e `demo.ps1`) |
| 1.6.2 | Documentação final | Artefatos atualizados em `docs/gerencia`, README final e repositório público | Mateus, equipe | Artefatos coerentes entre si e com o sistema entregue, link conferido em aba anônima | Concluído nesta versão (issues #34 e #35) |

## Mudanças em relação à versão 1.0

| Pacote | Mudança | Motivo |
|---|---|---|
| 1.3.1 | Arquitetura definida: PostgreSQL no Neon + API REST em Node.js/TypeScript | Decisões do grupo de 10/11 e 12/11/2026 |
| 1.4.0 | Novo pacote: repositório, CI e projetos da API e do app | O desenvolvimento começou em 08/11; esse trabalho não estava explícito e virou o Ciclo 1 |
| 1.5.4 | Novo pacote: revisão de segurança e LGPD | Necessário para comprovar RNF05 e RNF07 e tratar o risco R10 |
| 1.6.1 | "Deploy da aplicação Web (hospedagem)" virou "Empacotamento para execução local" | Decisão do grupo de não usar hospedagem (custo zero) |
| 1.6.2 | "Documento final (PDF) e envio no Moodle" virou "Documentação final no repositório do GitHub" | Orientação do professor: documentos atualizados no repositório |
| Módulos complementares | Mantidos fora da EAP | Decisão no marco de 10/11 (risco R03) |
