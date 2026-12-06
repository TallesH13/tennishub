# Plano de Gerenciamento da Qualidade — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · Versão 1.0 · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

## Histórico da revisão

| Data | Versão | Descrição | Autor |
|---|---|---|---|
| 06/12/2026 | 1.0 | Plano consolidado: critérios e métricas do produto e do projeto, garantia e controle da qualidade, resultados medidos na entrega e não conformidades | Talles Lima |

Os critérios deste plano foram aplicados desde o primeiro ciclo de desenvolvimento (21/11), na forma da definição de pronto (issue #2), do CI obrigatório e da rotina de qualidade e segurança; esta versão os consolida em um documento e registra os resultados.

## 1. Objetivo

Definir como a qualidade do TennisHub é planejada, garantida e controlada, com critérios e métricas verificáveis para o **produto** (o sistema) e para o **projeto** (o processo de desenvolvimento). O plano considera o escopo da [EAP](eap.md), o [cronograma](cronograma.md), a [planilha de custos](planilha-de-custos.md) e os riscos do [plano de riscos](plano-de-riscos.md), em especial R01 (reserva duplicada), R02 (regra mal implementada) e R10 (acesso indevido a dados).

## 2. Padrões e referências

- Requisitos e cenários de teste do [Documento de Visão](documento-de-visao.md) e do [documento de requisitos](../requisitos.md).
- Guia PMBOK: planejar o gerenciamento da qualidade, realizar a garantia da qualidade e controlar a qualidade.
- OWASP Top 10 (2021) e Lei Geral de Proteção de Dados (LGPD) para segurança e privacidade.
- Convenções do repositório: Conventional Commits, lint do Flutter (`flutter_lints` e regras extras de segurança) e ESLint/Prettier na API.

## 3. Critérios e métricas do produto

| Característica | Requisito | Métrica | Meta | Como é medida |
|---|---|---|---|---|
| Corretude das regras | RF02, RF03, RF04 | Cenários do MVP com teste automatizado passando | 100% | Suíte de testes da API e do app, no CI |
| Integridade sob concorrência | RNF01 | Reservas aceitas com pedidos simultâneos ao mesmo horário | Exatamente 1 | Teste com 25 pedidos simultâneos (`concurrency.test.ts`) |
| Desempenho | RNF03 | Tempo de resposta da grade de horários | Menos de 1,5 s | Passo 6 do comando `demo` e teste automático com 10 quadras |
| Manutenibilidade | RNF04 | Cobertura de testes | API: 80% das linhas; app: 85% no total e 90% na lógica | `npm run test:coverage` e `check-coverage.sh` |
| Manutenibilidade | RNF04 | Avisos de análise estática e de lint | 0 | `flutter analyze`, `eslint` e `prettier` no CI |
| Segurança | RNF05 | Segredos no repositório e no build | 0 | Verificação de segredos em todo PR |
| Segurança | RNF05 | Vulnerabilidades altas ou críticas em dependências de produção | 0 | `npm audit` em todo PR e Dependabot semanal |
| Privacidade | RNF07 | Rotas públicas que devolvem nome, telefone ou código de terceiros | 0 | Teste que lê todas as rotas (`access.test.ts`) |
| Controle de acesso | RF05, RNF07 | Rotas do proprietário acessíveis sem login | 0 (todas respondem 401) | `access.test.ts` |
| Compatibilidade | RNF06 | Funcionalidades aprovadas por navegador | 100% em Chrome, Firefox e Edge | Checklist manual em `docs/usabilidade.md` |
| Usabilidade | RNF08 | Pessoas de fora da equipe que agendam em até 2 minutos sem ajuda | 80% (4 de 5) | Teste cronometrado com roteiro único |

## 4. Critérios do projeto (processo)

| Critério | Métrica | Meta |
|---|---|---|
| Definição de pronto | Issue fechada só com critérios atendidos, testes, CI verde e documentação atualizada | 100% das issues do MVP |
| Integração contínua | Merges na `develop` e na `main` com o check **CI OK** aprovado | 100% (garantido pelas regras das branches) |
| Rastreabilidade | Requisito → issue → teste | Todo RF do MVP com issue e teste ligados |
| Tamanho dos PRs | Uma issue (ou parte dela) por PR | PRs pequenos, revisão recomendada |
| Prazo | Entregas por ciclo no milestone | Ciclo concluído até o prazo |

## 5. Garantia da qualidade (como a qualidade é construída)

- **Testes junto com o código:** cada funcionalidade entrou com seus testes, e os cenários Dado/Quando/Então viraram casos de teste.
- **Regras críticas no banco:** índice único por quadra e horário, duração de 1 hora e dia do jogo no fuso de São Paulo garantidos por restrições do PostgreSQL, além do código.
- **CI obrigatório:** formatação, análise estática, testes e build do app; lint, tipos, build e testes da API com PostgreSQL de verdade.
- **Rotina de qualidade e segurança:** segredos, políticas de código (SQL só com parâmetros, sem dados pessoais em log, CORS restrito, TLS do banco), cobertura mínima e auditoria de dependências, em todo PR e toda semana.
- **Revisão de segurança e privacidade:** checklist OWASP Top 10 e mapa de dados pessoais ([segurança](../seguranca.md)).
- **Roteiros manuais:** usabilidade, navegadores e demonstração ([usabilidade](../usabilidade.md), [demonstração](../demonstracao.md)).

## 6. Controle da qualidade: resultados na entrega

Medições de 06/12/2026 na versão de entrega, com PostgreSQL local, e no CI do GitHub Actions.

| Métrica | Meta | Resultado | Situação |
|---|---|---|---|
| Testes automatizados da API | Todos passando | 271 de 271 (31 arquivos) | Atendido |
| Testes automatizados do app | Todos passando | 394 de 394 | Atendido |
| Cobertura da API | 80% linhas, 75% desvios | 92,2% das linhas, 89,4% dos desvios, 95,6% das funções | Atendido |
| Cobertura do app | 85% total, 90% lógica | 94,8% total, 98,3% na lógica | Atendido |
| Análise estática e lint | 0 avisos | 0 | Atendido |
| Concorrência (RNF01) | 1 reserva aceita | 1 de 25 pedidos simultâneos | Atendido |
| Limite diário (RF03) | No máximo 2 por telefone | 5 pedidos simultâneos do mesmo telefone geram no máximo 2 | Atendido |
| Tempo da grade (RNF03) | Menos de 1.500 ms | 212 ms com o Neon; 7 a 9 ms com o PostgreSQL local | Atendido |
| Segredos no repositório | 0 | 0 (histórico completo verificado) | Atendido |
| Vulnerabilidades altas ou críticas em produção | 0 | 0 | Atendido |
| Rotas do proprietário sem login | Todas 401 | Todas 401 | Atendido |
| Dados pessoais em rotas públicas | 0 | 0 | Atendido |
| Navegadores (RNF06) | Chrome, Firefox e Edge | Chrome e Firefox: 20 de 20 verificações aprovadas; Edge não testado | Parcial |
| Usabilidade (RNF08) | 80% em até 2 minutos | Fluxo validado pela equipe; medição com 5 pessoas de fora não realizada | Parcial |

## 7. Não conformidades e ações

| Não conformidade | Origem | Ação |
|---|---|---|
| Nome e telefone de clientes registrados no log pela URL dos filtros | Revisão de segurança (#32) | Corrigida: o log grava só o caminho, sem parâmetros; teste adicionado |
| Dependência com alerta crítico (`cross-spawn`) | Auditoria automática | Corrigida no mesmo dia (01/12) |
| Arquivo de saída de teste versionado por engano (`app/saida.txt`) | Revisão do repositório | Removido (PR #88) |
| Relatório de locações vazio nos dados de demonstração (só havia reservas futuras) | Revisão da entrega | Dados de exemplo passaram a incluir locações já realizadas, com teste |
| Edge não testado (RNF06) | Teste de navegadores (#31) | Registrada como limitação; o Edge usa o mesmo motor do Chrome, mas a verificação específica fica como próximo passo |
| Usabilidade sem medição com pessoas de fora (RNF08) | Teste de usabilidade (#31) | Registrada como limitação; roteiro pronto em `docs/usabilidade.md` para aplicar em uma próxima versão |
| Alertas moderados em ferramentas de migração e de teste | Auditoria de dependências | Sem impacto em produção; atualização das ferramentas de desenvolvimento fica para uma próxima versão |

## 8. Responsabilidades

| Papel | Responsável |
|---|---|
| Gerente da qualidade e dono deste plano | Talles |
| Testes e regras do núcleo de agendamento | Samuel |
| CI, repositório e segurança da API | Tulio |
| Qualidade das telas do painel e integração | Mateus |
| Usabilidade e compatibilidade | Lucas |

## 9. Conclusão

O produto atende aos critérios de corretude, integridade, desempenho, segurança e privacidade com folga em relação às metas. As duas verificações que ficaram parciais (Edge e medição de usabilidade com pessoas de fora) estão ligadas ao risco R15 (entregas acumuladas no fim do prazo) e não a defeitos encontrados: não houve falha funcional impeditiva nos cenários executados.
