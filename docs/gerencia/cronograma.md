# Cronograma do Projeto — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · Versão 3.0 · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

## Histórico da revisão

| Data | Versão | Descrição | Autor |
|---|---|---|---|
| 20/10/2026 | 1.0 | Versão inicial do cronograma no GanttProject | Equipe do projeto |
| 29/10/2026 | 2.0 | Atividades organizadas pela EAP (1.1 a 1.6), divisão de tarefas por integrante, dependências, marcos e reserva de contingência (linha de base) | Mateus Serretti |
| 06/12/2026 | 3.0 | Replanejamento em 4 ciclos (10/11), execução realizada com datas reais, variações em relação à linha de base e troca do deploy por empacotamento local | Talles Lima |

## 1. Introdução

Este documento apresenta o cronograma do TennisHub: atividades, durações, dependências e responsáveis. As atividades vêm dos pacotes da [EAP](eap.md) e todas as dependências são do tipo término-início. A versão 2.0 é a **linha de base**; esta versão 3.0 mantém a linha de base para comparação e registra o replanejamento e o que foi realizado, com as datas tiradas do repositório no GitHub (issues e Pull Requests). O arquivo do GanttProject com a linha de base, os nomes das atividades da versão 3.0 e o percentual concluído está em [cronograma-tennishub.gan](cronograma-tennishub.gan).

## 2. Informações gerais

| Item | Descrição |
|---|---|
| Projeto | TennisHub – Sistema de Agendamento de Quadras de Tênis |
| Período planejado (linha de base) | 29/09/2026 a 30/11/2026, com reserva de contingência de 01 a 04/12/2026 |
| Período realizado | 29/09/2026 a 06/12/2026 (código de 08/11 a 04/12/2026) |
| Prazo de entrega | 06/12/2026, com os documentos atualizados no repositório do GitHub |
| Gerente de projeto | Talles Henrique Furtunato Lima |
| Calendário | Dias úteis (sem sábados e domingos) |
| Dedicação da equipe | 2 horas por dia útil por integrante |
| Ferramentas | GanttProject (linha de base) e GitHub (issues por ciclo, milestones e Pull Requests) para o acompanhamento |
| Caminho crítico | Documento de Visão → Fluxos e wireframes → Protótipo → Telas do cliente e do proprietário → Integração → Testes → Correção de defeitos → Empacotamento local → Documentação final |

## 3. Linha de base (versão 2.0)

Plano aprovado em 29/10/2026, mantido aqui sem alterações para servir de comparação com o realizado. Por isso ainda aparecem atividades que mudaram depois: a 1.6.1 (deploy com hospedagem) foi trocada por empacotamento para execução local, porque o grupo decidiu não usar hospedagem, e a 1.6.2 (PDF no Moodle) foi trocada por documentação final no repositório, por orientação do professor. As atividades marcadas com * foram substituídas; o que de fato foi feito está nas seções 5 e 6.

Durações em dias úteis. "Depende de" indica o número das atividades que precisam terminar antes.

