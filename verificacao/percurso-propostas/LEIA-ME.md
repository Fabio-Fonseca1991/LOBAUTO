# Quote journey test (Step 0, throwaway)

A throwaway Apex test that walks Lobauto's fleet-quote journey as the rep (Ricardo) and as the administrator (Fábio), each on his own deal and on the other's, and **reports what the org did**. It asserts nothing: every test method ends with `Assert.fail(report)`, because a failure message is the only way to bring text back from a check-only deploy. **A "failed" test run is the expected result.** The only real failures to look for are a compile error (`componentFailures`) or a report that says the set-up could not run.

It exists to prove, before the writing side of the proposals agent is built, what Lobauto's own rules, flows, approval process and Apex really do when the user is a rep and when he is an administrator, in **user mode**.

## What is here

This folder is outside `force-app/` and outside every package directory in `sfdx-project.json`, so no ordinary `sf project deploy` can pick it up. The Metadata API package is in `pacote/` (the explanatory file stays outside it so the deploy zip holds only `package.xml` and `classes/`).

| File (in `pacote/classes/`) | Role |
| --- | --- |
| `PercursoPropostasTest` | The only test class (`@IsTest(SeeAllData=true)`): 196 thin methods: each of the 28 segment runs once per page of its report (see "Message length"). |
| `PercursoPropostasSegmentos` | Segments without approval: build, close (stock), close (not enough stock), loss. |
| `PercursoPropostasAprovacao` | Segments with approval: approve, reject and recall, crossed submit, rehearsal of "present". |
| `PercursoPropostasBase` | The report, the user-mode writes (`AccessLevel.USER_MODE`), `Approval.process`, set-up. |
| `PercursoPropostasLeitura` | Every read of the journey: `Database.queryWithBinds(..., USER_MODE)`, fields filtered by what the user may read. |
| `PercursoPropostasSistema` | Set-up and diagnostics only, in **system mode**: users, client account, the deal (lead conversion), models with free stock, the pending approval work item, "SIS" counts. |

All six classes are test classes (`@IsTest`), so they need no code coverage and nothing in them can run outside a test.

## Safety

- **A test rolls everything back, and a check-only deploy (`--dry-run`) saves nothing.** No record, order, vehicle movement, PDF or email stays in the org. There are no callouts and no real emails (emails and queued jobs inside a test never leave the org).
- It reads real data (`SeeAllData=true`): the catalogue, the stock, the real clients. The deals, leads and quotes it creates are named `ZZ Percurso ...` and exist only inside each test's transaction.
- **It needs the owner's OK every time it is run.** A check-only run is a run against Lobauto. Do not run it, and never deploy it for real.

## The users

Selected by `User.Username`, which is unique and stable: `ricardofilipe@lobauto.com` (profile Comercial B2B Lobauto) and `fabio@lobauto.com` (System Administrator). Never an Id. The approver of the quote approval is whoever the org assigns: the test finds the pending work item and decides as the assigned user if that is one of the two (today it is Fábio).

## The command

Run from PowerShell (`sf` does not work from Git Bash here), from the repository root:

```powershell
sf project deploy start --metadata-dir verificacao/percurso-propostas/pacote --target-org LobautoOrg --dry-run --test-level RunSpecifiedTests --tests PercursoPropostasTest --wait 60
```

Expected: status `Failed` with 196 test failures (the pages of the 28 reports); the run takes about 15 minutes. Anything under *Component Failures* instead means a compile error: the run produced no report.

## Reading the report

Each failure message is one report: a header line (segment, who acted, whose deal, counts of `OK` and `NAO`, SOQL and DML used), then one line per step.

