# Documento de Visão — TennisHub

**TennisHub – Sistema de Agendamento de Quadras de Tênis** · Versão 7.0 · 06/12/2026

UFOP · ICEA · DECSI · CSI405 – Gerência de Projetos de Software · 2026/2

Equipe: Lucas Lucio Silva Caixeta, Mateus Serretti Mendes Peixoto, Samuel Patrick Lopes de Oliveira, Talles Henrique Furtunato Lima e Tulio Vilela Lopes.

## Histórico da revisão

| Data | Versão | Descrição | Autor |
|---|---|---|---|
| 10/10/2026 | 1.0 | Versão inicial do Documento de Visão, com Introdução, Posicionamento e Visão Geral do Produto | Equipe do projeto |
| 11/10/2026 | 2.0 | Requisitos funcionais e não funcionais, histórias de usuário e cenários de teste | Talles Lima |
| 13/10/2026 | 3.0 | Formatação conforme o modelo de visão da disciplina | Lucas Lucio |
| 13/10/2026 | 4.0 | Revisão ortográfica e formatação de tabelas | Samuel Lopes |
| 13/10/2026 | 5.0 | Revisão das histórias de usuário | Equipe do projeto |
| 29/10/2026 | 6.0 | Revisão conforme o enunciado: requisitos do enunciado como RF, funcionalidades do grupo como premissa (módulos complementares), novas premissas, restrições e RNFs | Mateus Serretti |
| 10/11/2026 | 6.1 | Backend em Node.js + TypeScript, execução local sem hospedagem, HTTPS só em implantação real, premissas D01 a D14 | Equipe do projeto |
| 12/11/2026 | 6.2 | Banco no Neon Serverless (plano gratuito), PostgreSQL local para testes e plano B; premissas D15 a D17 | Equipe do projeto |
| 03/12/2026 | 6.3 | Premissas D01, D02, D04, D05 e D12 confirmadas pelo grupo; D18 (retenção de dados pessoais) registrada | Talles Lima |
| 06/12/2026 | 7.0 | Versão final da entrega: perspectiva do produto atualizada, situação de cada requisito ao fim do projeto e escopo entregue | Talles Lima |

## 1. Introdução

O TennisHub é um sistema de agendamento de quadras de tênis, uma aplicação web desenvolvida em Flutter, em que os clientes consultam e agendam horários nas quadras e o proprietário gerencia as quadras, os agendamentos e as locações realizadas.

### 1.1 Objetivo

Este documento reúne as necessidades e os recursos de alto nível do TennisHub, com foco no que os clientes e o proprietário do espaço precisam e por quê. O escopo do sistema é:

1. Uma **área pública** em que os clientes consultam as quadras e os horários e agendam 1 hora, informando nome completo e telefone, com no máximo 2 agendamentos por dia e sem login.
2. Uma **área do proprietário**, com login obrigatório, para cadastrar e gerenciar quadras, disponibilizar horários, consultar e realocar agendamentos e emitir relatórios das locações por período.
3. **Módulos complementares** propostos pelo grupo (instrutores e aulas, controle de pagamento no local, loja de aluguel e venda, almoxarifado e gamificação). Conforme o enunciado, estão registrados como premissas (seção 3.2) e ficaram fora do escopo desta versão.

### 1.2 Visão geral

Este documento é um dos artefatos do trabalho prático de CSI405 e serve de base para a [Estrutura Analítica do Projeto](eap.md), o [cronograma](cronograma.md), os planos de [riscos](plano-de-riscos.md) e de [qualidade](plano-de-qualidade.md) e a [planilha de custos](planilha-de-custos.md). Os requisitos completos estão no [documento de requisitos](../requisitos.md) e as histórias de usuário, com os cenários de teste, em [historias-de-usuario.md](../historias-de-usuario.md).

## 2. Posicionamento

### 2.1 Oportunidade de negócio

Agendar uma quadra de tênis ainda costuma ser burocrático para o jogador, que precisa ligar ou se cadastrar só para saber se há horário livre. Também é cansativo para o proprietário, que perde tempo gerenciando reservas de forma manual.

A oportunidade é simplificar a rotina dos dois: o jogador consulta os horários rapidamente, sem cadastro, e o proprietário ganha um painel centralizado para controlar quadras, horários, reservas e o uso do espaço. Os módulos complementares (gamificação, loja, instrutores) ficam como evolução natural do produto para fidelizar os clientes.

### 2.2 Declaração do problema

