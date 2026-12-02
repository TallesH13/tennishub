# Teste de usabilidade e de compatibilidade entre navegadores

Relatório de validação da #31 (RNF06, RNF08, RNF03), contemplando os testes de usabilidade, compatibilidade entre navegadores, desempenho da consulta de horários e evidências automatizadas complementares.

## 1. Preparação

### Ambiente de validação automatizada

| Informação | Valor |
|---|---|
| Data | 02/12/2026 |
| Revisão avaliada | `2e98494` |
| Sistema operacional | Ubuntu 24.04 |
| Node.js | 24.23.0 |
| npm | 11.21.3 |
| Flutter | 3.50.1 |
| Dart | 3.14.0 |
| Vitest | 3.2.7 |

### Procedimento para validação prática

1. Suba o sistema como na apresentação: `.\demo.ps1` (Windows) ou `./demo.sh` (Linux).
2. Utilize a opção `--reset` somente em um banco destinado aos testes, com autorização para excluir os dados existentes.
3. Confira no terminal o passo 6: o tempo de resposta da consulta de horários deve ser inferior a 1,5 s (RNF03).
4. Abra `http://127.0.0.1:3000` no navegador do teste, em uma janela anônima.
5. Verifique se existe pelo menos uma quadra disponível para amanhã às 19h.
6. Tenha um cronômetro para registrar o tempo de execução da tarefa.

## 2. Teste de usabilidade (RNF08)

**Quem:** pelo menos 5 pessoas de fora da equipe, que nunca utilizaram o sistema.

**O que dizer ao participante (sempre igual):**

> "Este é um site para reservar quadras de tênis. Agende uma quadra para **amanhã às 19h**, utilizando um nome e um telefone fictícios. Eu não vou ajudar; se travar, me avise que paramos. Pode começar."

**Regras para quem aplica:**

- Comece o cronômetro quando a pessoa iniciar a interação com o site e pare quando a tela de confirmação com o código aparecer.
- Não ajude nem indique quais ações devem ser realizadas.
- Se a pessoa solicitar ajuda, registre o ponto de dificuldade e considere que a tarefa não foi concluída sem ajuda.
- Anote onde a pessoa hesitou, errou ou apresentou dificuldades.
- Ao final, pergunte: "O que foi mais difícil?" e registre a resposta.
- Utilize exclusivamente dados fictícios, sem armazenar informações pessoais dos participantes.
- Antes do próximo participante, garanta que exista uma quadra disponível às 19h, cancelando a reserva anterior ou restaurando os dados em um banco exclusivo de testes.

**Critério de aprovação individual:** concluir corretamente o agendamento para amanhã às 19h, recebendo o código de confirmação, em até 120 segundos e sem ajuda.

**Meta:** pelo menos 80% dos participantes devem atender ao critério de aprovação individual (4 de 5 participantes).

### Resultados

| # | Participante (perfil, sem nome) | Navegador | Tempo | Reserva correta? | Concluiu sem ajuda? | Observações |
|---|---|---|---|---|---|---|
| 1 | — | — | — | — | — | — |
| 2 | — | — | — | — | — | — |
| 3 | — | — | — | — | — | — |
| 4 | — | — | — | — | — | — |
| 5 | — | — | — | — | — | — |

**Resultado:** ainda não aferido.

O percentual de aprovação deve considerar todos os participantes avaliados, incluindo aqueles que não concluíram a tarefa ou solicitaram ajuda.

Cada problema encontrado deve ser registrado em uma issue com o rótulo `usabilidade`, identificando o participante pelo número correspondente.

## 3. Compatibilidade entre navegadores (RNF06)

A validação deve ser realizada nas versões atuais dos navegadores Chrome, Firefox e Edge, em ambiente desktop.

### Navegadores identificados no ambiente local

| Navegador | Versão identificada | Disponibilidade |
|---|---|---|
| Google Chrome | 156.0.8078.79 | Disponível |
| Mozilla Firefox | 161.0 | Disponível |
| Microsoft Edge | — | Não localizado no ambiente local |

Versões identificadas em 02/12/2026. A disponibilidade do navegador não comprova a compatibilidade funcional da aplicação.

### Checklist de compatibilidade

Legenda: ✔ (funcionou), ✘ (defeito identificado) ou — (não testado).

| Funcionalidade | Chrome | Firefox | Edge |
|---|---|---|---|
| Consulta de horários: trocar o dia, ver livres e ocupados | — | — | — |
| Agendamento: nome, telefone com máscara, confirmação e código | — | — | — |
| Copiar o código da reserva | — | — | — |
| Minha reserva: buscar, cancelar e remarcar | — | — | — |
| Limite de 2 por dia e horário ocupado (mensagens) | — | — | — |
| Login do proprietário, sessão e "Sair" | — | — | — |
| Painel: quadras, horários e bloqueios | — | — | — |
| Painel: agendamentos com filtros, realocar e cancelar | — | — | — |
| Relatório na tela e download do PDF, incluindo caracteres acentuados | — | — | — |
| Janela estreita (metade da tela) sem cortes | — | — | — |

**Resultado:** a compatibilidade funcional entre os navegadores ainda não foi aferida.

Os defeitos identificados durante a execução do checklist devem ser registrados com a funcionalidade afetada, navegador, versão e procedimento para reprodução.

## 4. Tempo de resposta (RNF03)

