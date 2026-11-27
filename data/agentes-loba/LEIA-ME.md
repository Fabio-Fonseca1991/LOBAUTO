# Demo data for the two LOBA agents (Lobauto demo org only)

Fills what the org lacks so three agent answers are not empty:

- "Que emails tenho por responder?": 3 incoming client emails to Ricardo Fonseca.
- "Como vai a minha semana?": 2 client meetings and 1 task for Ricardo.
- The decision-maker line of a deal summary: Role "Decision Maker" on contact roles of Ricardo's fleet deals.

## What `1-dados-exemplo.apex` creates

| Record | What |
| --- | --- |
| EmailMessage 1 (3 h ago) | Vitor Almeida, Cimentos do Tejo (Negociacao): delivery date, "com urgencia", "ate sexta-feira". Ranked Urgente e importante. |
| EmailMessage 2 (20 h ago) | Marta Lourenco, Cimentos do Tejo: missing contract draft. Ranked Importante. |
| EmailMessage 3 (31 h ago) | Catia Ribeiro, Farmacias Reunidas do Porto (Proposta de Valor): data sheet and leasing instalment. Ranked Pode esperar. |
| Event (yesterday 10:00-11:00) | Meeting with Nuno Silva, Transportes Silva, no Resultado, so the week status asks what happened (POR_CONFIRMAR). |
| Event (later this week 10:30-11:30) | Presentation of the fleet renewal proposal with Tiago Nogueira, Frota Atlantico. |
| Task | Open task due this week (Friday) on Cimentos do Tejo. |
| OpportunityContactRole | Role "Decision Maker" set on the 3 existing blank roles of Ricardo's fleet deals, plus 2 new roles (Vitor Almeida on Cimentos do Tejo, Bruno Machado on Farmacias Reunidas) so each email deal has a decision-maker. |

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
