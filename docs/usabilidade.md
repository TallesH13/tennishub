# Teste de usabilidade e de compatibilidade entre navegadores

Relatório de validação da #31 (RNF06, RNF08, RNF03), contemplando a avaliação funcional da aplicação, a compatibilidade entre navegadores, o desempenho da consulta de horários e as evidências automatizadas de qualidade do sistema.

## 1. Ambiente de validação

As verificações foram realizadas em 02/12/2026 e 06/12/2026, considerando as revisões `2e98494` e `ef13e0b` do sistema, respectivamente.

| Informação | Valor |
|---|---|
| Sistema operacional | Ubuntu 24.04 |
| Node.js | 24.23.0 |
| npm | 11.21.3 |
| Flutter | 3.50.1 |
| Dart | 3.14.0 |
| Vitest | 3.2.7 |
| Banco de dados | PostgreSQL no Neon Serverless |
| Região do banco | AWS South America East 1 (São Paulo) |
| Ambiente de banco | Projeto independente de validação |
| Modo de execução | Flutter Web Release integrado à API HTTP |
| Endereço da aplicação | `http://127.0.0.1:3000` |

O sistema foi inicializado na avaliação de 02/12/2026 utilizando o procedimento de demonstração implementado na #33.

```bash
nvm use 24
./demo.sh
```

### Inicialização do sistema

| Etapa | Resultado |
|---|---|
| Conexão com o PostgreSQL | Aprovado |
| Aplicação das cinco migrations | Aprovado |
| Criação das três quadras de exemplo | Aprovado |
| Criação das duas reservas de exemplo | Aprovado |
| Compilação do Flutter Web em modo release | Aprovado |
| Inicialização da API integrada ao frontend | Aprovado |
| Consulta de disponibilidade | Aprovado |

Todas as etapas necessárias para a inicialização do sistema foram executadas com sucesso.

A configuração utilizou um banco independente para evitar interferências nos dados dos demais integrantes da equipe. As credenciais foram mantidas no arquivo local `.env`, protegido pelo `.gitignore`.

## 2. Teste de usabilidade (RNF08)

### Metodologia

O teste de usabilidade considera a participação de pelo menos cinco pessoas externas à equipe de desenvolvimento, sem experiência prévia com o sistema.

A tarefa apresentada ao participante é:

> "Este é um site para reservar quadras de tênis. Agende uma quadra para amanhã às 19h, utilizando um nome e um telefone fictícios. Eu não vou ajudar; se travar, me avise que paramos. Pode começar."

### Procedimento

- Garantir a disponibilidade de pelo menos uma quadra no horário solicitado.
- Iniciar o cronômetro quando o participante começar a interação.
- Encerrar a contagem quando a confirmação da reserva for apresentada.
- Não fornecer instruções adicionais durante a execução.
- Registrar dificuldades, erros, solicitações de ajuda ou desistências.
- Utilizar exclusivamente dados fictícios.
- Restaurar a disponibilidade do horário antes do próximo participante.
- Registrar os problemas identificados em issues específicas.

O critério de aprovação individual consiste em concluir corretamente o agendamento para a data e o horário solicitados, recebendo o código de confirmação em até 120 segundos e sem auxílio.

A meta estabelecida é de pelo menos 80% de aprovação, correspondente a quatro dos cinco participantes.

### Validação funcional do fluxo de agendamento

Durante os testes manuais realizados pela equipe, o fluxo público de agendamento foi executado com sucesso.

| Verificação | Resultado |
|---|---|
| Acesso público sem autenticação | Aprovado |
| Seleção da data desejada | Aprovado |
| Identificação de horários disponíveis | Aprovado |
| Seleção de uma quadra | Aprovado |
| Preenchimento dos dados do cliente | Aprovado |
| Confirmação do agendamento | Aprovado |
| Geração do código de confirmação | Aprovado |
| Feedback de conclusão da tarefa | Aprovado |
| Consulta da reserva | Aprovado |
| Remarcação da reserva | Aprovado |
| Cancelamento da reserva | Aprovado |

O cenário inicial de referência consistiu no agendamento da Quadra 3 (rápida), em 03/12/2026, das 19h às 20h. Posteriormente, a reserva foi remarcada para as 16h do mesmo dia, preservando seu código original, e cancelada com sucesso.