| # | Atividade (código da EAP) | Início | Término | Dias | Depende de | Responsável |
|---|---|---|---|---|---|---|
| 3 | 1.1.1 EAP e dicionário da EAP | 06/10 | 07/10 | 2 | 11 | Tulio (com Talles) |
| 4 | 1.1.2 Cronograma | 08/10 | 09/10 | 2 | 3 | Tulio |
| 5 | 1.1.3 Planilha de custos | 12/10 | 14/10 | 3 | 4 | Talles |
| 6 | 1.1.4 Plano de riscos | 15/10 | 16/10 | 2 | 5 | Talles |
| 7 | 1.1.5 Plano de qualidade | 19/10 | 20/10 | 2 | 6 | Talles |
| 8 | Marco: planejamento concluído (linha de base) | 21/10 | 21/10 | 0 | 7 | — |
| 9 | Marco: decisão sobre módulos complementares (R03) | 10/11 | 10/11 | 0 | — | — |
| 11 | 1.2.1 a 1.2.3 Documento de Visão e requisitos | 29/09 | 05/10 | 5 | — | Talles (equipe) |
| 13 | 1.3.2 Fluxos e wireframes Web | 06/10 | 08/10 | 3 | 11 | Lucas |
| 14 | 1.3.3 Protótipo de alta fidelidade | 09/10 | 15/10 | 5 | 13 | Mateus (com Lucas) |
| 15 | 1.3.1 Modelo de dados e arquitetura | 08/10 | 12/10 | 3 | 3 | Samuel |
| 17 | 1.4.1 Área do cliente: telas (RF01 a RF04) | 16/10 | 04/11 | 14 | 14 | Lucas |
| 18 | 1.4.2 Painel do proprietário: telas (RF05 a RF09) | 16/10 | 04/11 | 14 | 14 | Mateus |
| 20 | Regras: 1 h, máx. 2 por dia, nome e telefone (RF02, RF03) | 13/10 | 16/10 | 4 | 15 | Samuel |
| 21 | Controle de concorrência (RNF01) | 19/10 | 22/10 | 4 | 20 | Samuel |
| 22 | Reserva, cancelamento e remarcação por código (RF04) | 23/10 | 28/10 | 4 | 21 | Samuel |
| 24 | Login do proprietário (RF05, RNF05) | 13/10 | 15/10 | 3 | 15 | Tulio |
| 25 | Gestão de quadras e horários (RF06, RF07) | 16/10 | 23/10 | 6 | 24 | Tulio |
| 26 | Consulta e realocação de agendamentos (RF08, RF09) | 26/10 | 29/10 | 4 | 25 | Tulio |
| 27 | 1.4.5 Relatório de locações: API e tela (RF10) | 30/10 | 03/11 | 3 | 7, 26 | Talles |
| 28 | 1.4.6 Integração telas e API | 05/11 | 12/11 | 6 | 17, 18, 22, 27 | Mateus (com Samuel, Tulio, Talles) |
| 29 | Marco: MVP integrado | 13/11 | 13/11 | 0 | 28 | — |
| 31 | 1.5.1 Testes unitários e de concorrência | 13/11 | 17/11 | 3 | 28 | Talles (com Samuel) |
| 32 | 1.5.2 Teste de usabilidade Desktop (RNF08) | 13/11 | 17/11 | 3 | 28 | Lucas (com Talles) |
| 33 | 1.5.3 Correção de defeitos | 18/11 | 20/11 | 3 | 31, 32 | Samuel (equipe) |
| 35 | 1.6.1 Deploy da aplicação Web (hospedagem)* | 24/11 | 24/11 | 1 | 33 (+1 d) | Tulio (com Samuel) |
| 36 | 1.6.2 Documento final (PDF), GitHub e envio no Moodle* | 25/11 | 30/11 | 4 | 35 | Mateus (equipe) |
| 37 | Marco: trabalho pronto para envio | 01/12 | 01/12 | 0 | 36 | — |
| 38 | Reserva de contingência de cronograma | 01/12 | 04/12 | 4 | 36 | — |

## 4. Replanejamento (marco de 10/11/2026)

O repositório e o código só começaram em 08/11/2026, quando a linha de base previa o desenvolvimento entre 13/10 e 13/11. No marco de decisão de 10/11 o grupo confirmou que os módulos complementares ficam fora do escopo (risco R03) e replanejou o desenvolvimento em quatro ciclos curtos, cada um com um milestone no GitHub. A reserva de contingência (01 a 04/12) passou a ser usada como o Ciclo 4.

| Ciclo | Prazo | Conteúdo | Concluído em |
|---|---|---|---|
| Ciclo 1 | 13/11 | Repositório, ferramentas do backend, modelo de dados, projetos da API e do app, CI, protótipo, login na API, camada de dados do app | 22/11 (9 issues) |
| Ciclo 2 | 20/11 | Quadras e horários na API, consulta pública, agendamento com as regras (1 h, 2 por dia, concorrência), cancelar e remarcar na API, telas de consulta, agendamento e login | 01/12 (10 issues) |
| Ciclo 3 | 27/11 | Painel do proprietário, relatório, tela "Minha reserva", testes de regras e concorrência, segurança, empacotamento local | 01/12 (11 issues) |
| Ciclo 4 | 04/12 | Usabilidade e navegadores, README final, roteiro da demonstração e documentação final no repositório | 06/12 |

## 5. Realizado

Datas de conclusão tiradas dos Pull Requests mesclados e das issues fechadas no GitHub.

