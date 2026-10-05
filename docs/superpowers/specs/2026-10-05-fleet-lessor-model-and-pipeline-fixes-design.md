# Fleet Lessor Model and Pipeline Fixes — Design

Date: 2026-10-05
Org: `LobautoOrg` · Branch: `paginas-lead`
Builds on: `2026-09-30-fleet-quote-process-design.md`. Comes before the two
designs still waiting to be built (`2026-10-01-fleet-factory-orders-design.md`,
`2026-10-01-fleet-maintenance-pricing-design.md`).

## Why

The pipeline review of 2026-10-05 found the quote → deal → vehicle → CPCV chain
sound, but three things that do not fit the business, two smaller gaps, and
data that no longer follows the process:

1. The org mixed two businesses. The deal and the fleet contract carry lessor
   fields (term, residual, monthly leasing, acquisition cost, resale revenue,
   return on capital), but at Ganho every fleet vehicle was sold to the
   customer, with the bank paying Lobauto, even on Renting.
2. The fleet maintenance contract lists each vehicle at its sale price, so it
   is worth the fleet's purchase value (3.47 million on Construções Douro
   Norte). The maintenance plan sold never appears on it, and a fleet that
   bought no plan still gets a 36-month contract.
3. A deal can enter Negociação with no proposal presented; four such fleet deals
   hold 2.65 of the 4.47 million weighted fleet pipeline.
4. The CPCV date survives when a deal goes back from CPCV, so the next CPCV
   prints the old date and the deal closes on it.
5. A revised proposal made with New Quote copies the deal's lines, one per
   vehicle: nine Sprinters print as nine lines.

## What the user decided

| Question                                   | Decision                                                                                                                                                                                                                      |
| ------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Leased or rented fleets                    | **Belong to Lobauto.** Lobauto is the lessor.                                                                                                                                                                                 |
| End of term                                | Renting: the vehicle always returns. Leasing: the customer may buy it for the residual value, or return it.                                                                                                                   |
| Who approves a leasing or renting customer | Lobauto, internally: every leasing or renting proposal goes to the direction through Submit for Approval. The bank stays only for Crédito.                                                                                    |
| Maintenance by modality                    | Renting always includes maintenance in the monthly fee. Leasing, Crédito and Pronto pagamento sell it as an optional plan.                                                                                                    |
| Fleet bought with no maintenance plan      | No service contract.                                                                                                                                                                                                          |
| Monthly fee                                | Calculated from the proposal, never typed. The annual rate is a setting the direction can change.                                                                                                                             |
| Term and residual                          | Chosen on the quote, per proposal, printed on the PDF; the deal shows the accepted ones.                                                                                                                                      |
| Document signed at the CPCV stage          | Purchases: the CPCV. Leasing and renting: a Contrato de Leasing or Contrato de Renting PDF. The stage stays CPCV.                                                                                                             |
| Upfront money                              | Purchases: the sinal, as today. Leasing and renting: an optional Valor de Entrada that lowers the amount financed.                                                                                                            |
| Monthly payments                           | The fee and calculated totals live on the Contract; no record per payment.                                                                                                                                                    |
| End-of-term step (buy or return)           | Later, as its own design.                                                                                                                                                                                                     |
| Data                                       | Delete the sales data that does not follow the process (deals, quotes, the six fleet contracts priced with vehicles); keep vehicles, accounts and workshop history; then create a coherent demo set through the real process. |

Private (B2C) sales do not change: a private customer's leasing or renting is
paid in full to Lobauto by a bank or Mercedes-Benz Financial Services, so every
private deal stays a sale.

## Decisions I propose (to confirm in the review)

- **The modality is chosen on the quote**, next to the term, residual and
  entry, because the monthly fee depends on all four and the PDF prints them
  together. Acceptance copies them to the deal, as it already copies the
  accepted value. On a fleet deal the modality stops being typed on the deal.
- **A leased or rented vehicle stays with the customer's account and gets the
  new state `Em Contrato`** instead of `Vendido`, with a lookup to its
  Contract. The account is who has the vehicle, which the workshop, cases and
  entitlements need; the state and the Contract say Lobauto owns it.