O sistema apresentou mensagens de confirmação e orientação ao usuário durante as operações.

### Resultado da avaliação

A validação funcional demonstrou que o fluxo de agendamento pode ser executado integralmente por meio da interface pública.

Entretanto, não foi registrada uma avaliação cronometrada com cinco participantes externos à equipe. Portanto, não há uma amostra suficiente para determinar o percentual de usuários que concluem a tarefa em até dois minutos sem auxílio.

O RNF08 possui evidências funcionais favoráveis, mas sua meta quantitativa de usabilidade permanece não aferida.

## 3. Compatibilidade entre navegadores (RNF06)

A aplicação foi submetida a verificações manuais em navegadores desktop, utilizando o sistema integrado à API e ao banco de dados PostgreSQL.

A matriz de compatibilidade contempla os três navegadores estabelecidos nos critérios de aceitação da Issue #31: Google Chrome, Mozilla Firefox e Microsoft Edge.

### Navegadores

| Navegador | Versão | Data da avaliação | Situação |
|---|---|---|---|
| Google Chrome | 156.0.8078.79 | 02/12/2026 | Avaliado |
| Mozilla Firefox | 161.0 | 02/12/2026 | Avaliado |
| Microsoft Edge | 158.0.4370.61 | 06/12/2026 | Avaliado |

### Checklist de compatibilidade

Legenda: ✔ (aprovado), ✘ (reprovado), — (não avaliado).

| Funcionalidade | Chrome | Firefox | Edge |
|---|:---:|:---:|:---:|
| Consulta de horários: trocar o dia, visualizar horários livres e ocupados | ✔ | ✔ | ✔ |
| Agendamento: nome, telefone, confirmação e código | ✔ | ✔ | ✔ |
| Copiar o código da reserva | ✔ | ✔ | ✔ |
| Minha reserva: consultar, cancelar e remarcar | ✔ | ✔ | ✔ |
| Limite de duas reservas por dia e tratamento de horários ocupados | ✔ | ✔ | ✔ |
| Login do proprietário, sessão e logout | ✔ | ✔ | ✔ |
| Painel: quadras, horários e bloqueios | ✔ | ✔ | ✔ |
| Painel: agendamentos, filtros, realocação e cancelamento | ✔ | ✔ | ✔ |
| Relatório de locações e download do PDF | ✔ | ✔ | ✔ |
| Interface em janela estreita | ✔ | ✔ | ✔ |

Os resultados foram registrados a partir das verificações manuais realizadas pelo integrante responsável pela validação, complementadas pelas capturas de tela dos cenários executados no Chrome.

### Verificações funcionais complementares

Durante a execução dos testes, foram observados os seguintes comportamentos:

- Apresentação das quadras cadastradas e dos respectivos horários.
- Identificação visual dos horários livres e ocupados.
- Confirmação de reservas com duração de uma hora.
- Geração de código de confirmação com oito caracteres.
- Preservação do código após a remarcação.
- Atualização do estado da reserva após o cancelamento.
- Apresentação da mensagem de limite de duas reservas diárias.
- Rejeição de dados inválidos na autenticação do proprietário.
- Acesso ao painel administrativo com credenciais válidas.
- Visualização das reservas e dos respectivos estados no painel.
- Geração, download e abertura de relatório em PDF.
- Renderização adequada de caracteres acentuados no PDF.
- Tratamento de relatório sem locações no período selecionado.
- Encerramento da sessão do proprietário.
- Adaptação da interface em janela estreita.

### Consolidação dos resultados

| Navegador | Aprovados | Reprovados | Não avaliados |
|---|---:|---:|---:|
| Google Chrome | 10 | 0 | 0 |
| Mozilla Firefox | 10 | 0 | 0 |
| Microsoft Edge | 10 | 0 | 0 |
| **Total** | **30** | **0** | **0** |

As 30 verificações executadas foram aprovadas, correspondendo a uma taxa de aprovação de 100% entre os cenários avaliados.

A cobertura da matriz de compatibilidade foi de 100%, contemplando os três navegadores previstos.

Não foram identificadas falhas funcionais impeditivas nos navegadores avaliados.

