# Plano de Gerenciamento de Riscos — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · Versão 1.2 · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

## Histórico da revisão

| Data | Versão | Descrição | Autor |
|---|---|---|---|
| 25/10/2026 | 1.0 | Versão inicial do Plano de Gerenciamento de Riscos | Equipe do projeto |
| 29/10/2026 | 1.1 | Alinhamento com o Documento de Visão 6.0, o cronograma e a planilha de custos (escopo do MVP, caminho crítico, reservas e responsáveis; R02 e R07 trocados por riscos internos ao projeto) | Mateus Serretti |
| 06/12/2026 | 1.2 | Monitoramento até o encerramento: desfecho de cada risco, reclassificação do R04, ajuste do R07 e do R10 à execução local, novos riscos R11 a R15 e uso das reservas | Talles Lima |

## 1. Introdução

Este documento lista os riscos do projeto TennisHub, levantados a partir do [Documento de Visão](documento-de-visao.md), do [cronograma](cronograma.md) e da [planilha de custos](planilha-de-custos.md). O gerente de projeto é o Talles, e cada risco tem como responsável o integrante dono do pacote de trabalho afetado. Para cada risco foi definido o que fazer para evitar que aconteça (mitigação) e o que fazer se acontecer (contingência). Os riscos foram revisados a cada ciclo, e esta versão registra o que de fato aconteceu.

## 2. Classificação

Probabilidade e impacto recebem um nível (Alta, Média ou Baixa), e o grau do risco vem do cruzamento dos dois.

| Nível | Probabilidade | Impacto |
|---|---|---|
| Alta | Provável (mais de 50%) | Compromete a entrega ou uma função principal |
| Média | Possível (20% a 50%) | Causa atraso ou retrabalho, mas a entrega se mantém |
| Baixa | Pouco provável (menos de 20%) | Problema pequeno, resolvido em até uma semana |

| Probabilidade \ Impacto | Baixa | Média | Alta |
|---|---|---|---|
| **Baixa** | Baixo | Baixo | Moderado |
| **Média** | Baixo | Moderado | Alto |
| **Alta** | Moderado | Alto | Crítico |

## 3. Lista de riscos

| ID | Risco | Categoria | Prob. | Impacto | Grau | Situação final |
|---|---|---|---|---|---|---|
| R01 | Reservas duplicadas no mesmo horário | Técnico | Média | Alta | Alto | Não ocorreu |
| R02 | Regras do enunciado mal interpretadas ou implementadas errado (limite de 2 por dia, horário de 1 hora) | Escopo | Média | Alta | Alto | Não ocorreu |
| R03 | Escopo total (MVP + módulos complementares) maior do que a equipe consegue entregar | Escopo | Alta | Alta | Crítico | Evitado (decisão de 10/11) |
| R04 | Atraso nas atividades do caminho crítico | Cronograma | **Alta** | **Alta** | **Crítico** (era Alto) | Ocorreu |
| R05 | Integrante indisponível | Equipe | Alta | Média | Alto | Ocorreu parcialmente |
| R06 | Mudança de critérios ou falha de comunicação com o professor | Externo | Média | Média | Moderado | Ocorreu (tratado) |
| R07 | Conflitos de código e perda de trabalho no repositório | Ferramentas | Média | Média | Moderado | Ocorreu, sem perda |
| R08 | Dificuldade com Flutter Web | Técnico | Alta | Média | Alto | Não ocorreu como impedimento |
| R09 | Pontuação e ranking calculados errado (gamificação) | Técnico | Baixa | Média | Baixo | Não se aplica (módulo fora do escopo) |
| R10 | Acesso indevido a dados dos usuários | Técnico | Baixa | Alta | Moderado | Ocorreu e foi corrigido |
| R11 | Falha do ambiente local, da internet ou do Neon na apresentação | Técnico | Média | Alta | Alto | Mitigado (plano B pronto) |
| R12 | Ambientes de desenvolvimento diferentes entre os integrantes | Ferramentas | Média | Média | Moderado | Ocorreu (tratado) |
| R13 | Primeira consulta lenta no Neon (banco "dorme") estoura o RNF03 | Técnico | Alta | Média | Alto | Mitigado |
| R14 | Dependência com vulnerabilidade alta ou crítica perto da entrega | Técnico | Média | Média | Moderado | Ocorreu (tratado) |
| R15 | Entregas acumuladas no fim do prazo, sem tempo para os testes com usuários | Cronograma | Alta | Média | Alto | Ocorreu |

R11 a R13 entraram no replanejamento de 10 a 12/11, com a execução local e o banco no Neon; R14 e R15 foram identificados durante os Ciclos 3 e 4.

## 4. Mitigação, contingência e desfecho

