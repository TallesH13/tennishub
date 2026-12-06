# Roteiro da demonstração e checklist de entrega

Roteiro da #35. Tempo estimado da demonstração: 10 minutos. Ensaie ao menos uma vez com cronômetro e anote o tempo real no fim.

## Antes de apresentar (30 minutos antes)

- [ ] Internet conferida na sala (o banco fica no Neon).
- [ ] `.\demo.ps1 --reset` rodado (Windows) ou `./demo.sh --reset`. Ele zera os dados, recria os de exemplo e já acorda o Neon.
- [ ] No passo 6 do comando, a grade respondeu abaixo de 1,5 s.
- [ ] `http://127.0.0.1:3000` aberto no Chrome, em tela cheia, com zoom em 100%.
- [ ] Login do proprietário testado (e-mail e senha do `api/.env`).
- [ ] Plano B pronto: PostgreSQL local configurado, vídeo da demonstração no computador e segunda máquina com o projeto.

## Dados de exemplo (criados pelo seed)

| O quê | Valor |
|---|---|
| Quadras | Quadra 1 (saibro) e Quadra 2 (saibro), R$ 80/h; Quadra 3 (rápida), R$ 100/h |
| Funcionamento | Segunda a sexta, das 8h às 22h; sábado e domingo, das 8h às 18h |
| Reservas já feitas | Amanhã às 10h na Quadra 1 e amanhã às 19h na Quadra 2 |
| Locações realizadas | 29 locações fictícias nos últimos 14 dias, para o relatório ter conteúdo |
| Proprietário | `OWNER_EMAIL` e `OWNER_PASSWORD` do `api/.env` |

Na demonstração, use o telefone `(31) 98888-1111` para o cliente fictício.

Se "amanhã" cair num sábado ou domingo, as quadras fecham às 18h e a reserva das 19h fica fora da grade. Nesse caso, no passo 5 use a reserva das 10h da Quadra 1 como horário ocupado, e no passo 10 realoque a sua própria reserva das 9h.

## Roteiro

| # | Tempo | Quem fala | O que mostrar | O que dizer |
|---|---|---|---|---|
| 1 | 0:00 | Talles | Tela inicial | Problema: reservar quadra sem ligar para o clube e sem criar conta. |
| 2 | 0:45 | Talles | Trocar para **amanhã** na grade | Horários de 1 hora, livres e ocupados, atualizados sozinhos (RF01). |
| 3 | 1:30 | Lucas | Reservar a Quadra 1 às 9h com nome e telefone | Confirmação com o **código** da reserva; copiar o código (RF02). |
| 4 | 2:30 | Lucas | Reservar a Quadra 3 às 11h com o **mesmo telefone** e depois tentar uma 3ª | A 3ª é recusada: limite de 2 por dia (RF03). |
| 5 | 3:30 | Lucas | Tentar a Quadra 2 às 19h | Horário já ocupado: o sistema não deixa duas pessoas no mesmo horário, nem ao mesmo tempo (RNF01). |
| 6 | 4:15 | Lucas | **Minha reserva**: código + telefone, remarcar e depois cancelar | Mantém o código; só até 2 horas antes (RF04). |
| 7 | 5:30 | Mateus | Área do proprietário: login | Senha com hash, sessão expira em 30 minutos (RF05). |
| 8 | 6:15 | Mateus | Quadras e horários: editar o horário de uma quadra e criar um bloqueio | Mudança aparece na hora para o cliente (RF06, RF07). |
| 9 | 7:15 | Mateus | Agendamentos: filtrar por dia e buscar o cliente pelo nome sem acento | Filtros combinados (RF08). |
| 10 | 8:00 | Samuel | Realocar a reserva das 10h da Quadra 1 com motivo | O painel mostra o telefone para avisar o cliente (RF09, D05). |
| 11 | 8:45 | Samuel | Relatório: "Mês passado" ou "Este mês", "Gerar relatório" e download do PDF | Locações realizadas, com os clientes e os totais por quadra (RF10). |
| 12 | 9:30 | Talles | Repositório no GitHub: CI verde e testes | Qualidade: testes automáticos, concorrência e segurança. |

O Tulio opera a máquina durante a apresentação e cuida do plano B.

**Tempo do ensaio:** \_\_ min \_\_ s, em \_\_/\_\_/2026. O que ajustar: \_\_\_\_

## Se algo der errado

| Problema | O que fazer |
|---|---|
| Neon lento ou fora do ar | Trocar a `DATABASE_URL` do `api/.env` pelo PostgreSQL local e rodar `.\demo.ps1 --reset --skip-build` |
| Sem internet | Mesmo caminho do PostgreSQL local |
| A máquina travou | Segunda máquina com o projeto instalado |
| Nada funciona | Vídeo gravado da demonstração |

## Conclusão e lições aprendidas (resumo)

Pontos levantados a partir do histórico do repositório e confirmados pelo grupo.

**Planejado contra realizado**

- O cronograma original previa o desenvolvimento até 13/11. Ele foi replanejado em 4 ciclos (até 13/11, 20/11, 27/11 e 04/12), usando a reserva de 01 a 04/12 (D14).
- O escopo ficou no MVP (RF01 a RF10). Os módulos complementares (RF11 a RF17) ficaram no backlog, nas issues #36 a #42.

**Riscos que ocorreram**

- Banco do Neon "dormindo" no plano gratuito: tratado com o passo que acorda o banco antes de apresentar (D17).
- Integração do app com a API ficou para o fim: o app e a API em endereços diferentes esbarrariam no CORS. Resolvido servindo o app pela própria API (#33).
- Alerta crítico de segurança numa dependência apareceu perto da entrega (`cross-spawn`), barrado pela verificação automática e corrigido no mesmo dia.
- Diferença de quebra de linha entre Windows e Linux fez o Prettier acusar arquivos só na máquina de quem usa Windows.

**Decisões de escopo**

- Premissas D01 a D18 registradas nos [requisitos](requisitos.md), para os pontos em que o Documento de Visão era omisso.
- Sem notificação automática: o proprietário avisa o cliente por telefone (D05).
- Sem hospedagem: tudo roda local, com HTTPS previsto só para implantação real (RNF05).

**Trabalho em equipe**

- Trabalho dividido por áreas (telas do cliente, painel do proprietário, núcleo de agendamento, API do proprietário e infraestrutura, gestão e qualidade), com ajustes durante os ciclos: quem tinha mais disponibilidade na semana assumiu issues de outras áreas.
- Comunicação no grupo de mensagens para combinados rápidos e no GitHub como registro formal (issues, Pull Requests e premissas na issue #1).
- Texto completo, com o que funcionou e o que o grupo faria diferente: [encerramento e lições aprendidas](gerencia/encerramento.md).

## Entrega final (06/12/2026)

Por orientação do professor, os documentos do projeto são entregues atualizados no repositório.

- [x] Documentos de gerência na versão final em `docs/gerencia` (Visão, EAP, cronograma, riscos, qualidade, custos e encerramento), aprovados pelo grupo.
- [x] README final com capturas, decisões do projeto e como rodar.
- [ ] `develop` promovida para a `main`, com o CI verde.
- [ ] Link do repositório conferido numa aba anônima (repositório público).
- [ ] Issues do MVP fechadas; backlog (#36 a #42) aberto com a justificativa.
