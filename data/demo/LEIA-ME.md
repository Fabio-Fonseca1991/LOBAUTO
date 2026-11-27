# Repor dados: the demo reload (Lobauto demo org only)

One command rebuilds everything that is OPEN in the demo org, dated from the day it runs, and keeps the closed history as it is.
Use it before a demo (the delivery demo is on 4 December 2026: run it on 3 December).

```
npm run demo:repor                    # dress rehearsal: every step in SIMULAR, nothing is kept
npm run demo:repor -- --real          # the real reload (asks for the word REPOR)
```

(`python scripts/repor_dados.py` does the same; on a machine without `npm`, use it directly.)

## What it keeps and what it rebuilds

| Kept (never touched)                                                                                                                    | Rebuilt on every run                                                                                       |
| --------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| Closed deals (won and lost), their quotes, lines, contracts, service contracts and files; delivered cars; the workshop (WorkOrder, Case) | Open fleet deals (10) with quotes, approvals, reserved cars and the CPCV stage                              |
| Cars that are not on an open deal's line (a reserved car goes back to stock, the only Asset change), Product2, price books, Users, Campaigns | Open private deals (10) with test drives and one CPCV                                                      |
| The accounts "Lobauto — Stock" and the supplier "Mercedes-Benz Portugal"                                                                | Open leads (12), test-drive events                                                                         |
|                                                                                                                                         | Client emails, meetings and tasks of the rep, the decision-maker role on every open fleet deal            |

The **identity swap** (step 1) is the one thing done on closed history: the fictional companies become real ones **in place** (same Account Ids), and
the closed deals, quotes and service contracts that carried a fictional name are renamed. Amounts, stages, dates and lines never change.

## The steps

Run order is **1, 0, 0b, 2a-2e, 3a-3b, 4, 5, 6**. The numbers are file names, not the order: the identity swap goes first because it destroys nothing, so a stop there leaves the open pipeline intact.

| Step | File                                     | What it does                                                                                                                                                                                                     |
| ---- | ---------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1    | `1-empresas.apex`                        | Real companies in place (name, NIF, address, phone, website, sector), the 11 private buyers with valid NIFs and `@exemplo.invalid` emails, the contacts (invented people), the closed deals' names, converted leads. |
| 0    | `0-limpar-aberto.apex`                   | Deletes the open deals and what hangs from them, in batches of 12 (the runner repeats it until it prints `LIMPO`). Recalls pending approvals, releases reserved cars and recounts the stock of each model.        |
| 0b   | `0b-limpar-leads-atividades.apex`        | Deletes unconverted leads, loose open tasks, future loose events and leftover seed emails.                                                                                                                       |
| 2a-e | `2-pipeline-frota.apex` (one file, 5 runs) | The 10 open fleet deals: stages, quotes (Presented, In Review, Accepted), approvals (submitted by the rep, approved by the administrator), cars reserved by the org's own flows. One accepted deal per run.       |
| 3a-b | `3-pipeline-particulares.apex` (2 runs)  | The 10 open private deals, test drives, one deal at CPCV.                                                                                                                                                         |
| 4    | `4-leads.apex`                           | 5 fleet leads (real companies that are not clients yet) and 7 private leads, 3 of them with a future test drive.                                                                                                  |
| 5    | `5-atividades.apex`                      | 3 incoming client emails, 2 meetings (one ended, one upcoming), 3 open tasks for the rep, the "Decision Maker" role on the open fleet deals that have none. Self-cleaning: can be run alone to refresh the dates. |
| 6    | `6-verificar.py`                         | Read-only checks (V01-V19). Runs after the real reload; exit code 1 on any FAIL.                                                                                                                                  |

Data files: `empresas.json` (the real companies, with sources and the date each was read), `nomes.json` (old name to new name, contacts, buyers, forbidden names), `fontes.md` (the human version of the sources).
The data of steps 2 to 4 sits in a generated region at the top of each script (`// <<DADOS ...>>`); steps 1 and 5 regions are generated from the JSON files.

## How to run

1. `git pull`, then a dress rehearsal: `npm run demo:repor`. It checks the files (regions in sync, size under 30 000 characters, exactly one `Boolean SIMULAR = true;`), checks the org is the demo org (user `fabio@lobauto.com`, org id `00DgK00000VcU2DUAV`), runs a read-only preflight (every company and buyer found once, price books and products active, stock enough for the accepted deals, no factory order), then runs every step with `SIMULAR = true` (each one rolled back) and prints each step's `RESULT` and `LIMITES` lines. A pass without PARADO or ERRO writes a stamp in the temp folder.
2. `npm run demo:repor -- --real`. It refuses unless the stamp is from today, for this org and for these exact files. It prints the plan of step 0 (every open deal that will be deleted: **a hand-made open deal disappears too**), asks you to type `REPOR`, then runs every step really and ends with the checks. A partial re-run of a build step (`--only 3b`) skips the plan and the word; the stamp also covers the runner and `6-verificar.py`.
3. If the connection to Salesforce drops during a real step ("fetch failed"), the step may still have been saved on the server: the runner then asks the org what state the step left, goes on if it is complete and stops with that state otherwise. If a step stops, the steps before it ARE committed. The steps are idempotent: fix the cause and run `npm run demo:repor -- --real --only <step>` (for example `--only 3b`); a full re-run starts with step 1 then 0 and ends in the same state (new ids, new quote numbers, new dates).