- **The lessor money moves from the ServiceContract to the Contract**, as the
  user set on 2026-09-25 ("Contract holds all the payments, ServiceContract
  manages all the maintenance"). The two profitability reports and the vehicle
  formulas that read it move with it.

## The monthly fee

Kept in the setting `Condições de Locação` (custom metadata): annual rate,
starting at 6 %. Each new quote copies the rate when it is created, so a later
change of the setting never changes a proposal already made.

For a leasing or renting quote:

```
vehicles value   = quote total − maintenance plan lines
residual         = vehicles value × residual %
amount financed  = vehicles value − valor de entrada
depreciation     = (amount financed − residual) ÷ months
interest         = (amount financed + residual) ÷ 2 × annual rate ÷ 12
fee for vehicles = depreciation + interest
fee for upkeep   = maintenance plan lines ÷ months        (renting only)
monthly fee      = fee for vehicles + fee for upkeep
```

Example, 10 vans at 45,000 EUR after discount, 48 months, residual 30 %, no
entry, rate 6 %: depreciation (450,000 − 135,000) ÷ 48 = 6,562.50; interest
(450,000 + 135,000) ÷ 2 × 0.06 ÷ 12 = 1,462.50; 8,025.00 EUR a month. As
renting with Manutenção Integral 48 meses (5,800 × 10 = 58,000): plus 1,208.33,
9,233.33 EUR a month.

The interest line charges the rate on the average money Lobauto has tied up
over the term (it starts at the amount financed and ends at the residual).

## The fleet journey after this change

1. **Quote (Rascunho).** Models and quantities at catalogue price, discount in
   %, and now the **modality**. Leasing and renting also need the **term** and
   **residual %**, and may take a **Valor de Entrada**; the quote shows the
   monthly fee as it is built.
    - Renting must include a maintenance plan for every vehicle, and its term
      must equal the plan's (36, 48 or 60 months).
    - Leasing term: 12 to 72 months.
2. **Approval.** Leasing and renting always go to the direction (the customer's
   risk); purchases only above 5 % or 1.5 million, as today. The CEO step is
   unchanged. Approved → Apresentada, with the PDF.
3. **The PDF** prints, for leasing and renting, the term, monthly fee, entry,
   residual (leasing: the purchase option; renting: the vehicles return) and,
   for renting, that maintenance is included.
4. **Negociação** can only be entered with a quote Apresentada or Aceite.
5. **Acceptance.** Crédito needs the bank's letter (as today); Pronto
   pagamento, Leasing and Renting do not. Acceptance copies modality, term,
   residual, entry and monthly fee to the deal, sets Financiamento Aprovado for
   every financed modality, and builds one line per vehicle as today.
6. **Escolher Viaturas**, unchanged.
7. **CPCV stage.** The gate asks for the sinal only on purchases. The document
   generated is the CPCV for purchases and the Contrato de Leasing / Contrato de
   Renting for the others: parties, vehicles with plate and VIN, start
   (delivery), term, monthly fee, entry, residual or return, maintenance.
8. **Ganho.**
    - Purchase: vehicles `Vendido` to the customer, as today.
    - Leasing or renting: vehicles go to the customer's account as `Em Contrato`,
      with their estimated residual value, and a **Contract** is created and
      activated: customer, start at delivery, term, modality, monthly fee, entry,
      amount financed, residual, rate, acquisition cost (the vehicles' cost
      price), number of vehicles, and the deal. Each vehicle points to it.
    - Maintenance: a **ServiceContract only when a plan was sold** (renting
      always has one). One line per vehicle at the plan's price per vehicle
      after discount, plus an **Entitlement** per vehicle, as private plans
      already get. No plan, no ServiceContract. A contract the customer already
      has can still be chosen; the same rule decides what goes on it.

## Fixes that do not depend on the lessor model

- **CPCV date (gap 4).** When a deal goes back from CPCV to an earlier open
  stage, the CPCV date is cleared; the next entry dates and prints the new
  contract.
- **Revised proposal (gap 5).** A quote created on a deal that already has
  lines groups the copied lines: one line per model and discount, with the
  summed quantity.
- **Negociação (gap 3)** as in step 4 above. The deal shows the state of its
  current proposal (`Estado da Proposta`), which is what the gate checks and
  what the Proposta / Cotação path step shows.
- **Maintenance contract (gap 2)** as in step 8.

Paths: Proposta / Cotação, Negociação, CPCV and Ganho guidance and key fields
follow the journey above (the Ganho step stops asking for manual leasing and
entitlement work). The quote path gets the new fields on Rascunho.

## Components

- **Quote**: `Modalidade__c`, `PrazoMeses__c`, `ValorResidualPct__c`,
  `ValorDeEntrada__c`, `TaxaAnual__c` (copied from the setting), the plan total,
  and fee formulas (`MensalidadeViaturas__c`, `MensalidadeManutencao__c`,
  `Mensalidade__c`). Rules for the required fields per modality, the renting
  plan and term, and the leasing term range.
- **Setting**: custom metadata `Condicoes_de_Locacao` (annual rate).
- **Approval**: `Aprovacao_da_Cotacao` entry adds leasing and renting;
  `Apresentar_so_com_desconto_aprovado` and
  `Cotacao_Sem_Aprovacao_Fica_Apresentada` treat them as needing approval.
- **Acceptance**: `Aceite_financiado_exige_banco` only for Crédito;
  `Aprovar_Financiamento_ao_Aceitar_a_Cotacao` and `CotacaoAceite` copy the
  proposal's terms to the deal (`Mensalidade__c`, `ValorDeEntrada__c` new on
  Opportunity; `PrazoContratoMeses__c`, `ValorResidual__c`,
  `ModalidadeDeFinanciamento__c` existing).
