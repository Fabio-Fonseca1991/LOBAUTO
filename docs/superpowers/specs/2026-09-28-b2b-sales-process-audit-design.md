# B2B (Frota) Sales Process Audit — Design

Date: 2026-09-28
Org: `LobautoOrg` · Branch: `paginas-lead`

## Goal

Every detail of the B2B fleet sales process is **correct** (it works, rules
block the right things, the B2B salesperson has the right access) and
**simple** (no leftovers, no duplicates, Portuguese throughout). Correctness is
checked first, then tidiness, at every stage.

## Scope

The B2B journey, one stage at a time, in this order:

1. **Lead Empresa B2B** — entry, fields, layout, status (`Leads_Frotas`), Path
2. **Lead conversion** — Account, Contact, Opportunity; `Herdar_Dados_da_Lead_Convertida`
3. **Early Opportunity stages** — up to qualification (`Frota_B2B` business process)
4. **Proposal** — Quote, discount approval, quote PDF, bank financing (see below)
5. **Negotiation and CPCV** — financing must be approved before CPCV
6. **Closed Won** — Contract (leasing), ServiceContract (maintenance), vehicle delivery.
   Check with the user whether a bank-financed deal needs a payment schedule on
   Lobauto's Contract at all, since the bank pays Lobauto.
7. **Closed Lost** — releasing vehicles, loss reason, competitor
8. **Final cross-cutting pass** — access, reports, dashboard

B2C is out of scope, except where a shared component (flow, rule, list view)
serves both. A change to a shared component must not break B2C, and the B2C
end-to-end test must still pass.

## Bank financing (decided 2026-09-28)

When a company does not pay cash, its bank approves the financing and pays
Lobauto; the company stays the customer. Salesforce's Automotive Cloud models
this with application forms and document checklists, but `LobautoOrg` has none
of those objects and this is an academic project, so the step hangs on the
standard Quote instead:

| Step | Where                               | What happens                                                                                                      |
| ---- | ----------------------------------- | ----------------------------------------------------------------------------------------------------------------- |
| 1    | Opportunity, "Proposal/Price Quote" | Salesperson creates the Quote from the Opportunity and syncs it                                                   |
| 2    | Quote → Approved                    | Internal discount approval, as today                                                                              |
| 3    | Quote → Presented                   | The PDF with the products is generated and attached; the company takes it to the bank                             |
| 4    | Quote, Files                        | The bank's approval documents are uploaded to the Quote                                                           |
| 5    | Quote → Accepted                    | For a financed deal, requires the Quote checkbox "Aprovação do banco recebida"; not needed for "Pronto pagamento" |
| 6    | Opportunity                         | When the Quote is Accepted, a flow ticks `FinanciamentoAprovado__c`; the deal can then go to CPCV                 |

Changes to what exists:

- The PDF moves from _Needs Review_ to **Presented**, so no unapproved discount reaches the customer.
- `Financiamento_aprovado_no_fecho` moves from Closed Won to **CPCV**.
- `Credito automovel` and `Leasing pessoal` (private-customer products) are hidden from the Frota B2B record type.
- The bank approval is a checkbox the salesperson ticks when uploading the letter, not an automatic file check, to stay junior-explainable.

## Step 0 — Make the repo match the org (per stage)

The first comparison (2026-09-28) showed drift in **both** directions: the org
has changes the repo lacks (a Work Orders tab on the LOBAUTO app, sample
fields on standard layouts) and the repo has changes never deployed (the
Opportunity Path using `FaltaParaCPCV__c`, cleaned standard Account/Contact/Case
layouts). A single "retrieve everything" would overwrite the repo-only work, so
Step 0 runs at the start of each stage instead:

1. Retrieve that stage's metadata from `LobautoOrg` into a scratch folder (not
   the repo) and compare it with the repo, ignoring element order.
2. Files where the org is ahead and that the stage will edit: retrieve them into
   the repo and commit that sync on its own before editing.
3. Files where the repo is ahead: record them as findings for the stage that
   owns them; they are deployed only after that stage's review.

## Per-stage checklist

Applied to every object the stage touches:

| Area                      | What is checked                                                                                                               |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------- |
| List views                | Useful for a B2B salesperson, Portuguese names, correct filters and columns, correct visibility; Salesforce leftovers removed |
| Record page and layout    | Which page/layout the B2B record type actually gets; duplicate pages; section order; required fields; related lists; buttons  |
| Compact layout            | Key fields shown in the highlights panel                                                                                      |
| Path                      | Each step's key fields are the ones the next stage requires; guidance text                                                    |
| Fields and picklists      | Unused fields, labels, help text, picklist values per record type                                                             |
| Validation rules          | Fires at the right moment, clear Portuguese message, no overlap between rules                                                 |
| Automation                | One job per flow, no duplicates, no dead branches                                                                             |
| Buttons and quick actions | Only what B2B needs                                                                                                           |
| Access                    | What "Comercial B2B Lobauto" + its permission sets can read/edit, verified as that user                                       |
| Reports and dashboard     | Everything above, as it appears in reports                                                                                    |