**Resultado do RNF06: aprovado no escopo da matriz de compatibilidade estabelecida.**

## 4. Tempo de resposta (RNF03)

O requisito estabelece que o tempo de resposta da consulta de disponibilidade deve ser inferior a 1.500 ms.

A avaliação utilizou o mecanismo de medição implementado na #33, executado durante a inicialização do sistema em modo de apresentação.

O script realiza duas requisições à API de disponibilidade. A primeira aquece a conexão e a segunda registra o tempo de resposta, incluindo o recebimento do conteúdo retornado pela API.

### Resultados de desempenho

Medições realizadas em 02/12/2026.

| Indicador | Resultado |
|---|---:|
| Primeira consulta ao banco na verificação inicial | 1.487 ms |
| Segunda consulta ao banco na verificação inicial | 19 ms |
| Primeira consulta ao banco durante o demo | 199 ms |
| Segunda consulta ao banco durante o demo | 18 ms |
| Compilação do Flutter Web | 88,8 s |
| Tempo de resposta da API de disponibilidade | 212 ms |
| Limite estabelecido pelo RNF03 | 1.500 ms |

### Avaliação da meta

| Indicador | Resultado |
|---|---|
| Tempo registrado | 212 ms |
| Margem em relação ao limite | 1.288 ms |
| Percentual do limite utilizado | 14,13% |
| Percentual abaixo do limite | 85,87% |
| Resultado da medição | Aprovado |

A consulta de disponibilidade apresentou tempo de resposta significativamente inferior ao limite estabelecido.

### Evidência automatizada complementar

O teste de integração localizado em `api/test/integration/availability.test.ts` verifica o desempenho da consulta em um cenário com dez quadras cadastradas, utilizando a condição:

```typescript
expect(elapsedMs).toBeLessThan(1500);
```

O teste integra o conjunto de verificações automatizadas registrado em [testes.md](testes.md).

| Mecanismo | Resultado | Situação |
|---|---|---|
| Teste automatizado de integração | Aprovado no CI registrado em 01/12/2026 | Aprovado |
| Consulta de disponibilidade no passo 6 do demo | 212 ms | Aprovado |
| Exibição da grade no Chrome, Firefox e Edge | Funcionamento confirmado | Aprovado funcionalmente |
| Tempo de renderização visual da grade | Não mensurado separadamente | Não aferido |

O RNF03 apresentou resultado satisfatório na medição da API, utilizando o modo de execução previsto para a apresentação e um banco Neon independente na região de São Paulo.

A medição representa o tempo da requisição HTTP e não inclui uma aferição específica do tempo de renderização da interface. Também não constitui garantia de desempenho para todas as condições de rede ou para outras instâncias do banco.

**Resultado do RNF03: aprovado na medição de resposta da API realizada.**

## 5. Defeitos e não conformidades

### Defeitos funcionais

Os testes automatizados e as verificações manuais realizadas nos navegadores avaliados não identificaram falhas funcionais impeditivas nos cenários executados.

| Ocorrência | Gravidade | Situação |
|---|---|---|
| Falhas nos testes automatizados locais | — | Nenhuma registrada |
| Defeitos funcionais impeditivos nos navegadores avaliados | — | Nenhum registrado |
| Abreviação de textos em colunas do painel administrativo | Baixa, observação visual | Não impeditiva; considerar melhoria de apresentação |

### Auditoria de dependências

A auditoria de segurança da API foi executada em 02/12/2026, utilizando os comandos:

```bash
npm audit
npm audit --omit=dev
```

| Ambiente | Moderadas | Altas | Críticas | Total |
|---|---:|---:|---:|---:|
| Dependências completas | 6 | 0 | 2 | 8 |
| Dependências de produção | 3 | 0 | 0 | 3 |

As ocorrências estão relacionadas às seguintes dependências:

| Dependência | Gravidade | Ambiente |
|---|---|---|
| `@vitest/mocker` | Moderada | Desenvolvimento |
| `tinypool` | Crítica | Desenvolvimento |
| `glob` | Moderada | Desenvolvimento e produção |
| `minimatch` | Moderada | Desenvolvimento e produção |

As vulnerabilidades críticas identificadas estão associadas à dependência transitiva `tinypool`, utilizada pelas ferramentas de testes.