A consulta de disponibilidade deve apresentar tempo de resposta inferior a 1.500 ms.

O projeto possui dois mecanismos de validação desse requisito:

- Teste automatizado de integração em `api/test/integration/availability.test.ts`, que verifica o tempo de resposta da consulta em um cenário com 10 quadras cadastradas.
- Medição realizada no passo 6 do comando de demonstração, implementado na #33, utilizando o sistema integrado e o banco configurado.

No comando de demonstração, são realizadas duas requisições à API de disponibilidade. A primeira aquece a conexão e a segunda fornece o tempo de resposta registrado.

| Medição | Resultado | Meta | Situação |
|---|---|---|---|
| Teste automatizado de integração (`availability.test.ts`) | Aprovado no CI de 01/12/2026, conforme `testes.md` | Inferior a 1.500 ms | Aprovado no CI |
| Consulta de disponibilidade no passo 6 do `demo` | Não aferido | Inferior a 1.500 ms | Não avaliado |
| Carregamento da grade na interface | Não aferido | Inferior a 1.500 ms | Não avaliado |

O resultado do CI constitui uma evidência automatizada de desempenho da API. A medição no ambiente de apresentação é necessária para complementar a validação do requisito.

## 5. Defeitos e não conformidades

### Defeitos funcionais

Nenhuma falha foi identificada nos testes automatizados executados localmente em 02/12/2026. A identificação de defeitos relacionados à usabilidade e à compatibilidade depende da execução dos respectivos testes práticos.

| Issue | Descrição | Gravidade | Situação (corrigido ou justificativa) |
|---|---|---|---|
| — | Nenhum defeito funcional registrado nesta etapa | — | Validação prática não concluída |

### Auditoria de dependências

Em 02/12/2026, foram executados os comandos `npm audit` e `npm audit --omit=dev` na API.

| Ambiente | Moderadas | Altas | Críticas | Total |
|---|---:|---:|---:|---:|
| Dependências completas | 6 | 0 | 2 | 8 |
| Dependências de produção | 3 | 0 | 0 | 3 |

As ocorrências identificadas estão relacionadas às seguintes dependências:

| Dependência | Gravidade | Ambiente |
|---|---|---|
| `@vitest/mocker` | Moderada | Desenvolvimento |
| `tinypool` | Crítica | Desenvolvimento |
| `glob` | Moderada | Desenvolvimento e produção |
| `minimatch` | Moderada | Desenvolvimento e produção |

As duas vulnerabilidades críticas estão associadas à dependência transitiva `tinypool`, utilizada pelas ferramentas de testes. A auditoria restrita às dependências de produção não identificou vulnerabilidades altas ou críticas.

Não foram realizadas atualizações forçadas, pois as correções sugeridas pelo npm envolvem mudanças de versões principais do Vitest e do `node-pg-migrate`, com possibilidade de incompatibilidade.

O tratamento dessas vulnerabilidades deve ser encaminhado à equipe em uma atividade específica de manutenção e segurança. As ocorrências permanecem abertas até que sejam corrigidas ou formalmente avaliadas.

## 6. Validação automatizada complementar

Os testes automatizados existentes foram executados localmente em 02/12/2026, utilizando a revisão `2e98494`.

### Backend

Comandos executados na pasta `api`:

```bash
nvm use 24
npm ci
npm run test:unit
```

| Indicador | Resultado |
|---|---|
| Arquivos de testes aprovados | 12 de 12 |
| Testes unitários aprovados | 94 de 94 |
| Testes reprovados | 0 |
| Taxa de aprovação | 100% |
| Tempo total de execução | 7,80 s |

### Frontend

Comandos executados na pasta `app`:

```bash
flutter pub get
flutter analyze
flutter test
```

| Indicador | Resultado |
|---|---|
| Testes aprovados | 394 de 394 |
| Testes reprovados | 0 |
| Taxa de aprovação | 100% |
| Tempo total de execução | Aproximadamente 52 s |
| Análise estática | Nenhum problema identificado |

### Consolidação dos resultados locais

| Componente | Testes executados | Aprovados | Reprovados |
|---|---:|---:|---:|
| Backend (unitários) | 94 | 94 | 0 |
| Frontend | 394 | 394 | 0 |
| **Total** | **488** | **488** | **0** |

Todos os testes automatizados executados localmente foram aprovados.

### Evidências complementares do CI

A execução do CI registrada em 01/12/2026, no PR #80, apresentou 265 testes da API aprovados em 30 arquivos, conforme a [documentação de testes](testes.md).

| Indicador de cobertura da API | Resultado | Meta | Situação |
|---|---:|---:|---|
| Linhas | 91,68% | 80% | Aprovado |
| Instruções | 91,68% | 80% | Aprovado |
| Funções | 95,52% | 80% | Aprovado |
| Desvios | 88,88% | 75% | Aprovado |

A verificação de cobertura do frontend também foi aprovada no workflow de qualidade, considerando as metas de 85% de cobertura total e 90% de cobertura da lógica de negócio.

Os resultados históricos do CI são apresentados separadamente dos testes realizados localmente, evitando a duplicação da contagem de testes.

As evidências automatizadas complementam a avaliação da qualidade do sistema, mas não substituem a execução dos testes com participantes externos, a verificação funcional nos navegadores e a medição de desempenho no ambiente de apresentação.