- `OK  <step> | <what the org did after it>`: the step was accepted; after `|` is what was read back in user mode (statuses, totals, the deal's lines, vehicles and their state, orders, contracts).
- `NAO <step> | [STATUS_CODE] <the org's exact message> (campo X)`: refused, with the status code and the org's own message (cut at 330 characters).
- `.. <note>`: set-up facts, fields the user cannot read (`sem acesso de leitura a ...`), reads that were refused, limits, PDF documents after `Test.stopTest()`.
- `SIS` in a line is a count taken in system mode, only to compare with what the user sees.

From the terminal output the failures are listed under *Test Failures*. For the whole text use JSON:

```powershell
sf project deploy start --metadata-dir verificacao/percurso-propostas/pacote --target-org LobautoOrg --dry-run --test-level RunSpecifiedTests --tests PercursoPropostasTest --wait 90 --json | Out-File -Encoding utf8 resultado.json
$r = (Get-Content resultado.json -Raw | ConvertFrom-Json).result.details
$r.componentFailures | Format-List *          # compile errors, if any
$r.runTestResult.failures | ForEach-Object { "=== $($_.name).$($_.methodName)"; $_.message }
```

Keep `resultado.json` out of git. **Message length:** the platform cuts a test's failure message at 750 characters (measured on 2026-11-24, in the CLI result and in the REST deploy result alike). So a report comes back in pages of `TAMANHO_PAGINA = 590` characters: each test method sets `PercursoPropostasBase.pagina` and returns that page, with `p<page>/<total>` in its first line. `python -I juntar_paginas.py resultado.json` joins the pages into one text per segment and says when a page is missing. The joined result of the first full run is `resultado-2026-11-24.txt`.

## The methods

Six segments, each with four combinations (actor, owner of the deal): Ricardo on his own, Ricardo on Fábio's, Fábio on his own, Fábio on Ricardo's; plus four extras. Names are `<segment><Combination>`.

| Segment | What it does and reports |
| --- | --- |
| `construir` | Deal to Proposta / Cotação; create the quote; add a vehicle line and a maintenance-plan line; change a line; delete a line; volume discount 3 %; rehearsal (discount 8 % inside a savepoint: totals inside, rollback, totals after, queued jobs and emails added); present inside the limits (quote status, deal amount and proposal state); change the discount after presenting; a new proposal after presenting (the previous one's status, the deal's accepted value); present it. PDF documents counted after `Test.stopTest()`. |
| `fechar` | Present; the client accepts **with enough stock** (2 vehicles + 2 plans): the deal's lines, vehicles and their state; Negociação; "Falta para o CPCV"; CPCV (delivery +45 days, deposit 1000; the CPCV date is Lobauto's); Ganho: stage, vehicles' state and account (the client's?), contracts seen by the user vs in the system. |
| `semStock` | The same, asking for **free + 2** vehicles of the scarcest model with stock (no plans): the factory-order path, never run in this org. Reports the order, its items, the supplier account (created on first order), vehicles reserved vs *Em Trânsito*, then Negociação, CPCV and Ganho with vehicles still on the way. |
| `aprovar` | Q1 at 7 %: present directly (refused?), submit; the user who is **not** the approver tries to approve; the approver approves; Q2 at 12 %: submit, approve level 1 (Direcção Comercial), approve level 2 (CEO). Status and deal after each. |
| `rejeitarERecolher` | Q3 at 7 %: submit, the approver rejects (comment), the actor corrects the discount to 4 % and presents, the client refuses (`Denied`); Q4 at 7 %: submit, the actor recalls (`Removed`), status afterwards. |
| `perda` | Present, accept, Negociação; lose without a reason; lose with "Escolheu concorrente" without a competitor; lose with reason and competitor "Auto Sueco"; reports vehicles released, the quote's status and the factory order left behind. |
| `cruzado...` (2) | The deal's owner creates a 7 % quote; the **other** user tries to submit it (the process allows only the owner); then the owner submits. One method per direction. |
| `ensaioDeApresentar...` (2) | Presents a quote inside a savepoint and rolls back, then runs `Test.stopTest()`: did the queued PDF job leave a `QuoteDocument` behind a rolled-back present? Own deal only, one method per user. |

Each method calls `Test.startTest()` once, after the set-up, and `Test.stopTest()` once, at the end, because queued work (the quote PDF) runs only at `stopTest`.

## What the test does not cover

Sending the proposal or the CPCV to the client, receiving the factory order, the real PDF (a test does not render the Visualforce page for real), and anything that needs a user other than Ricardo and Fábio.