- **Pipeline**: `Opportunity.EstadoDaProposta__c`, kept by the quote flows;
  rule for entering Negociação; flow clearing the CPCV date on the way back;
  grouping of copied quote lines.
- **CPCV stage**: `CPCV_completo` asks for the sinal only on purchases;
  `CpcvAutomatico` picks `Lobauto_CPCV` or the new `Lobauto_Contrato_Locacao`.
- **Ganho**: `Asset.EstadoDeStock__c` value `Em Contrato`;
  `Asset.ContratoDeLocacao__c` (lookup to Contract); `Entregar_Viaturas_em_Closed_Won`
  by modality; new Apex `ContratoDeLocacao`; `ContratoDeFrota` and
  `Cobrir_Viaturas_no_Contrato` price lines at the plan, create entitlements, and
  do nothing without a plan. Flows and Apex that treat `Vendido` as "no longer
  stock" also treat `Em Contrato` so.
- **Lessor money on Contract**: the lessor fields of ServiceContract move to
  Contract; `Rentabilidade_Frotas`, `Ranking_Frotas_Retorno`, the report type
  and the Asset formulas follow. ServiceContract keeps maintenance revenue and
  cost.
- **Access** through `Gestao_de_Frotas_B2B` and `B2BComercialQuotes` (read on
  Contract and the new fields; the fee fields are read-only for everyone).

## Data clean-up and demo data

Delete (with their quotes, deal lines and reservations released first):

| Fleet deals                                                                                                                                              | Why                                                                    |
| -------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| Transportes Silva 11 comerciais, Britas e Inertes, Transportes Ribeira Lima, SMAA do Ave, Distribuidora Alimentar, Farmácias 4 tractores, Torre de Palma | Open with a close date already passed                                  |
| Frescos do Minho "Contrato de frota com manutenção"                                                                                                      | Prospeção holding 18 sold vehicles                                     |
| Renovação Frota Longo Curso - 4 Actros                                                                                                                   | Open deal holding 2 sold trucks                                        |
| Beira 9 comerciais                                                                                                                                       | CPCV date and bank approval left from earlier passes; expired proposal |
| Aveiro Express 4 comerciais                                                                                                                              | Accepted value with a refused quote                                    |
| Cimentos do Tejo 17 and 13, Transportes Silva 15, Farmácias 14                                                                                           | Negociação with no accepted proposal                                   |
| All five won fleet deals                                                                                                                                 | No CPCV date, no proposal; Douro Norte 13 Arocs has no vehicles        |
| Douro Norte "Contrato de frota com manutenção" (Perdido)                                                                                                 | No loss reason                                                         |