| ID | Mitigação (antes) | Contingência (se acontecer) | Responsável | O que aconteceu |
|---|---|---|---|---|
| R01 | Restrição de unicidade no banco e teste de pedidos simultâneos | Cancelar a reserva mais recente, avisar o cliente e corrigir a regra | Samuel | Índice único parcial por quadra e horário, travas dentro de transação e testes de concorrência desde o primeiro ciclo: 25 pedidos simultâneos geram 1 reserva. |
| R02 | Ligar cada regra a um RF, uma história e um teste | Corrigir na atividade de correção de defeitos | Talles | Cada cenário da Visão virou teste automatizado ([testes.md](../testes.md)); o "por dia" foi fixado como dia do jogo (D01) e confirmado pelo grupo. |
| R03 | Manter na linha de base só o MVP e decidir no marco de 10/11 | Cortar o opcional, começando pela gamificação | Talles | No marco de 10/11 o grupo decidiu deixar os módulos complementares no backlog (issues #36 a #42). Nenhum foi implementado e o MVP saiu completo. |
| R04 | Acompanhar o cronograma toda semana e priorizar o caminho crítico | Usar a reserva de 4 dias úteis e cortar itens opcionais | Talles | O código começou em 08/11 (previsto: 13/10). Replanejado em 4 ciclos; os Ciclos 1, 2 e 3 terminaram 9, 11 e 4 dias corridos depois dos prazos, e a reserva de contingência foi consumida inteira. Nenhum requisito do MVP foi cortado. Reclassificado para Crítico. |
| R05 | Combinar as semanas de prova e ter substituto para cada parte | Redistribuir as tarefas e reduzir o escopo | Talles | Houve períodos de menor disponibilidade por provas e outras disciplinas. Issues foram redistribuídas entre os integrantes durante os ciclos (por exemplo, API do relatório, tela "Minha reserva", testes de regras e empacotamento), sem perda de escopo. |
| R06 | Reler o enunciado a cada entrega e tirar dúvidas com o professor | Ajustar primeiro os documentos e depois o sistema | Talles | Na reta final o professor pediu os documentos atualizados no repositório. Os artefatos foram consolidados em `docs/gerencia` na versão de entrega. |
| R07 | Uma branch por funcionalidade, pull request antes de juntar e commits frequentes | Recuperar a versão anterior pelo histórico do Git | Tulio | Houve um PR revertido (#44) e envios recusados por branch desatualizada, resolvidos com merge, sem perda de trabalho. Mitigação em vigor: `main` e `develop` protegidas, PR obrigatório com CI verde; revisão por colega recomendada, mas não obrigatória (decisão do grupo). |
| R08 | Protótipo pequeno no início e revisão de código | Pedir ajuda e simplificar as telas pesadas | Mateus | Todas as telas do MVP foram entregues, com 394 testes no app e cobertura acima da meta. |
| R09 | Calcular os pontos no servidor e testar as regras | Recalcular pelo histórico ou desligar o ranking | Samuel | Não se aplica: a gamificação ficou no backlog. |
| R10 | Controlar o que cada usuário vê, hash de senha, HTTPS em implantação real, nenhuma chave no repositório | Trocar chaves e senhas e avisar os usuários | Tulio | A revisão de segurança (#32) encontrou nome e telefone de clientes indo para o log pela URL dos filtros do painel. Corrigido no mesmo dia, com teste. Rotas do proprietário respondem 401 sem login (teste automático), rotas públicas não devolvem dados pessoais e há verificação de segredos em todo PR. Em `localhost` a comunicação é HTTP; o HTTPS vale para uma implantação real. |
| R11 | Comando único testado, ensaio, PostgreSQL local como plano B, vídeo e segunda máquina | Trocar a `DATABASE_URL` para o PostgreSQL local; se não der, apresentar o vídeo | Tulio | Comando `demo.sh` / `demo.ps1` com `--reset`; plano B validado com PostgreSQL local, trocando só a `DATABASE_URL`. |
| R12 | Versões fixadas e documentadas; CI como referência | Ajustar a máquina que divergir | Tulio | Diferença de quebra de linha entre Windows e Linux fez o formatador acusar arquivos só no Windows; ajustado. O CI serviu de referência comum. |
| R13 | Acordar o banco antes de apresentar e medir a primeira consulta | Usar o PostgreSQL local | Samuel | O passo 1 do `demo` acorda o Neon e o passo 6 mede a grade: 212 ms no Neon (primeira consulta de 1.487 ms, dentro do limite). |
| R14 | Auditoria de dependências em todo PR e Dependabot semanal | Atualizar ou fixar a dependência no mesmo dia | Samuel | Alerta crítico no `cross-spawn`, barrado pela verificação automática e corrigido em 01/12. Restam alertas moderados só em ferramentas de migração e de teste, sem impacto em produção. |
| R15 | Ciclos semanais, PRs pequenos e roteiros de teste prontos | Reduzir o teste de usabilidade ao mínimo e registrar a limitação | Talles | A maior parte das entregas se concentrou entre 26/11 e 01/12. O teste no Edge foi feito no último dia (06/12); o teste cronometrado com 5 pessoas de fora não coube no prazo, e a limitação está registrada no [plano de qualidade](plano-de-qualidade.md). |

## 5. Reservas

- **Reserva de contingência de custo:** 10% do subtotal das atividades (R$ 2.048), para os riscos R01, R02, R04, R05, R07 e R08, e agora também R11 a R15. Como a infraestrutura foi de custo zero, a reserva foi consumida em **tempo da equipe**, não em dinheiro (ver [planilha de custos](planilha-de-custos.md)).
- **Reserva de contingência de cronograma:** 4 dias úteis (01 a 04/12), consumidos integralmente pelo Ciclo 4.
- **Reserva gerencial (5%):** para riscos não identificados, fora da linha de base. Não foi usada.

## 6. Resumo para o encerramento

| Desfecho | Riscos |
|---|---|
| Ocorreram | R04, R05 (parcial), R06, R07, R10, R12, R14, R15 |
| Mitigados sem ocorrer | R01, R02, R08, R11, R13 |
| Evitados por decisão de escopo | R03 |
| Não se aplicam | R09 |

A principal lição é que o risco de cronograma (R04) era o mais provável e o de maior efeito, e se confirmou pelo início tardio da implementação. As respostas que funcionaram foram as de processo: ciclos curtos com milestone, CI obrigatório e testes escritos junto com o código. As regras críticas do negócio (R01 e R02) nunca falharam, porque foram garantidas no banco e cobertas por testes desde o começo.
