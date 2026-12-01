# Segurança e privacidade (LGPD)

Revisão de segurança e privacidade do MVP (#32, RNF05, RNF07, risco R10). Feita em 01/12/2026 sobre a `develop`. Cada item diz como foi conferido e, quando houve correção, o que mudou.

## Resumo

| Critério da issue | Situação | Como foi conferido |
|---|---|---|
| Repositório e histórico do Git sem segredos | Ok | Varredura de todo o histórico (120 commits, todas as branches) atrás de senhas do Neon (`npg_…`), URLs de banco com senha, chaves privadas e tokens. Só apareceram valores fictícios usados nos testes do próprio verificador (`segredo`, hosts `ep-teste`). Nenhum `.env` foi versionado, só o `.env.example`. A verificação de segredos roda em todo PR (workflow Qualidade). |
| Segredos só em variáveis de ambiente; `.env.example` sem valores reais | Ok | `DATABASE_URL`, `SESSION_SECRET` e a senha do proprietário vêm do `.env`, que está no `.gitignore`. O `.env.example` só tem `SENHA` e campos vazios. A API recusa subir com `SESSION_SECRET` menor que 32 caracteres. |
| Hash forte de senha; nada sensível em log | **Corrigido** | Senha com bcrypt, custo 12 (teste confere o formato `$2…`). O log já escondia `authorization`, `cookie`, `password` e `token`, mas registrava a URL completa: os filtros do painel (`?client=`) levavam **nome ou telefone de cliente para o log**. Agora o log grava só o caminho, sem a query string (`src/shared/security.ts`). |
| Endpoints públicos sem dados de terceiros; erro igual para telefone ou código errado | Ok | Teste automático (`access.test.ts`) lê todas as rotas e confere que as públicas não devolvem nome, telefone nem código de ninguém, e que telefone errado e código errado dão exatamente a mesma resposta. O 404 de rota inexistente repetia a query string da URL; **corrigido**. |
| Limite de tentativas no login e na consulta por código | Ok | Login: 5 falhas em 15 minutos por e-mail (e 20 por IP) → `429`. Consulta, cancelamento e remarcação por código: 10 falhas em 15 minutos por IP e por telefone → `429`. Ambos com testes. |
| SQL parametrizado e validação no servidor | Ok | Todo SQL usa parâmetros (`$1`, `$2`…); a verificação de políticas reprova SQL montado com texto. Toda entrada passa por esquemas Zod no servidor, com `422` e mensagem por campo. |
| Texto de privacidade e política de retenção | **Corrigido** | O formulário de agendamento dizia só "exclusivamente para o agendamento". Agora informa a finalidade e que só o proprietário tem acesso. A retenção está descrita abaixo. |
| Checklist OWASP Top 10 | Ok | Abaixo. Sem achado crítico em aberto. |
| HTTPS nas premissas | Ok | Já registrado no RNF05 e na revisão 6.1 dos [requisitos](requisitos.md): o protótipo roda em `localhost` com HTTP; o HTTPS vale para uma implantação real. A conexão com o Neon já usa TLS com certificado validado. |

## OWASP Top 10 (2021)

| Risco | Aplicável? | Controle no TennisHub |
|---|---|---|
| A01 Quebra de controle de acesso | Sim | Todas as rotas `/api/owner/*` exigem sessão (teste lê as rotas e confere `401` em cada uma). O cliente só acessa a própria reserva com código **e** telefone. Sem CORS: app e API no mesmo endereço. |
| A02 Falhas criptográficas | Sim | bcrypt (custo 12) para a senha; token de sessão assinado com HMAC-SHA256 e comparado em tempo constante; código da reserva com `crypto.randomInt` (D06); TLS validado com o Neon. HTTP em `localhost` é premissa do protótipo (RNF05). |
| A03 Injeção | Sim | SQL só com parâmetros; validação com Zod; respostas sempre em JSON. A verificação de políticas reprova SQL montado com texto. |
| A04 Design inseguro | Sim | Regras críticas no servidor e no banco (índice único por horário, travas de concorrência, limite de 2 por dia). Mensagens que não revelam se o telefone existe. |
| A05 Configuração incorreta | Sim | **Adicionados** os cabeçalhos `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY` e `Referrer-Policy: no-referrer` em todas as respostas, e `Cache-Control: no-store` nas respostas da API. Erro 500 nunca devolve stack nem SQL. A configuração é validada ao subir. |
| A06 Componentes vulneráveis | Sim | `npm audit` em todo PR (bloqueia alerta alto ou crítico em produção) e Dependabot semanal. Em 01/12 o `cross-spawn` foi atualizado para corrigir um alerta crítico. Restam 3 alertas moderados (`glob`/`minimatch`, via `node-pg-migrate`), usados só nas migrations; a correção pede o `node-pg-migrate` 9, com mudanças de uso. |
| A07 Falhas de identificação e autenticação | Sim | Limite de tentativas no login; mesma mensagem para e-mail ou senha errados; sessão expira com 30 minutos de inatividade (D03) e é revogada no logout; cookie `HttpOnly` e `SameSite=Lax` (`Secure` em produção). |
| A08 Falhas de integridade | Parcial | Dependências travadas pelo `package-lock.json` e `pubspec.lock`, instaladas com `npm ci` no CI. Não há upload de arquivos nem desserialização de dados de terceiros. |
| A09 Falhas de log e monitoramento | Sim | Log estruturado de cada pedido (método, caminho, status e tempo), sem dados pessoais. Erros não tratados são registrados no servidor. |
| A10 SSRF | Não | A API não busca URLs informadas pelo usuário. |

## Dados pessoais (LGPD)

| Dado | De quem | Para quê | Quem vê |
|---|---|---|---|
| Nome e telefone | Cliente | Identificar a reserva, permitir cancelar ou remarcar com o código, e o proprietário avisar sobre mudanças (D05) | Só o proprietário, no painel e no relatório. Nunca aparece na consulta pública. |
| Código da reserva | Cliente | Acesso do cliente à própria reserva, sem cadastro | O próprio cliente e o proprietário |
| Nome, e-mail e senha (hash) | Proprietário | Login no painel | Ninguém: a senha só existe como hash |

- **Mínimo necessário:** o cliente não cria conta nem senha; só nome e telefone.
- **Finalidade informada:** o formulário de agendamento explica para que servem os dados e quem tem acesso.
- **Acesso:** o cliente consulta a própria reserva em "Minha reserva", com código e telefone.

### Política de retenção (proposta, aguarda confirmação do grupo)

- Reservas ficam guardadas por **12 meses depois da data do jogo**, prazo que cobre os relatórios de locações (período de até 1 ano, RF10).
- Depois disso, nome e telefone devem ser apagados ou anonimizados, mantendo só quadra, data, horário e valor para estatística.
- O cliente pode pedir ao proprietário a exclusão dos dados de uma reserva futura cancelando-a; para reservas passadas, o pedido é atendido manualmente pelo proprietário.
- No protótipo não há rotina automática de anonimização: em uma implantação real, ela entra como tarefa agendada.

## Como conferir de novo

```bash
.github/scripts/quality.sh            # segredos, políticas, testes e auditoria de dependências
cd api && npm test                    # inclui access.test.ts e security.test.ts
```