Referências das ocorrências críticas:

- [GHSA-5gmw-xhrv-c9v3](https://github.com/advisories/GHSA-5gmw-xhrv-c9v3).
- [GHSA-85c8-ppgw-ccpr](https://github.com/advisories/GHSA-85c8-ppgw-ccpr).

A auditoria das dependências de produção não apresentou vulnerabilidades altas ou críticas na execução registrada.

### Justificativa para manutenção das versões

As correções sugeridas pelo npm envolvem atualizações de versões principais do Vitest e do `node-pg-migrate`, com possibilidade de incompatibilidade com as configurações e implementações existentes.

Não foi executado o comando `npm audit fix --force`, evitando alterações não controladas nas dependências do projeto durante a etapa de validação.

Recomenda-se o tratamento dessas ocorrências em uma atividade específica de manutenção e segurança, contemplando:

- Avaliação da exposição às vulnerabilidades identificadas.
- Atualização controlada das dependências.
- Verificação de compatibilidade.
- Execução dos testes de regressão.
- Realização de uma nova auditoria de segurança.

As vulnerabilidades permanecem registradas e não devem ser consideradas corrigidas. O encaminhamento em uma issue específica de manutenção deve ser realizado pela equipe.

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

Os resultados históricos do CI são apresentados separadamente dos testes locais, evitando a duplicação da contagem.

## 7. Consolidação dos requisitos não funcionais

| Requisito | Critério | Resultado | Avaliação |
|---|---|---|---|
| RNF03 | Tempo de resposta inferior a 1.500 ms | 212 ms na consulta da API | Aprovado na medição realizada |
| RNF06 | Compatibilidade entre Chrome, Firefox e Edge | 30 de 30 verificações aprovadas | Aprovado |
| RNF08 | 80% dos participantes concluem o agendamento em até dois minutos sem ajuda | Fluxo funcional aprovado | Meta quantitativa não aferida |

### Indicadores gerais de qualidade

| Indicador | Resultado |
|---|---|
| Testes automatizados locais aprovados | 488 de 488 |
| Taxa de aprovação dos testes automatizados | 100% |
| Verificações manuais de compatibilidade aprovadas | 30 de 30 executadas |
| Taxa de aprovação dos cenários manuais executados | 100% |
| Cobertura da matriz de compatibilidade | 100% |
| Navegadores avaliados funcionalmente | 3 de 3 |
| Tempo de resposta da API de disponibilidade | 212 ms |
| Falhas funcionais impeditivas identificadas | 0 |
| Problemas identificados pela análise estática do Flutter | 0 |
| Vulnerabilidades críticas em produção na auditoria registrada | 0 |

## 8. Conclusão

A avaliação demonstrou que o TennisHub apresenta comportamento funcional satisfatório nos cenários executados, com integração entre o frontend Flutter Web, a API Node.js e o banco PostgreSQL no Neon Serverless.

Os 488 testes automatizados executados localmente foram aprovados, sem falhas registradas. A análise estática do frontend também foi concluída sem problemas.

Nos navegadores Google Chrome, Mozilla Firefox e Microsoft Edge, as verificações manuais confirmaram o funcionamento dos fluxos públicos e administrativos, incluindo consulta de horários, agendamento, remarcação, cancelamento, autenticação, gestão de quadras, gestão de agendamentos e emissão de relatórios em PDF.

A consulta de disponibilidade apresentou tempo de resposta de 212 ms, atendendo ao limite estabelecido de 1.500 ms na medição realizada.

A auditoria de dependências não identificou vulnerabilidades altas ou críticas em produção na execução registrada, embora tenham sido documentadas ocorrências moderadas e vulnerabilidades críticas em ferramentas de desenvolvimento, destinadas à avaliação e manutenção específicas.

As limitações da avaliação consistem na ausência de uma avaliação cronometrada com cinco participantes externos à equipe e na ausência de uma medição isolada do tempo de renderização visual da grade.

Dessa forma, os resultados fornecem evidências favoráveis da qualidade funcional, da compatibilidade nos navegadores avaliados e do desempenho da API, preservando a rastreabilidade das verificações realizadas e a transparência quanto aos limites da avaliação.