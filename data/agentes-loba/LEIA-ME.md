# Demo data for the two LOBA agents (Lobauto demo org only)

Fills what the org lacks so three agent answers are not empty:

- "Que emails tenho por responder?": 3 incoming client emails to Ricardo Fonseca.
- "Como vai a minha semana?": 2 client meetings and 1 task for Ricardo.
- The decision-maker line of a deal summary: Role "Decision Maker" on contact roles of Ricardo's fleet deals.

## What `1-dados-exemplo.apex` creates

| Record                              | What                                                                                                                                                                                                      |
| ----------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| EmailMessage 1 (3 h ago)            | Vitor Almeida, Secil (Negociacao): delivery date, "com urgencia", "ate sexta-feira". Ranked Urgente e importante.                                                                                         |
| EmailMessage 2 (20 h ago)           | Marta Lourenco, Secil: missing contract draft. Ranked Importante.                                                                                                                                         |
| EmailMessage 3 (31 h ago)           | Catia Ribeiro, Farmacias Reunidas do Porto (Proposta de Valor): data sheet and leasing instalment. Ranked Pode esperar.                                                                                   |
| Event (yesterday 10:00-11:00)       | Meeting with Nuno Silva, TJA, no Resultado, so the week status asks what happened (POR_CONFIRMAR).                                                                                                        |
| Event (later this week 10:30-11:30) | Presentation of the fleet renewal proposal with Tiago Nogueira, Frota Atlantico.                                                                                                                          |
| Task                                | Open task due this week (Friday) on Secil.                                                                                                                                                                |
| OpportunityContactRole              | Role "Decision Maker" set on the 3 existing blank roles of Ricardo's fleet deals, plus 2 new roles (Vitor Almeida on Secil, Bruno Machado on Farmacias Reunidas) so each email deal has a decision-maker. |

Each email also gets 2 `EmailMessageRelation` rows (from the contact, to Ricardo) and Salesforce adds one activity Task per email (Enhanced Email).
In total: 3 EmailMessage, 3 email tasks, 2 Event, 1 Task, 2 new roles.
Senders are existing contacts with their own addresses. Nothing else is touched: no stages, amounts, quotes, leads or products.

## How to run

```
sf apex run --file data/agentes-loba/1-dados-exemplo.apex --target-org LobautoOrg
```

1. The file ships with `SIMULAR = true`: everything runs inside a savepoint, the log prints the counts and Ids (`RESULT ...`), and it is rolled back.
2. For the real run set `Boolean SIMULAR = false;` at the top and run again.
3. Running it twice never duplicates: it first removes what an earlier run created.

Dates follow the run day, all in Europe/Lisbon time (emails are 3, 20 and 31 hours before the run, so they keep their ranking for days).

- Ended meeting (10:00-11:00, no Resultado): the latest working day before today that is still in the current Monday-Sunday week (fixed national holidays skipped). On a Monday, or the day after a Monday holiday, there is none, so it is today 08:30-09:30: run it after 10:00 Lisbon time, otherwise the script stops with a message and creates nothing.
- Upcoming meeting (10:30-11:30): the day after tomorrow, else tomorrow, if it is a working day of this week (Monday to Wednesday run: Wednesday to Friday). From Friday on there is none left in the week, so it is the first working day of next week.
- Task: due on this week's Friday (today when run on a weekend).
- Run it on the day of the demo or the day before.

## Cleanup: `0-limpar.apex`

```
sf apex run --file data/agentes-loba/0-limpar.apex --target-org LobautoOrg
```

Also ships with `SIMULAR = true`; set it to `false` to really clean. It deletes exactly what the seed created and resets the 3 roles to blank.

## Markers (how records are recognised)

- Emails: `MessageIdentifier` = `<loba-demo-N@exemplo.invalid>` (a field the product does not show). Their activity Tasks are taken via `ActivityId`.
- Events and the task: the exact subjects listed at the top of both scripts, owned by Ricardo Fonseca.
- Roles: the 3 existing Role Ids listed in both scripts (reset only if still "Decision Maker"), and the 2 new roles, found by deal name prefix + contact email + Role "Decision Maker".

Demo org only: the Ids and names are those of Lobauto.

## Test deals for the writing checks

The Gestor de Propostas can now create and change quotes, send them for approval, record the client's answer and move a deal to Ganho or Perdido. Lobauto's own automation reacts to every one of those steps: a new quote turns the deal's other quotes Denied, an accepted quote replaces the deal's lines and reserves stock vehicles, missing stock creates a factory order, and Ganho moves vehicles to the client and creates contracts. So the conversation checks run on dedicated test deals, never on the showcase deals.

