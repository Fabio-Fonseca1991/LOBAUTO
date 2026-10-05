# Fleet Lessor Model and Pipeline Fixes — Plan

Spec: `docs/superpowers/specs/2026-10-05-fleet-lessor-model-and-pipeline-fixes-design.md`
(approved by the user on 2026-10-05, deletion list included).

Every task: test first (watch it fail), code, all local tests in a validation
(`sf project deploy validate --test-level RunLocalTests`), quick deploy, check on
the real page where there is one, commit. Drift check of anything the user edits
in App Builder (flexipages, layouts, paths) before deploying it, as its own step.

## Phase 1 — fixes that do not need the lessor model

- [x] T1 CPCV date cleared when a deal leaves CPCV backwards (both funnels).
- [x] T2 `Opportunity.EstadoDaProposta__c` kept from the newest quote; fleet deal
      enters Negociação only with a quote Apresentada or Aceite; path step.
- [x] T3 New Quote on a deal with lines groups the copied lines per model and
      discount.
- [x] T4 Fleet maintenance contract only with a plan, lines at the plan price,
      an Entitlement per vehicle; chosen contract follows the same rule; Ganho
      path guidance.

## Phase 2 — lessor model

- [x] T5 Setting `Condicoes_de_Locacao`; quote fields (modality, term, residual,
      entry, rate, plan total, fee formulas) and their rules.
- [x] T6 Approval for every leasing/renting quote; bank only for Crédito;
      acceptance copies the terms to the deal.
- [x] T7 Quote PDF prints the leasing/renting terms; CPCV gate asks the sinal only
      on purchases; `Lobauto_Contrato_Locacao` generated at the CPCV stage.
- [x] T8 Ganho by modality: `Em Contrato`, `Asset.ContratoDeLocacao__c`, Contract
      created and activated (`ContratoDeLocacao`).
- [x] T9 Lessor money moved from ServiceContract to Contract; reports, report type
      and Asset formulas follow; access; paths.

## Phase 3 — data

- [x] T10 Clean-up rehearsal (rolled back) with counts, then real.
- [x] T11 Demo set through the real process; final check of the pipeline.

## Log

