# Encerramento do Projeto e Lições Aprendidas — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

## 1. Introdução

Este trabalho aplicou os conceitos de gerência de projetos do Guia PMBOK ao desenvolvimento de um sistema web de agendamento de quadras de tênis, o TennisHub. O enunciado definiu dois usuários: o **cliente**, que consulta quadras e horários e agenda 1 hora sem criar conta (no máximo 2 por dia), e o **proprietário**, que faz login, gerencia quadras e horários, consulta os agendamentos e emite relatórios de locações.

O grupo produziu os artefatos de planejamento ([Documento de Visão](documento-de-visao.md), [requisitos](../requisitos.md), [EAP](eap.md), [cronograma](cronograma.md), [plano de riscos](plano-de-riscos.md), [plano de qualidade](plano-de-qualidade.md) e [planilha de custos](planilha-de-custos.md)) e, a partir deles, executou o projeto até um protótipo funcional em Flutter Web, com API em Node.js + TypeScript e banco PostgreSQL. Este documento fecha o projeto: compara o planejado com o realizado e registra o que o grupo aprendeu.

## 2. O que foi entregue

- **Protótipo funcional** com todos os requisitos do MVP (RF01 a RF10): consulta pública de horários, reserva de 1 hora com código, limite de 2 por dia por telefone, cancelamento e remarcação pelo cliente, login do proprietário, gestão de quadras e horários, consulta e realocação de agendamentos e relatório de locações em tela e em PDF.
- **Regras críticas garantidas no banco de dados**, além do código: nenhuma reserva duplicada mesmo com pedidos simultâneos (25 pedidos ao mesmo horário geram uma única reserva).
- **665 testes automatizados** (271 na API e 394 no app), com cobertura de 92% na API e 95% no app, rodando em todo Pull Request.
- **Execução local com um comando**, sem custo de hospedagem, e plano B com PostgreSQL local.
- **Artefatos de gerência atualizados** até o encerramento, no repositório público: <https://github.com/TallesH13/tennishub>.

## 3. Planejado contra realizado

| Dimensão | Planejado (linha de base) | Realizado |
|---|---|---|
| Escopo | MVP (RF01 a RF10); módulos complementares só com solicitação de mudança | MVP completo; módulos complementares mantidos no backlog (decisão de 10/11) |
| Prazo | Desenvolvimento de 13/10 a 13/11; trabalho pronto em 01/12; reserva de 01 a 04/12 | Código de 08/11 a 04/12, em 4 ciclos; reserva consumida; entrega em 06/12 |
| Custo | R$ 20.480 em atividades + R$ 2.048 de contingência; infraestrutura de custo zero | Nenhum gasto em dinheiro; valor agregado de 99,5% do planejado; horas reais não apontadas |
| Qualidade | Metas de testes, cobertura, desempenho, segurança, navegadores e usabilidade | Metas atingidas, exceto Edge (não testado) e medição de usabilidade com pessoas de fora (não realizada) |

## 4. Lições aprendidas

**O que funcionou**

- **Garantir as regras no banco e testar desde o início.** A restrição de unicidade por quadra e horário e os testes de concorrência fizeram o risco de reserva duplicada (R01) nunca se materializar.
- **Ligar cada cenário da Visão a um teste.** Os cenários Dado/Quando/Então viraram testes automatizados, o que evitou interpretações diferentes das regras entre os integrantes (R02).
- **Decidir o escopo cedo.** Fixar o MVP no marco de 10/11 e deixar os módulos complementares no backlog liberou a equipe para entregar bem o que o enunciado pedia (R03).
- **CI obrigatório e PRs pequenos.** Nenhum código entrou na `develop` ou na `main` sem passar pelos testes, o que manteve o sistema funcionando mesmo com muitas entregas nos últimos dias.
- **Registrar premissas em um só lugar.** A issue de premissas (D01 a D18) evitou decisões contraditórias onde o Documento de Visão era omisso.
- **Revisão de segurança dedicada.** Encontrou dados pessoais indo para o log, um problema que os testes funcionais não pegariam.

**O que faríamos diferente**

- **Começar a implementação logo depois da linha de base.** O planejamento ficou pronto no fim de outubro, mas o código só começou em 08/11. Esse foi o maior desvio do projeto (R04).
- **Acompanhar o cronograma pelo GitHub desde o primeiro dia**, com milestones por ciclo, para o atraso aparecer antes do primeiro marco técnico.
- **Apontar horas por issue**, para que o controle por valor agregado use o custo real e não uma simulação.
- **Integrar app e API mais cedo.** O app foi construído por um tempo contra dados falsos; a integração no fim concentrou ajustes.
- **Reservar tempo para os testes com pessoas** no meio do projeto, e não no fim, quando a pressão do prazo empurrou a medição de usabilidade para fora.
- **Marcar os critérios de aceitação ao fechar cada issue**, para a rastreabilidade ficar visível sem precisar abrir os testes.

## 5. Trabalho em equipe e comunicação

A equipe dividiu o trabalho por áreas, conforme o cronograma: telas do cliente e usabilidade, painel do proprietário e integração, modelo de dados e núcleo de agendamento, API do proprietário e infraestrutura, e gestão, relatório e qualidade. Durante a execução, essa divisão foi ajustada: integrantes com mais disponibilidade em cada semana assumiram issues de outras áreas, o que manteve o caminho crítico andando nos períodos de provas.

A comunicação usou o grupo de mensagens para combinados rápidos e o GitHub como registro formal: decisões e premissas nas issues #1 e #2, uma issue por entrega, Pull Requests com descrição e CI obrigatório. A decisão conjunta de não exigir aprovação de outro integrante para o merge (só CI verde) deu agilidade, e a revisão ficou recomendada para mudanças maiores.

## 6. Limitações e próximos passos

O protótipo entrega o que o enunciado pede, com qualidade medida. O prazo do semestre não comportou algumas verificações e evoluções, que ficam documentadas como próximos passos de uma versão futura:

| Item | Situação | Próximo passo |
|---|---|---|
| Módulos complementares (instrutores, controle de pagamento, loja, almoxarifado, gamificação) | Fora do escopo desta versão | Backlog nas issues #36 a #42, a entrar por solicitação de mudança, com atualização do cronograma e dos custos |
| Teste de usabilidade com 5 pessoas de fora da equipe (RNF08) | Roteiro pronto; fluxo validado pela equipe | Aplicar o roteiro de `docs/usabilidade.md` e registrar os tempos |
| Teste no Microsoft Edge (RNF06) | Chrome e Firefox validados | Executar o checklist de navegadores no Edge |
| Notificação automática ao cliente | Aviso por telefone (D05) | Envio por e-mail, WhatsApp ou SMS, como prevê o RNF02 para os módulos complementares |
| Implantação real com HTTPS | Execução local em HTTP | Hospedar com certificado TLS quando houver orçamento |
| Rotina de anonimização dos dados (D18) | Política descrita | Tarefa agendada para anonimizar reservas com mais de 12 meses |
| Ferramentas de desenvolvimento com alertas moderados | Sem impacto em produção | Atualizar as ferramentas de migração e de teste |

## 7. Encerramento

O projeto foi encerrado em 06/12/2026 com o protótipo funcional, os artefatos de gerência atualizados e o código no repositório público. Os objetivos do trabalho foram atingidos: o grupo planejou com a EAP, o cronograma, os custos, os riscos e a qualidade, executou o plano, mediu os resultados e ajustou o curso quando o cronograma desviou, mantendo o escopo do MVP e a qualidade dentro das metas.