## Stage workflow

1. **Review** — read the org metadata for the stage, walk the checklist.
2. **Findings** — list every finding (what, where, why it matters, proposed fix)
   in that stage's plan under `docs/superpowers/plans/`, with the proposed
   changes already dry-run against the org.
3. **Approval** — the user decides which findings to fix by reviewing that plan.
4. **Fix** — change the metadata in the repo, following the project rules
   (CamelCase field API names, access via permission sets only, junior-explainable
   code, prettier/eslint clean).
5. **Deploy and verify** — deploy to `LobautoOrg`; check the surroundings
   before and after; verify as the B2B user; extend `PercursoComercialB2BTest`
   to cover the stage; run it together with `PercursoComercialB2CTest`.
6. **Commit** — one commit per stage.

## Success criteria

- Every checklist area has been reviewed for every stage, with findings
  recorded and each one fixed or explicitly accepted.
- `PercursoComercialB2BTest` covers the full journey from Lead to Closed
  Won/Lost and passes as the B2B user; `PercursoComercialB2CTest` still passes.
- No Salesforce default leftovers remain on B2B surfaces unless deliberately kept.

## Progress

- **Stage 1 (Lead Empresa B2B) — done 2026-09-28**, commits `076f9ea`..`988cd73`
  (plan: `docs/superpowers/plans/2026-09-28-b2b-audit-stage-1-lead.md`).
  B2B + B2C end-to-end tests: 24/24. Report "Leads de Frota por Estado" lives in
  the new folder "Comercial B2B" (View: role Standard_B2B_User).
  New finding for Stage 8 (access): the B2B salesperson holds Agentforce
  admin/builder permission sets (CopilotSalesforceAdmin,
  AgentforceServiceAgentBuilder, AgentPlatformBuilder), against the
  minimum-access model.
- **AI sub-project (from D1)** — company research (Agentforce "Search the Web")
  plus a "Sugestões" button for the best fleet, editable and savable. Design
  approved 2026-09-28:
  `docs/superpowers/specs/2026-09-28-b2b-lead-ai-research-and-suggestions-design.md`.
  The "Search the Web" wiring comes from Salesforce's public Agent Script
  examples, so no test agent is created in the org.
  Built 2026-09-28 (`81ee767`..): both agents (drafts, tested in live preview),
  the four fields and the conversion copy, the catalogue action, the pages,
  the old field deleted, Ricardo's AI access reduced to `CopilotSalesforceUser`.
  Both agents published and active (v1); flows, buttons and agent access
  deployed. The flow's AI Agent action returns the answer wrapped in JSON
  (`{"type":"Text","value":...}`), so `TextoDaRespostaDoAgente` takes out the
  text for the result screen. Tests 44/44. A flow button that requires its own
  permission is hidden from users without it, the admin included (the B2C
  "Marcar test drive" behaves the same), so the buttons are checked as Ricardo.
  Pending: the user's check as Ricardo (Login As).
  New finding for Stage 2: the org has two Account pages that aren't in the
  repo and aren't assigned anywhere (`Account_Record_Page1`,
  `Account_Record_Page2`); company Accounts open with the default page.