| Private deals                                                                       | Why                           |
| ----------------------------------------------------------------------------------- | ----------------------------- |
| "Venda 2 carros", "Teste Compra Carro", "Mercedes S class novo"                     | Test records                  |
| Maria Santos GLC 300 e, Maria Santos Classe C 220 d                                 | Close date passed             |
| Ana Rodrigues Classe E, Ana Rodrigues CLA, Rui Carvalho Classe C 220 d (Negociação) | CPCV date while in Negociação |
| Pedro Oliveira Classe A 180 d, João Morais                                          | In CPCV with no car           |
| Maria Santos Classe C 300 e, João Ferreira GLE, Ana Rodrigues GLA (won)             | Won with no car               |

Also delete: the six fleet ServiceContracts (vehicle-priced) with their lines
and entitlements, and Rui Carvalho's two plan contracts (no won deal behind
them). Vehicles keep their owner and state; their contract link is cleared.

Keep: fleet deals Beira 7 Arocs, Frota Atlântico 17 tractores, Farmácias
semi-reboques, Aveiro Express semi-reboques frigoríficos, Transportes Silva
contrato de manutenção; private deals in Prospeção, Qualificação and Negociação
with future close dates and no CPCV date; all accounts, contacts, vehicles,
cases and work orders.

New demo set, made by running the real process (quotes, approvals, acceptance,
Escolher Viaturas, CPCV, Ganho) on existing customers and stock, so every record
is coherent by construction:

| Funnel  | Stage              | Scenario                                                                            |
| ------- | ------------------ | ----------------------------------------------------------------------------------- |
| Fleet   | Proposta / Cotação | Pronto pagamento, quote Apresentada                                                 |
| Fleet   | Proposta / Cotação | Leasing 48 months, quote Em Aprovação                                               |
| Fleet   | Negociação         | Crédito, accepted with the bank's letter, vehicles chosen                           |
| Fleet   | CPCV               | Leasing 60 months with entry, Contrato de Leasing generated                         |
| Fleet   | Ganho              | Renting 36 months with maintenance: Contract, ServiceContract, vehicles Em Contrato |
| Fleet   | Ganho              | Pronto pagamento with a plan: vehicles Vendido, ServiceContract at plan prices      |
| Fleet   | Ganho              | Crédito without a plan: vehicles Vendido, no ServiceContract                        |
| Fleet   | Perdido            | After a presented proposal, competitor recorded                                     |
| Private | CPCV               | New car with a plan, CPCV generated                                                 |
| Private | Ganho              | New car with a plan: car Vendido, plan contract and entitlement                     |

## Build order

1. The four fixes that do not need the lessor model (gaps 2–5), with tests.
2. The lessor model: quote fields and fee, approval, acceptance, CPCV stage
   document, Ganho by modality, Contract, money moved and reports rebuilt.
3. Data clean-up (rehearsed and rolled back first, then real, with counts
   before and after) and the demo set.

Each step: tests written first, all local tests in a validation, deploy, check
on the real pages, commit.

## Tests

- Fee: the worked example above for leasing and renting; entry lowers the fee;
  a later rate change does not change an existing quote.
- Quote rules: missing term or residual on leasing; renting without a plan for
  every vehicle or with a term different from the plan; leasing term outside
  12–72.
- Approval: a leasing quote at 0 % discount cannot be presented without
  approval; a Pronto pagamento quote within limits still can.
- Acceptance: Crédito without the bank letter refused; leasing accepted without
  it; the deal receives modality, term, residual, entry and fee.
- Negociação refused with no quote Apresentada or Aceite.
- CPCV date cleared when leaving CPCV backwards.
- New Quote on a deal with nine Sprinter lines gives one line of nine.
- CPCV stage: sinal not required on leasing; the leasing PDF is generated.
- Ganho: leasing → vehicles Em Contrato on the customer's account, Contract
  activated with the proposal's terms; purchase without plan → no
  ServiceContract; with plan → lines at plan price, one entitlement per vehicle.
- Existing journeys (B2C, fleet purchase) still reach Ganho.

## Out of scope

End of term (buy at residual or return as used stock), payment records per
month, factory orders and fleet-based maintenance pricing (separate designs,
built after this; renting's maintenance price will then come from the
maintenance calculation instead of the catalogue plan).