Other flags: `--only 5` (one step; `2` means 2a-2e, `0` means 0 and 0b), `--yes` (skip the typed word), `--continuar` (do not stop at the first PARADO or ERRO), `--check` (compare regions, sizes and first lines only), `--gerar` (rewrite the generated regions from the JSON files), `--mostrar` (print the sf commands and the temporary copies, run nothing).
Developer Edition has a daily email cap: do not run `--real` more than twice a day (about 7 approval mails per run, to the owner's two mailboxes).

Every Apex script can also be run alone, always in SIMULAR as shipped: `sf apex run --file data/demo/5-atividades.apex --target-org LobautoOrg`. Only the runner sets `SIMULAR = false`, in a temporary copy.

## The markers

- `PARADO: <reason>; nada foi alterado.` a precondition failed before the first write; nothing changed.
- `AVISO:` something unexpected that does not stop the step (under SIMULAR some stops become an AVISO, because earlier steps were rolled back).
- `ERRO [<step>]` an exception: the whole transaction of that step is rolled back and the line names where it stopped.
- `RESULT-INICIO` the script passed its preconditions and began (the runner uses it to tell "never started" from "ended without a closing line").
- `LIMITES <block>: SOQL a/100 DML b/150 CPU c/10000 filas d/50` the governor use of each block (paste these back to tune the slices).
- Last line of every `RESULT`: `SIMULAR = true: tudo anulado (rollback).` or `SIMULAR = false: gravado.`
- Records that step 5 owns: emails by `MessageIdentifier` `<loba-demo-N@exemplo.invalid>`; meetings and tasks by their exact subjects, owned by the rep, on an open deal.

## What is real and what is invented

- **Real (public identity only):** the legal name, NIF, registered address, website, sector and, where the lookup found one, the phone of 16 companies and of the 5 companies behind the fleet leads. Read on 2026-11-26 from public registers; each company's sources and a confidence flag ("media" where a phone or an address was in conflict) are in `empresas.json` and `fontes.md`.
- **Invented:** everything commercial: deals, amounts, stages, quotes, discounts, contacts and their job titles (functional titles only, never an invented CEO or director of a real firm), the private buyers and leads (valid NIFs, invented addresses), the meetings, tasks and emails. Phones are demo-grade.
- **Emails:** every Contact, Lead and person-account email ends in `@exemplo.invalid`, so no message can reach a real company or person. The one exception: the rep's own user email (`ToAddress` of the seeded emails and the approval mails) is the owner's mailbox.
- Employees and annual revenue of the swapped companies are blanked (the old figures belonged to the fictional firms).

## What the runner will not do

It never deploys, never publishes an agent, never touches another org or an Asset except releasing a reserved car, never calls `git`. Under `--real` it is the only way anything is written.

## Known leftovers (declared, not hidden)

- **Converted leads cannot be edited** (the platform refuses). Five converted leads of closed deals keep real-looking addresses (Hugo Barbosa, Rita Pereira, Maria Carioca, Ana Cardoso, Paula Dinis); `6-verificar` prints them as `EXCECAO V07b` and counts them apart from the FAILs. Eight other converted leads are deleted by step 1.
- Old names that survive in untouchable history: PDF titles and email subjects of closed deals, and any quote or service contract name that refused the best-effort rename.
- The 10 old emails of closed deals keep their addresses: 7 are the owner's own, 3 (Galp's proposal and renting contract) come from `blackdetails1337@gmail.com`, the address of the converted lead Maria Carioca. They are history records; nothing sends them again.
- Converted leads are read-only in Salesforce. Step 1 deletes a converted lead whose deal is not closed only when Salesforce refuses the edit for that reason (8 on 2026-11-27; their accounts and contacts stay), and keeps the 5 converted leads of closed deals with their old email (`EXCECAO` lines).
- `EscolherViaturas` does not filter by condition: a used car can land on a new-vehicle quote. `6-verificar` prints `WARN V19` with each one; nothing fails.
- The scripts of the agents' tests in `data/agentes-loba/` (`1-dados-exemplo.apex`, `0-limpar.apex`) are superseded by steps 0b and 5. `2-negocios-de-teste.apex` looks up five accounts by their old names and stops with `PARADO` after step 1 until `CONTA_COM_MORADA` and `PLANO` use the new names (Domingos da Silva Teixeira, S.A.; Recheio - Cash & Carry, S.A.; Águas do Norte, S.A.; Torrestir Logistics, S.A.; Mota-Engil - Engenharia e Construção, S.A.). The agent conversation checks in `verificacao/conversas/` and the agent docs name the old companies and deals: re-read them against the new data before the agent tests are rerun.

## What is left to the real run

The dress rehearsal proves every script and the preflight against today's org, but not what needs the earlier steps committed:

- The committed order itself (1, cleanup, build) and a second `--real` ending in the same counts.
- No factory order (needs step 0 committed), the 20 reserved cars (17 fleet and 3 private), no used car chosen (`WARN V19`).
- The real governor use of slices 2b-2e (one accepted deal each); the rehearsal runs them with the old reservations still holding the cars, so slice 2d's numbers are not representative. A clean ERRO plus a change of the slice letter in the data is the remedy.
- The CPCV and quote PDF jobs after commit, the approval route as the rep and the one pending approval left for the live demo, and the approval mails.
- That a renamed company is found by NIF afterwards, and that step 5 attaches to the deals of step 2 (in the rehearsal it uses the old deals of the same account).
- `6-verificar.py` all PASS (`WARN V19` and `EXCECAO V07b` are declared, not failures). Run alone against today's org it fails on purpose: old names, old test leads, past dates.