### What `2-negocios-de-teste.apex` creates

Six `Frota_B2B` deals with the price book `Pricebook B2B Grandes Frotas` and a close date 45 days ahead. No quotes, no lines, no contact roles (no rule asks for them): the agent creates the quotes. Accounts are the ones of Ricardo that had no open deal, found by exact name.

| Deal                                           | Account                                    | Owner   | Stage                  |
| ---------------------------------------------- | ------------------------------------------ | ------- | ---------------------- |
| `Teste agente · DST · pronto pagamento`        | Domingos da Silva Teixeira, S.A.           | Ricardo | Proposta / Cotação     |
| `Teste agente · Recheio · desconto`            | Recheio - Cash & Carry, S.A.               | Ricardo | Proposta / Cotação     |
| `Teste agente · Águas do Norte · leasing`      | Águas do Norte, S.A.                       | Ricardo | Proposta / Cotação     |
| `Teste agente · Torrestir · prospeção`         | Torrestir Logistics, S.A.                  | Ricardo | Prospeção              |
| `Teste agente · Torrestir · perda`             | Torrestir Logistics, S.A.                  | Ricardo | Negociação (see below) |
| `Teste agente · Mota-Engil · do administrador` | Mota-Engil - Engenharia e Construção, S.A. | Fábio   | Proposta / Cotação     |

Rules read in the source and satisfied: `Frota_exige_conta_empresa` (a fleet deal needs a company account, not a person account), the flow `Definir Price Book por Funil` (the price book is set to the fleet one; the script sets it explicitly too). Nothing else applies on insert. `Negociacao_so_com_proposta_apresentada` only fires when the stage changes, so inserting directly in Negociação should pass; if the org refuses, the script creates that deal in Proposta / Cotação instead and prints an `AVISO` line. No lead is converted (a lead converted by an administrator would become a B2C deal).

### How to run

```
sf apex run --file data/agentes-loba/2-negocios-de-teste.apex --target-org LobautoOrg
```

Run it as the administrator (`fabio@lobauto.com`). It ships with `SIMULAR = true`: everything runs inside a savepoint, the log prints the deals (`RESULT ...`) and it rolls back. Set `Boolean SIMULAR = false;` for the real run. Running it twice never duplicates: if test deals exist it creates nothing and tells you to run the cleanup first. It also stops, creating nothing, if a user, the price book or an account is missing (it names it).

### Cleanup: `3-limpar-negocios-de-teste.apex`

```
sf apex run --file data/agentes-loba/3-limpar-negocios-de-teste.apex --target-org LobautoOrg
```

Also ships with `SIMULAR = true`; set it to `false` to really clean. Safe when nothing exists (it says so) and safe to run twice. One transaction: any error undoes everything and names the step. Per deal it prints what it found, then what it did. It works from what is actually linked to the deals, not from what the agent was expected to do:

- Vehicles on the deals' lines that are Reservado go back to the state saved in `EstadoAntesReserva__c` (Em Stock if blank), the same rule the org's release flows use.
- Vehicles that were delivered (Vendido or Em Contrato) go back to the `Lobauto — Stock` account, state Em Stock, with contact, contract links, purchase date and installation date cleared and `Status` set to the most common one among the vehicles still in stock.
- Vehicles created by a test deal's factory order (`Encomenda__c`), that order and its lines are deleted. A received order is Activated and cannot be deleted, so it is first set back to Encomendada.
- Contracts created when a deal was won: the leasing/renting `Contract` (`Negocio__c`, moved back to Draft before deleting), and the `ServiceContract` whose description starts with `Manutenção vendida no negócio Teste agente · ` with its lines and entitlements. A service contract chosen by hand is left alone (and reported).
- Pending approvals (deal and quote) are recalled with the standard "Removed" action; then quote PDFs, quotes and their lines, files linked only to the test records, tasks, events, emails and vehicle lines are deleted, and finally the deals.
- `Product2.ViaturasEmStock__c` is a stored number kept by the flow `Contar Stock do Modelo` (not a roll-up), and deleting a vehicle does not recount it. The script recounts every model it touched at the end and prints a warning for any model that still does not match.

The deals' deposit (`ValorDoSinal__c`) is cleared before the lines are deleted: without lines the deal's value is zero, and the rule `Sinal_nao_superior_ao_valor` refuses a deposit above it (found on 2026-11-25, on a test deal that had reached CPCV).

Two things the cleanup leaves behind, on purpose:

- **The estimated residual value of a vehicle** (`ValorResidualEstimado__c`), which Lobauto writes when a leasing or renting deal is won. The script cannot tell a value a test left from one that was there before (on 2026-11-25 four stock vehicles carried one), so it does not blank it. After a leasing or renting story that reached Ganho, check those vehicles by hand.
- **The supplier account** that the first factory order creates when none exists. It was created ahead on 2026-11-24, so a test no longer creates it.

Vehicle lines go before the deal because the flow `Impedir Apagar Negócio com Viaturas Reservadas` blocks deleting an open deal that has them; the syncing quote is un-synced before the quotes are deleted.

### Markers

- Deals: `Name` starts with `Teste agente · ` (nothing else in the org does).
- Everything else is found from the deals: lines, quotes, orders (`OpportunityId`), vehicles (`Encomenda__c`, the lines, the contracts), `Contract.Negocio__c`, service contracts by account and description, tasks/events/emails by `WhatId`/`RelatedToId`, files by their links.

Demo org only: names are those of Lobauto. Run the cleanup after each round of checks, before the showcase demo.

### Before the approver's stories: only test proposals may be waiting

The approver's stories (`verificacao/conversas/gestor-propostas-aprovador.json`) answer «sim» to what the agent offers. When the proposal a story names is not waiting for approval, the agent offers the one that is, and the scripted «sim» approves it. That happened on 2026-11-25: the story asked for the Cávado test proposal (Recheio since the reload of 2026-11-27), which had not reached approval, and the showcase proposal 00000017 (Beira Transportes Interior, now Patinter) was approved instead.

So, before running them:

1. Run the rep's stories first and read their replies: the test proposals the approver's stories name must really be in approval.
2. Check that nothing else waits for the approver: `SELECT ProcessInstance.TargetObject.Name, Actor.Name FROM ProcessInstanceWorkitem` must list only proposals of «Teste agente · …» deals.
3. Run the approver's stories one at a time (`--only`), reading each reply before the next.

The order in the file is the order to run them in, because each story leaves the proposals where the next one needs them:

| Story                                                                               | Needs                                                                                                | Leaves                                                         |
| ----------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------- | -------------------------------------------------------------- |
| `a-lista`, `a-equipa`, `a-rejeitar-sem-motivo`, `a-rejeitar-desiste`, `a-aprovar-*` | The Recheio proposal waiting for approval (the rep's `w-desconto-7` leaves it there)                 | Nothing changed                                                |
| `w-aprovar-um-passo`                                                                | The same                                                                                             | The Recheio proposal approved                                  |
| `w-administrador-envia-a-do-comercial`                                              | The Águas do Norte proposal out of approval (the rep's `w-leasing-alterar` takes it back at the end) | It waits for approval                                          |
| `w-rejeitar-com-motivo`                                                             | The Águas do Norte proposal waiting for approval                                                     | It is rejected                                                 |
| `w-rejeitar-motivo-depois`                                                          | The Águas do Norte proposal rejected or in draft: the story sends it for approval again itself       | It is rejected again, with the reason given in its own message |
| `w-do-administrador`                                                                | The Mota-Engil deal without a proposal                                                               | Its proposal approved in two steps                             |

## The administrator's own activity (`4-atividades-do-administrador.apex`)

`data/demo/5-atividades.apex` gives the rep emails, meetings and tasks on his fleet deals. The administrator (Fábio) owns the open private deals and had none, so the agents answered him with an empty week. This script gives his user the same kind of set on five of his open private deals: 4 client emails to answer, a meeting on the last working day with no result (the week status asks about it), a meeting on the next working day, and 3 open tasks (today, the next working day, two working days from now).

- Run it **after** the demo reload (`npm run demo:repor`): everything it creates hangs on an open deal, and the reload deletes the open deals with all that hangs on them.
- `SIMULAR = true` as shipped (rollback); a temporary copy with `false` writes. It first removes its own earlier output, so it can be re-run to refresh the dates.
- Markers: emails by `MessageIdentifier` `<loba-admin-N@exemplo.invalid>` (not the `<loba-demo-…>` of step 5, so `6-verificar` still counts the rep's 3); meetings and tasks by their exact subjects, owned by the administrator, on an open deal. The rep's records are never touched.
- First run: 2026-12-03, checked on the published `Assistente_Comercial` as the administrator («Que emails tenho por responder?» lists the 4; «Como vai a minha semana?» shows 2 tasks to do, 1 meeting to confirm, 1 to come, and asks about the ended one).

Lobauto's own rules the stories depend on: a proposal needs its Modalidade before it can be sent for approval, presented or accepted (leasing and renting also need the term and the residual value); the CPCV stage needs the delivery date, the deposit and the client's street; Ganho needs the CPCV date.