| Código | Atividade | Planejado (término) | Realizado (término) | Variação | Evidência |
|---|---|---|---|---|---|
| 1.2 | Documento de Visão e requisitos | 05/10 | 29/10 (versão 6.0) | +18 dias úteis | Histórico do Documento de Visão |
| 1.1.1 a 1.1.5 | EAP, cronograma, custos, riscos e qualidade | 20/10 | 30/10 (custos, riscos e cronograma); versão final em 06/12 | +8 dias úteis | Documentos v2.0 e v1.1 de 29 e 30/10 |
| 1.1.6 | Marco: decisão sobre módulos complementares | 10/11 | 10/11 | No prazo | Issues do backlog #36 a #42 |
| 1.4.0 | Infraestrutura (repositório, CI, projetos) | — (não previsto) | 22/11 | Novo pacote | Issues #3, #4, #6, #7, #8, #21 |
| 1.3.1 | Modelo de dados e arquitetura | 12/10 | 21/11 | +29 dias úteis | Issue #5, PR #53 |
| 1.3.2 e 1.3.3 | Fluxos, wireframes e protótipo | 15/10 | 21/11 (no repositório) | +26 dias úteis | Issue #9, PR #56 |
| 1.4.4 | API do proprietário | 29/10 | 30/11 | +22 dias úteis | Issues #10, #11, #12, #18, #19 |
| 1.4.3 | Núcleo de agendamento | 28/10 | 30/11 | +23 dias úteis | Issues #13 a #17 |
| 1.4.5 | Relatório de locações | 03/11 | 30/11 (tela em 21/11) | +19 dias úteis | Issues #20, #29 |
| 1.4.1 | Área do cliente | 04/11 | 01/12 | +19 dias úteis | Issues #22, #23, #24 |
| 1.4.2 | Painel do proprietário | 04/11 | 01/12 | +19 dias úteis | Issues #25 a #28 |
| 1.4.6 | Integração | 12/11 | 01/12 | +13 dias úteis | Teste de ponta a ponta (PR #80) |
| — | Marco: MVP integrado | 13/11 | 01/12 | +12 dias úteis | — |
| 1.5.1 | Testes automatizados | 17/11 | 01/12 | +10 dias úteis | Issue #30 |
| 1.5.4 | Revisão de segurança e LGPD | — (não previsto) | 01/12 | Novo pacote | Issue #32 |
| 1.5.2 | Usabilidade e navegadores | 17/11 | 06/12 (parcial: navegadores concluídos, medição de usabilidade não feita) | +13 dias úteis | Issue #31, PRs #86 e #89 |
| 1.5.3 | Correção de defeitos | 20/11 | 04/12 (ajustes finais em 06/12) | +10 dias úteis | PRs #81, #88 e correções da entrega |
| 1.6.1 | Empacotamento local (antes: deploy) | 24/11 | 01/12 | +5 dias úteis | Issue #33 |
| 1.6.2 | Documentação final no GitHub (antes: PDF no Moodle) | 30/11 | 06/12 | +4 dias úteis | Issues #34, #35 |
| — | Reserva de contingência | 01 a 04/12 | Consumida integralmente | — | — |

### Comparação visual

```mermaid
gantt
    title Linha de base x realizado (por fase da EAP)
    dateFormat YYYY-MM-DD
    axisFormat %d/%m
    section Linha de base 2.0
    1.2 Visão e requisitos        :b2, 2026-09-29, 2026-10-05
    1.1 Gerência (planos)         :b1, 2026-10-06, 2026-10-21
    1.3 Design                    :b3, 2026-10-06, 2026-10-15
    1.4 Desenvolvimento           :b4, 2026-10-13, 2026-11-13
    1.5 Testes e qualidade        :b5, 2026-11-13, 2026-11-20
    1.6 Implantação e entrega     :b6, 2026-11-24, 2026-12-01
    Reserva de contingência       :b7, 2026-12-01, 2026-12-04
    section Realizado
    1.2 Visão e requisitos        :r2, 2026-09-29, 2026-10-29
    1.1 Gerência (planos)         :r1, 2026-10-06, 2026-10-30
    1.3 Design                    :r3, 2026-11-08, 2026-11-21
    1.4 Desenvolvimento           :r4, 2026-11-08, 2026-12-01
    1.5 Testes e qualidade        :r5, 2026-11-21, 2026-12-06
    1.6 Implantação e entrega     :r6, 2026-12-01, 2026-12-06
```

## 6. Análise

- **Causa principal do atraso:** o início da implementação. O planejamento (Visão, EAP, cronograma, custos e riscos) ficou pronto no fim de outubro, e o código começou em 08/11, 26 dias depois do previsto. A ordem do caminho crítico foi mantida; o que deslocou foi o ponto de partida (risco R04).
- **Como o prazo final foi preservado:** ciclos semanais com milestone, PRs pequenos com CI obrigatório e testes escritos junto com cada funcionalidade, em vez de uma fase de testes separada no fim. Com isso, desenvolvimento e testes andaram em paralelo nos Ciclos 2 e 3.
- **Reserva de contingência:** os 4 dias úteis de 01 a 04/12 foram consumidos inteiros pelo Ciclo 4. Nenhum item do MVP precisou ser cortado.
- **Mudança de atividade:** "Deploy da aplicação Web (hospedagem)" virou "Empacotamento para execução local", por decisão do grupo de manter custo zero e não depender de hospedagem na apresentação. "Documento final (PDF) e envio no Moodle" virou "Documentação final no repositório do GitHub", por orientação do professor.
- **Atividades parcialmente realizadas:** o teste de usabilidade com 5 pessoas de fora da equipe (1.5.2) não coube no prazo; o fluxo foi validado pela equipe, e a verificação de navegadores terminou em 06/12 com 30 de 30 itens aprovados em Chrome, Firefox e Edge (ver [plano de qualidade](plano-de-qualidade.md)).
- **Lição para o próximo projeto:** começar a implementação logo depois da linha de base e acompanhar o cronograma pelo GitHub desde o primeiro dia; o atraso só ficou visível quando o primeiro marco técnico (MVP integrado, 13/11) chegou sem entregas.