- **Research by prompt template (user's change, 2026-09-28):** the company
  research is the field-generation template `Pesquisar_Empresa_na_Web`, built
  in Prompt Builder with the Search the Web resource
  (`invocable://webSearchStream`, `SalesforceDataAction:webSearchStream`).
  The Related tab of the fleet lead got the "Já é cliente?" card
  (`lobautoLeadCliente`). The old Pesquisar Empresa button stays as is.
- **Opportunity process (Stages 3–7) — done 2026-09-28**, commits `2a43a07`..:
    - Decisions: stages keep all steps (labels only); the discount approval is
      submitted when a fleet deal enters the proposal (B2C still at CPCV).
    - Labels in Portuguese for quote statuses, deal type, loss reasons and
      decision process.
    - **Stages in Portuguese as new values (2026-09-29).** In this org a stage's
      name is fixed once it exists: the Setup edit form shows it as plain text
      and a metadata deploy of new labels is logged but ignored. So the stages
      were replaced: Prospeção, Qualificação, Análise de Necessidades, Proposta
      de Valor, Identificar Decisores, Proposta / Cotação, Negociação, CPCV,
      Ganho, Perdido (API name = label). The 33 deals in English stages were
      moved by the administrator while the automations still named the English
      stages, so no "changed to meet" flow fired (rehearsed and rolled back
      first: 1 write of 33 rows, no other effect; close dates and
      probabilities kept). Then every flow, rule, Path, sales process and test
      was switched (validated with tests before the move, quick-deployed right
      after it), and the 10 English stages were deactivated. Perception
      Analysis was in no sales process and had no deals, so it has no
      Portuguese copy. Flow API names keep "Closed_Won"/"Closed_Lost"; their
      labels say Ganho/Perdido. The Eficiência Comercial report (time in
      stage, from stage history) shows English rows up to 2026-09-29 and
      Portuguese rows after. All 107 local Apex tests pass.
    - **Quotes (2026-09-29).** Starting a quote sync replaces every deal line
      and loses the vehicle links (rehearsed and rolled back: 18 of 18 lost),
      so the deal lines are the only truth and the quote is a copy that is
      never synced. The fleet deal shows a Cotações list (Status, newest
      first) in Proposta / Cotação, Negociação and CPCV; its standard New
      Quote copies the deal lines. Rules: a quote is created only on a fleet
      deal in Proposta / Cotação or Negociação, and it can only be Apresentada
      or Aceite when its total equals the deal's value. The quote page lost
      Start Sync and the standard (unbranded) Create PDF and Email Quote.
      A new quote is valid 30 days (flow Validade_da_Cotacao) and the salesperson
      can change the date. Financiamento Aprovado is read-only for the fleet
      salesperson (edit moved from Vendas_Base to Particulares_B2C) and is
      switched off when a fleet deal's value rises after the bank approved it
      (flow Reabrir_Financiamento_ao_Subir_Valor). Quote line discounts are
      read-only: prices are set on the deal lines. Data: 4 syncs stopped (the
      21 deal lines and 4 vehicle links kept), 2 quotes that no longer
      matched their deal set to Recusada, the quote without a deal and the
      private-sale quote deleted. Open: the approved volume discount % changes
      no price (typed twice); CPCV only requires one line with a vehicle.
    - Fleet deal page renamed "Negócio Frota B2B", header buttons 31 → 6, Files
      added; deal views translated, 4 leftovers deleted, "Negócios de Frota
      Abertos" added; 4 Salesforce sample fields and the Delivery Status button
      deleted; Main Competitor(s) relabelled Concorrente.
    - The pending "Falta para o CPCV" field is live on both layouts and Paths.
    - Bank financing: quote checkbox `AprovacaoDoBancoRecebida__c` (required for
      Aceite on a financed deal), accepting it ticks `FinanciamentoAprovado__c`
      (`Aprovar_Financiamento_ao_Aceitar_a_Cotacao`), financing approved before
      CPCV on fleet deals, quote PDF at Apresentada
      (`Gerar_PDF_da_Proposta_ao_Apresentar`), no quote Apresentada with an
      unapproved discount; approval flow `Submeter_Aprovacao_do_Desconto`. The
      two replaced flows were deactivated and deleted through the Tooling API
      (the Metadata API refuses to delete them).
    - The private-customer financing options were already hidden on fleet deals.
    - Tests: 57/57 (B2B 15, B2C 18, quote PDF 3, catalogue 5, stock 8, customer
      card 3, agent answer 4 + the rest of the regression set).
    - Left for later: the B2C Opportunity page is ahead in the org (Dynamic Forms
      version not in the repo); the Quote object still uses the standard page.
- **Quotes redesigned (2026-09-30)** — replaces the 2026-09-29 quote model above,
  which the user found confusing. Design and decisions:
  `docs/superpowers/specs/2026-09-30-fleet-quote-process-design.md`. The fleet
  proposal is built on the quote (catalogue prices, discount as a %, volume
  discount for all lines); approval of the quote by the director (and CEO) before
  it is presented; the PDF goes to Quote PDFs; a new quote replaces the previous
  one; on acceptance `CotacaoAceite` gives the deal one line per vehicle, and the
  vehicles are allocated before the CPCV, which now needs every vehicle line
  allocated and the accepted value. Quote statuses: Rascunho, Em Aprovação,
  Aprovada, Não Aprovada, Apresentada, Aceite, Recusada (Por Rever off). Quote
  page with a Path; Notes & Attachments removed from the quote and fleet deal.
  Removed: rule Cotacao_igual_ao_negocio, flow Reabrir_Financiamento_ao_Subir_Valor
  (deleted through the Tooling API). All 113 local Apex tests pass.