- 2026-10-05 Phase 1 done: 133/133 local tests, quick deploy, org == repo
  (flows synced to the org's canvas positions), Path checked on Aveiro's deal.
  Ruling: `Cobrir_Viaturas_no_Contrato` is gone — deploying it Obsolete does not
  deactivate it and a destructive deploy cannot delete an active flow; it was
  deactivated (FlowDefinition activeVersionNumber 0) and its 8 versions deleted
  through the Tooling API. `ContratoDeFrota` now covers chosen contracts too.
  Ruling: copied quote lines are merged on insert (any draft quote), because
  inserting a quote through the API copies nothing; only the screen's New Quote
  copies, right after the quote.
- 2026-10-05 T5+T6 done: 139/139 local tests, quick deploy, quote page section
  "Condições de Pagamento" and quote Path checked on screen.
  Ruling: the completeness checks (modality; term and residual for leasing and
  renting; renting plans for every vehicle and of the term's length; entry below
  the vehicles' value) live in the before-save flow `Proposta_Completa` with
  custom errors, because Submit for Approval changes the status through an
  approval field update, which validation rules do not see. Range checks that
  hold on every save (residual 0-100 %, entry not negative, leasing 12-72 months,
  renting 36/48/60) stay validation rules.
  Ruling: `CotacaoAceite` reads in system mode; this org enforces field access on
  Apex queries, and acceptance runs as whoever accepts.
- 2026-10-05 T7 done: 146/146 local tests, quick deploy. The CPCV gate asks for
  the sinal only on purchases; the CPCV stage files a Contrato de Leasing/Renting
  (`Lobauto_Contrato_Locacao`) for fleet leasing and renting, and the CPCV page
  redirects there; the proposal PDF prints the payment terms.
  Ruling: `FaltaParaCPCV__c` treated blanks as zero, so a missing sinal never
  showed while the gate refused it (pre-existing bug caught by the new test);
  now BlankAsBlank — the other numbers it reads are roll-ups or wrapped in
  BLANKVALUE.
  Ruling: the contract code was written before its tests; the behaviour tests
  were run first against the live org (RED: the gate demanded the sinal) and the
  controller unit tests came with the code they compile against.
  Pending: render the contract and proposal PDFs once the demo data exists.
- 2026-10-05 T8 done: 149/149 local tests, quick deploy, org == repo. A fleet in
  leasing or renting is handed over Em Contrato (no purchase date) and gets an
  activated Contract (ContratoDeLocacao) with the accepted terms, the vehicles'
  acquisition cost and each vehicle's expected residual.
  Ruling: `ContratoDeFrota` and `ContratoDeLocacao` are without sharing — a
  vehicle's sharing follows its account, and once the handover flow gives it to
  the customer the salesperson may not edit it; the flows' order is not
  guaranteed, so the classes must not depend on it.
  Ruling: Em Contrato had to be added to the three Asset record types too.
- 2026-10-05 T9 done: the lessor money lives on the Contract. Report type
  Contratos de Locação; Rentabilidade_Frotas (margem projectada por contrato) and
  Ranking_Frotas_Retorno (leasing vs renting) rebuilt on it with the same names;
  the dashboard tile retitled. Frotas_Rentabilidade now covers maintenance only;
  Margem Bruta and Manutenção sobre Receita compare the plans sold (TotalPrice)
  with the maintenance cost. 15 lessor fields deleted from ServiceContract.
  Ruling: the four per-vehicle profitability formulas on Asset (Receita
  Imputada, Margem Operacional, Margem do Ciclo, Retorno sobre o Capital) now
  read the vehicle's Contrato de Locação; only leased and rented vehicles are
  Lobauto's capital. Ranking_Viaturas_Retorno filters on that contract.
  Ruling: the org's Visao_Geral dashboard had a tile the repo did not (the user
  added Ranking de Viaturas por Retorno); the org version was taken as the base.
  Note: my first scan missed the Asset formulas (wrapped `<formula` tags and
  `ContratoFrota__r.` references); the platform refused the deletion atomically.
- 2026-10-05 T10 done: rehearsal rolled back with counts, then real. 34 incoherent
  deals deleted with their 6 quotes; the 8 old maintenance contracts and their
  entitlements deleted; 5 reserved vehicles back to Em Stock. Kept: vehicles
  (224), accounts, contacts, 225 work orders, 32 cases.
  Ruling: 4 deals were blocked by the delete guard; they were moved to Perdido
  first.
  User decision: the 23 cases tied to the old Assistência 24h entitlements were
  unlinked and kept.
- 2026-10-05 T11 done: 10 scenarios built through the real process (quotes
  00000016-00000023): Farmácias presented (cash), Beira leasing in approval,
  Cimentos credit in Negociação, Frescos leasing at CPCV, Aveiro renting won,
  Atlântico cash with plan won, Silva credit won, Douro Norte lost, Ana Rodrigues
  B2C at CPCV, Maria Santos B2C won. Fees hand-checked: renting 3 097,50 EUR,
  leasing 3 425,52 EUR. 150/150 local tests, quick deploy.
  Ruling: the Contrato de Leasing/Renting printed the three values it calculates
  (vehicles, residual, total of fees) in en_US; the controller now formats them
  as Portuguese euros (`emEuros`, tested). The closing section, signatures and
  note stay together and spacing was tightened so a 3-vehicle renting with a
  plan fits on one page.
  Ruling: the demo quotes were created by the admin and printed him as account
  manager; they now belong to the deal's salesperson, and the PDFs and both
  contracts were generated again and checked rendered.
  Ruling: the only Sprinter 317 in stock had no plate, VIN, colour or price and
  the Aveiro renting delivered it; the record was completed like the other new
  vans (AU-52-RC, cost price 41 200 EUR).
  Ruling: the demo script could not read Contract.Name as admin; Admin profile
  FLS (minimal package), Gestao_de_Frotas_B2B read access to the Contract's
  name, dates, term and description, and the Name at the top of the layout.
  Proposal label now "Manutenção incluída (por mês)".
- 2026-10-06 Final review of the 8 lessor-model commits (code-review skill, high),
  10 findings verified against the code and the org, one fix pass:
  Final: fixed a plan product without a duration made Ganho crash — Product2
  rule Plano_tem_duracao; umPlanoDeManutencaoTemDeTerDuracao RED->GREEN.
  Final: fixed mixed plan durations ended every vehicle's coverage with the
  first plan — each entitlement runs its own plan from delivery, a new
  contract lasts the longest plan; cadaViaturaFicaCobertaOTempoDoSeuPlano
  RED->GREEN.
  Final: fixed winning a deal twice (admin reopen) made a second lease
  Contract — ContratoDeLocacao skips deals that have one;
  ganharOutraVezNaoCriaOutroContratoDeLocacao RED->GREEN.
  Final: fixed acceptance copied lessor terms whatever the modality (a Credito
  quote at 84 months could not be accepted; a cash deal kept a term and
  residual) — only leasing/renting copy them, a credit keeps the bank's term,
  cash clears them; umaCompraAceiteNaoFicaComCondicoesDeLocacao and
  aceitarUmCreditoNaoMudaOPrazoDoBanco RED->GREEN. Suite 155/155, quick deploy.
  Final: Ruling: modality change at the same total (finding 1) — not a defect:
  a new quote clears the accepted value, so acceptance always changes it.
  Final: Ruling: same model at different prices merged (finding 3) — not a
  defect: Preco_de_catalogo forces the catalogue price on every quote line.
  Final: Ruling: contract chosen after Ganho covers nothing (finding 4) — by the
  user's decision, coverage comes from a plan sold; a deal with a plan already
  has its contract at Ganho.
  Final: Ruling: blank proposal state on old deals (finding 9) — none exist
  after the clean-up; every fleet deal with a quote has it.
  Final: minor (deferred): a model without a cost price would count as 0 in the
  Contract's acquisition cost and inflate its margin; every active vehicle
  model has one today.
  Final: minor (deferred): the Contrato de Leasing/Renting page recalculates
  start date, vehicle value and residual on its own; the CPCV gate gives it the
  same inputs as ContratoDeLocacao, but one shared helper would be tidier.
  Also: the repo's lead routing rule still named Marta Costa, who does not
  exist; synced from the org (B2C leads go to Flavia Barros).