| | |
|---|---|
| **O problema de** | Processos manuais e burocráticos para reservar quadras e exigência de cadastro só para consultar horários disponíveis |
| **afeta** | Proprietários e gestores de quadras de tênis e praticantes do esporte |
| **cujo impacto é** | Para o proprietário, perda de tempo operacional e ociosidade na agenda. Para o jogador, atrito, desistência da reserva e baixo vínculo com o estabelecimento |
| **uma solução bem-sucedida seria** | Uma plataforma web com consulta pública e sem cadastro de horários, reserva em poucos passos e gestão centralizada das quadras e agendamentos para o proprietário |

## 3. Visão geral do produto

### 3.1 Perspectiva do produto

É um produto de ambiente Web, com aplicação e API executadas localmente, sem hospedagem, e banco de dados no Neon Serverless. Ele centraliza as operações do estabelecimento, integrando a interface do cliente e o painel do proprietário em uma única plataforma, preparada para receber os módulos complementares.

- **Interfaces de usuário:** aplicação Web responsiva desenvolvida em Flutter, acessível por navegadores de computador.
- **Interfaces de hardware:** computadores com acesso à internet.
- **Interface de software:** a aplicação Flutter se comunica com o backend em Node.js + TypeScript por uma API REST (JSON), integrada ao PostgreSQL no Neon Serverless. A grade de horários é atualizada por consulta periódica, com validação final no servidor. A própria API serve o app, em um único endereço.

### 3.2 Premissas

