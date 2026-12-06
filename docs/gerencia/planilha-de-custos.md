# Planilha de Custos — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · Versão 2.0 · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

A planilha completa, com as fórmulas, está em [planilha-de-custos.xlsx](planilha-de-custos.xlsx) (abas **estimativa**, **controle** e **fechamento**). Este documento resume o conteúdo.

## Histórico da revisão

| Data | Versão | Descrição | Autor |
|---|---|---|---|
| 30/10/2026 | 1.0 | Estimativa bottom-up a partir da EAP e do cronograma, reservas e controle por valor agregado (simulação na data de status de 30/10) | Talles Lima |
| 06/12/2026 | 2.0 | Infraestrutura sem hospedagem (execução local), reserva de contingência estendida aos riscos R11 a R15 e aba de fechamento do projeto | Talles Lima |

## 1. Estimativa (linha de base de custos)

Método: estimativa bottom-up a partir da [EAP](eap.md) e do [cronograma](cronograma.md): pessoa-dias de cada atividade × 2 horas por dia × custo/hora da função (por analogia com o modelo da disciplina, R$ 40 a R$ 60).

| Categoria | Item | Qtd. / horas | Custo unitário | Custo planejado (PV) | Base |
|---|---|---|---|---|---|
| Recursos humanos | Gestão e requisitos | 116 h | R$ 60 | R$ 6.960,00 | 58 pessoa-dias (pacotes 1.1, 1.2 e 1.6.2) |
| Recursos humanos | UI/UX design | 26 h | R$ 50 | R$ 1.300,00 | 13 pessoa-dias (1.3.2 e 1.3.3) |
| Recursos humanos | Dev backend | 66 h | R$ 60 | R$ 3.960,00 | 33 pessoa-dias (1.3.1, 1.4.3, 1.4.4, 1.4.5 e 1.6.1) |
| Recursos humanos | Dev frontend (Flutter Web) | 104 h | R$ 60 | R$ 6.240,00 | 52 pessoa-dias (1.4.1, 1.4.2 e 1.4.6) |
| Recursos humanos | Testes e qualidade | 48 h | R$ 40 | R$ 1.920,00 | 24 pessoa-dias (pacote 1.5) |
| Licenças e ferramentas | GitHub, GanttProject, Figma | 1 | R$ 0 | R$ 0,00 | Versões gratuitas e educacionais |
| Infraestrutura | Neon DB (sem hospedagem) | 1 | R$ 0 | R$ 0,00 | Plano gratuito; app e API rodam localmente |
| Equipamentos | Computadores da equipe | 1 | R$ 0 | R$ 0,00 | Sem aquisição |
| Outros | Teste com usuários | 5 | R$ 20 | R$ 100,00 | Ajuda de custo para 5 pessoas testarem |
| **Subtotal** | | | | **R$ 20.480,00** | Soma das atividades |
| **Reserva de contingência (10%)** | | | | **R$ 2.048,00** | Riscos R01, R02, R04, R05, R07, R08 e R11 a R15 |
| **Total estimado (linha de base)** | | | | **R$ 22.528,00** | Atividades + contingência |
| Reserva gerencial (5%) | | | | R$ 1.126,40 | Riscos não identificados, fora da linha de base |
| **Orçamento total** | | | | **R$ 23.654,40** | Total estimado + reserva gerencial |

Premissas: 2 horas por dia útil por integrante; quando uma pessoa está em duas atividades ao mesmo tempo, cada uma conta 50%. Ferramentas e banco em planos gratuitos, computadores próprios. Escopo estimado: MVP (RF01 a RF10); os módulos complementares não foram estimados porque ficaram no backlog na decisão de 10/11. Nível de confiança da estimativa: ±20%.

### Esforço por integrante (linha de base)

| Integrante | Pessoa-dias | Horas |
|---|---|---|
| Lucas | 37 | 74 |
| Mateus | 37 | 74 |
| Samuel | 37 | 74 |
| Talles | 33 | 66 |
| Tulio | 36 | 72 |
| **Total** | **180** | **360** |

## 2. Controle por valor agregado (data de status 30/10/2026)

Simulação de acompanhamento, como no modelo da disciplina. Valores ilustrativos.

| Atividade | PV | EV | AC | CV = EV − AC | CPI = EV/AC | SPI = EV/PV |
|---|---|---|---|---|---|---|
| Planejamento | 2.400 | 2.400 | 2.300 | +100 | 1,04 | 1,00 |
| Protótipo (UI/UX) | 1.500 | 1.500 | 1.650 | −150 | 0,91 | 1,00 |
| Backend | 2.000 | 1.200 | 1.800 | −600 | 0,67 | 0,60 |
| Frontend | 2.400 | 2.000 | 2.000 | 0 | 1,00 | 0,83 |
| Testes | 500 | 400 | 350 | +50 | 1,14 | 0,80 |
| **Total** | **8.800** | **7.500** | **8.100** | **−600** | **0,93** | **0,85** |

Leitura na época: projeto em alerta, com custo acima do valor entregue (CPI 0,93) e atraso geral (SPI 0,85), puxado pelo backend e pelo frontend. A previsão no término (ENT = ONT / CPI) era de cerca de R$ 22.118, ainda dentro do total estimado, mas consumindo a maior parte da reserva de contingência. Esse alerta de prazo se confirmou: o desenvolvimento só começou em 08/11 (ver [cronograma](cronograma.md)).

## 3. Fechamento do projeto (06/12/2026)

| Item | Planejado | Realizado |
|---|---|---|
| Atividades de recursos humanos (gestão, design, backend, frontend) | R$ 18.460,00 | Entregues |
| Testes e qualidade | R$ 1.920,00 | Entregues em parte: 665 testes automatizados e checklist de navegadores (30 de 30); medição de usabilidade com pessoas de fora não realizada |
| Teste com 5 usuários (ajuda de custo) | R$ 100,00 | Não realizado (valor não gasto) |
| Ferramentas, infraestrutura e equipamentos | R$ 0,00 | R$ 0,00 |
| **Valor agregado no encerramento (EV)** | — | **R$ 20.380,00 (99,5% do BAC de R$ 20.480,00)** |
| **Custo financeiro real** | — | **R$ 0,00** (nenhum desembolso) |
| Reserva de contingência (R$ 2.048,00) | — | Consumida como tempo da equipe (reserva de cronograma de 01 a 04/12), não em dinheiro |
| Reserva gerencial (R$ 1.126,40) | — | Não usada |

O custo do projeto é, na prática, o esforço das pessoas, e o grupo não registrou as horas reais por atividade. Por isso não é possível calcular o CPI final com horas. O que se pode afirmar: o escopo do MVP foi entregue (EV de 99,5% do planejado), sem nenhum gasto em dinheiro, e o atraso de prazo foi absorvido pela reserva de contingência de cronograma.

**Lição aprendida:** apontar horas por issue desde o primeiro ciclo (por exemplo, um campo de horas em cada issue do GitHub) para que o controle por valor agregado use o custo real (AC) e não uma simulação.
