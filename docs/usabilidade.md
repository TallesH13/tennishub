# Teste de usabilidade e de compatibilidade entre navegadores

Roteiro da #31 (RNF06, RNF08, RNF03). As partes com pessoas e navegadores são feitas pela equipe; os resultados ficam registrados nas tabelas abaixo.

## 1. Preparação

1. Suba o sistema como na apresentação: `.\demo.ps1 --reset` (Windows) ou `./demo.sh --reset`.
2. Confira no terminal o passo 6: o tempo da grade de horários precisa ficar abaixo de 1,5 s (RNF03).
3. Abra `http://127.0.0.1:3000` no navegador do teste, numa janela anônima.
4. Tenha um cronômetro (o do celular serve).

## 2. Teste de usabilidade (RNF08)

**Quem:** pelo menos 5 pessoas de fora da equipe, que nunca viram o sistema.

**O que dizer ao participante (sempre igual):**

> "Este é um site para reservar quadras de tênis. Agende uma quadra para **amanhã às 19h**, usando o seu nome e um telefone qualquer. Eu não vou ajudar; se travar, me avise que paramos. Pode começar."

**Regras para quem aplica:**

- Comece o cronômetro quando a pessoa tocar no site e pare quando a tela de confirmação com o código aparecer.
- Não ajude nem aponte nada. Se a pessoa pedir ajuda, anote o ponto e conte como "não concluiu sem ajuda".
- Anote onde a pessoa hesitou, errou ou comentou algo.
- Ao final, pergunte: "O que foi mais difícil?" e anote a resposta.
- Use dados fictícios: não guarde nome nem telefone reais dos participantes.
- Antes do próximo participante, rode `npm run db:reset -- --yes` na pasta `api` (ou deixe o horário de 19h livre de outra forma).

**Meta:** 80% concluem em até 2 minutos sem ajuda (4 de 5).

| # | Participante (perfil, sem nome) | Navegador | Tempo | Concluiu sem ajuda? | Onde travou ou comentou |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |
| 4 | | | | | |
| 5 | | | | | |

**Resultado:** \_\_ de 5 concluíram em até 2 minutos sem ajuda (\_\_%). Meta atingida? \_\_

Cada problema encontrado vira uma issue com o rótulo `usabilidade`, citando o número do participante.

## 3. Compatibilidade entre navegadores (RNF06)

Versões atuais, em computador. Marque ✔ (funcionou), ✘ (defeito; abra uma issue) ou — (não testado).

| Funcionalidade | Chrome | Firefox | Edge |
|---|---|---|---|
| Consulta de horários: trocar o dia, ver livres e ocupados | | | |
| Agendamento: nome, telefone com máscara, confirmação e código | | | |
| Copiar o código da reserva | | | |
| Minha reserva: buscar, cancelar e remarcar | | | |
| Limite de 2 por dia e horário ocupado (mensagens) | | | |
| Login do proprietário, sessão e "Sair" | | | |
| Painel: quadras, horários e bloqueios | | | |
| Painel: agendamentos com filtros, realocar e cancelar | | | |
| Relatório na tela e download do PDF (abre com acentos?) | | | |
| Janela estreita (metade da tela) sem cortes | | | |

Versões usadas: Chrome \_\_\_\_, Firefox \_\_\_\_, Edge \_\_\_\_. Data do teste: \_\_/\_\_/2026.

## 4. Tempo de resposta (RNF03)

| Medição | Valor | Meta |
|---|---|---|
| Grade de horários no passo 6 do `demo` | \_\_ ms | até 1.500 ms |
| Teste automático com 10 quadras (`availability.test.ts`) | passa no CI | até 1.500 ms |

## 5. Defeitos encontrados

| Issue | Descrição | Gravidade | Situação (corrigido ou justificativa) |
|---|---|---|---|
| | | | |