- **Conectividade:** app e API rodam localmente e o banco fica no Neon; o uso e a demonstração dependem de internet. O plano B usa um PostgreSQL local com as mesmas migrations.
- **Adoção operacional:** o proprietário alimenta o sistema com as quadras e os horários disponíveis.
- **Suporte do framework:** o Flutter Web mantém compatibilidade com os principais navegadores durante o projeto.
- **Disponibilidade da equipe:** cada integrante dedica em média 2 horas por dia útil (base do cronograma e da planilha de custos).
- **Execução local:** não há hospedagem. API e aplicação rodam na máquina do grupo, inclusive na apresentação, com um comando de inicialização.
- **Uso em computador:** o sistema é usado principalmente em navegadores de computador.
- **Identificação do cliente:** o cliente não cria conta e é identificado pelo telefone. O limite de 2 agendamentos por dia é controlado por esse telefone, e cada reserva recebe um código usado para cancelar ou remarcar.
- **Pagamento e avisos:** o pagamento é feito no local, ao proprietário, e os avisos de realocação são feitos pelo telefone cadastrado.
- **Funcionalidades definidas pelo grupo:** instrutores e aulas, controle de pagamento, loja, almoxarifado, notificações automáticas e gamificação não fazem parte do enunciado. São módulos complementares, fora do escopo desta versão, e só entram por solicitação de mudança aprovada.
- **Perfil de jogador:** a gamificação (módulo complementar) usaria um perfil opcional; sem perfil, o agendamento continua anônimo.
- **Premissas adicionais da equipe (D01 a D18):** decisões para os pontos em que este documento era omisso, confirmadas pelo grupo e listadas no [documento de requisitos](../requisitos.md#premissas-adicionais-da-equipe). As principais: o limite de 2 por dia vale pelo **dia do jogo** (D01); cancelamento até **2 horas antes** (D02); sessão de **30 minutos** (D03); valor por hora opcional para a receita do relatório (D04); **sem notificação automática** (D05); relatório em tela e em **PDF** (D12); banco no **Neon** com plano B local (D15 a D17); retenção de dados pessoais por 12 meses (D18).

### 3.3 Restrições

- **Tecnológica:** frontend estritamente em Flutter para a Web. Backend em Node.js com TypeScript e banco PostgreSQL no Neon Serverless.
- **Prazo e custos:** entrega final até 06/12/2026, com custo zero de infraestrutura (execução local e plano gratuito do Neon).
- **Segurança de acesso:** a escrita (gestão de quadras e agendamentos) é restrita ao proprietário, com login e senha.
- **Consulta pública:** consultar quadras e horários não exige cadastro nem login.
- **Equipe:** no máximo 5 pessoas.
- **Regra de negócio:** cada agendamento corresponde a 1 hora e cada cliente pode agendar no máximo 2 horários por dia.
- **Escopo:** funcionalidades fora do escopo aprovado precisam ser avaliadas e aprovadas antes de entrar.

### 3.4 Licença

O projeto é distribuído sob a licença MIT, que permite uso educacional e de estudo no âmbito da UFOP.

### 3.5 Situação do escopo na entrega

Os requisitos funcionais RF01 a RF10 foram implementados, testados e estão disponíveis no protótipo. Os requisitos não funcionais do MVP foram atendidos, inclusive a compatibilidade com Chrome, Firefox e Edge (RNF06, 30 de 30 verificações aprovadas). Ficou parcial só a medição de usabilidade com pessoas de fora da equipe (RNF08), registrada no [plano de qualidade](plano-de-qualidade.md). Os módulos complementares (RF11 a RF17) seguem no backlog do repositório (issues #36 a #42), como previa a premissa "Funcionalidades definidas pelo grupo".

## 4. Requisitos funcionais

Os requisitos RF01 a RF10 formam o escopo desta versão (MVP): RF01 a RF03, RF05 a RF08 e RF10 vêm do enunciado; RF04 e RF09 foram definidos pelo grupo. Texto completo e histórias de usuário no [documento de requisitos](../requisitos.md).

| Requisito | Descrição resumida | HU | Situação |
|---|---|---|---|
| RF01 | Consulta de quadras e horários disponíveis, sem login | HU04 | Entregue |
| RF02 | Agendamento de 1 hora com nome completo e telefone, sem conta | HU05 | Entregue |
| RF03 | No máximo 2 agendamentos por dia por telefone | HU05 | Entregue |
| RF04 | Cancelamento e remarcação pelo cliente com telefone e código | HU05 | Entregue |
| RF05 | Login do proprietário com e-mail e senha | HU01 | Entregue |
| RF06 | Cadastro, edição e remoção de quadras | HU18 | Entregue |
| RF07 | Disponibilização de dias e horários de cada quadra | HU18 | Entregue |
| RF08 | Consulta de agendamentos com filtros de data, quadra e cliente | HU09 | Entregue |
| RF09 | Realocação ou cancelamento pelo proprietário, com motivo | HU10 | Entregue |
| RF10 | Relatório de locações por período, com os clientes, em tela e PDF | HU11 | Entregue |
| RF11 | Instrutores: catálogo, contratação de aula e agenda | HU07, HU08, HU12, HU13 | Backlog (#36) |
| RF12 | Controle de pagamento no local | HU06 | Backlog (#37) |
| RF13 | Aluguel e venda de equipamentos | HU14, HU15, HU16 | Backlog (#38) |
| RF14 | Almoxarifado e estoque | HU17 | Backlog (#39) |
| RF15 | Ranking geral de vitórias | HU03, HU19 | Backlog (#40) |
| RF16 | Ranking de média de pontos | HU02, HU03 | Backlog (#41) |
| RF17 | Badges de conquista e avisos de celebração | HU02 | Backlog (#42) |

### 4.1 Histórias de usuário e cenários de teste

As histórias 01, 04, 05, 09, 10, 11 e 18 fazem parte do MVP; as demais pertencem aos módulos complementares. O texto completo das histórias e dos cenários (Dado / Quando / Então) está em [historias-de-usuario.md](../historias-de-usuario.md). Cada cenário do MVP está ligado a um teste automatizado em [testes.md](../testes.md).

## 5. Requisitos não funcionais

| Requisito | Descrição resumida | Situação na entrega |
|---|---|---|
| RNF01 | Nenhuma reserva duplicada no mesmo horário, mesmo com pedidos simultâneos | Atendido: índice único no banco e teste com 25 pedidos simultâneos |
| RNF02 | Confirmações na tela; avisos de realocação por telefone | Atendido (notificação automática fica para os módulos complementares) |
| RNF03 | Grade de horários responde em menos de 1,5 s | Atendido: 212 ms com o Neon e menos de 10 ms com o PostgreSQL local |
| RNF04 | Código organizado e documentado | Atendido: camadas por funcionalidade, lint, CI e documentação técnica |
| RNF05 | Senha com hash, segredos fora do repositório, HTTPS em implantação real | Atendido: bcrypt, verificação de segredos em todo PR; HTTP só em `localhost` |
| RNF06 | Funciona em Chrome, Firefox e Edge atuais | Atendido: 30 de 30 verificações aprovadas nos três navegadores ([usabilidade](../usabilidade.md)) |
| RNF07 | Nome e telefone visíveis só ao proprietário (LGPD) | Atendido: teste automático das rotas públicas e revisão de segurança |
| RNF08 | Cliente sem treinamento agenda em até 2 minutos | Parcial: fluxo validado pela equipe; medição com 5 pessoas de fora não realizada |
| RNF09 e RNF10 | Desempenho e segurança dos módulos gamificados | Fora do escopo (módulos complementares) |
