# Fleet (B2B) Quote Process — Design

Date: 2026-09-30
Org: `LobautoOrg` · Branch: `paginas-lead`
Replaces the quote part of the Opportunity audit done on 2026-09-29, where the
quote was a non-synced copy of the deal lines. The user found that model
confusing and decided the business rules below.

## Business rules (decided by the user)

| Question                                 | Decision                                                                          |
| ---------------------------------------- | --------------------------------------------------------------------------------- |
| Where is the proposal built?             | On the quote: models, quantities, catalogue prices, discount                      |
| When are concrete vehicles allocated?    | After the customer accepts, before the CPCV; allocating reserves them             |
| Several proposals at the same time?      | No. One at a time: a new quote replaces the previous one (Recusada)               |
| How is a discount given?                 | As a % on the catalogue price: one volume % for the proposal, adjustable per line |
| Where does the proposal PDF live?        | In the standard Quote PDFs list, so Email PDF sends it                            |
| Does the deal value follow the proposal? | Yes: the presented quote's total becomes the deal's value                         |
| Path on the quote?                       | Yes, over the quote statuses, with guidance                                       |
| What happens when the director approves? | The quote becomes Apresentada at once; there is no Aprovada status (revision)     |
| Which email sends the PDF?               | Email PDF with the template Proposta de Frota, headed by the site navbar logo     |

Private (B2C) sales do not use quotes and keep their deal-level approval at
CPCV. The approval thresholds and approvers stay as they are today.

## The salesperson's journey

1. **Build (Rascunho).** At Proposta / Cotação, New Quote in the deal's
   Cotações list. Models and quantities are added with Add Products. The
   price is always the catalogue price. The discount is a %:
   `Quote.DescontoDeVolume__c` applies to every line (new lines inherit it)
   and each line's Discount can then be adjusted. When the proposal is ready,
   the Path's Mark Status as Complete presents it (step 3) if it is within
   the limits.
2. **Approval when needed (Em Aprovação → Apresentada / Não Aprovada).** If
   the quote's discount is above 5% or its total above 1.5 million, the
   salesperson uses Submit for Approval. Step 1 Direcção Comercial; step 2 CEO
   above 10% or 5 million. The quote is locked while it waits. The final
   approval makes it Apresentada directly (step 3); a rejection makes it Não
   Aprovada, to fix and submit again. Below the limits this step is skipped.
3. **Present (Apresentada).** By hand only within the limits; above them only
   through the approval. The Lobauto PDF is saved as a Quote PDF
   (QuoteDocument), sent to the customer with Email PDF and the Proposta de
   Frota email template. The deal's value becomes the quote's total while the
   deal has no lines. From Em Aprovação on, the quote's lines and volume
   discount are frozen; changes mean a new quote.
4. **Customer answer (deal in Negociação).**
    - Aceite: needs the bank's approval (letter in the quote's Files and
      Aprovação do banco recebida) unless the deal's Modalidade de
      Financiamento is Pronto pagamento; a blank modality counts as financed.
      The deal's lines are replaced by the
      quote's lines: one line per vehicle unit, a maintenance plan stays one
      line with its quantity. Each line keeps the catalogue price and the
      line's discount. The deal records the accepted value
      (`Opportunity.ValorAceite__c`) and the proposal's overall discount
      (`Opportunity.DescontoDeVolume__c`, printed on the CPCV). An accepted
      quote no longer changes by hand.
    - Recusada: the customer said no, or a new quote replaced this one.
5. **Allocate vehicles.** On the deal lines (Viatura). Existing flows reserve
   them because the deal is in Negociação.
6. **CPCV.** Additionally requires every vehicle line to have its vehicle and,
   on a fleet deal, the deal value to equal the accepted value.

A new quote on a deal marks every other quote of that deal Recusada, clears
Financiamento Aprovado (the bank must approve the new proposal) and clears the
accepted value. It is refused while another quote of the deal is Em Aprovação.

## Statuses

| API value    | Label        | Meaning                                         |
| ------------ | ------------ | ----------------------------------------------- |
| Draft        | Rascunho     | Being built                                     |
| In Review    | Em Aprovação | Waiting for the director (locked)               |
| Rejected     | Não Aprovada | Director said no; fix it and submit again       |
| Presented    | Apresentada  | Approved or within limits; PDF created, sent    |
| Accepted     | Aceite       | Customer said yes; the deal gets the lines      |
| Denied       | Recusada     | Customer said no, or replaced by a new quote    |
| Approved     | (inactive)   | Removed: the approval presents the quote itself |
| Needs Review | (inactive)   | Not used                                        |

The Path's Mark Status as Complete moves to the next status in this order, so
each step is made safe: from Rascunho it presents a quote within the limits
(flow `Cotacao_Sem_Aprovacao_Fica_Apresentada` turns the manual Em Aprovação
into Apresentada) and above them it asks for Submit for Approval; from Não
Aprovada it presents a quote brought back within the limits; from Aceite it
is refused, because Recusada would silently undo the customer's acceptance.

## Components

New:

- Approval process `Quote.Aprovacao_da_Cotacao` with field updates on Status
  (submit → In Review, approve → Presented, reject → Rejected, recall → Draft).
  The approval's field updates skip validation rules but do run the
  record-triggered flows, so an approved quote gets its PDF and sets the deal
  value like one presented by hand.
- Flow `Cotacao_Sem_Aprovacao_Fica_Apresentada` (before save): a quote moved
  to Em Aprovação by hand while within the limits becomes Apresentada.
- Email template `Proposta_de_Frota` (Classic custom HTML, public folder
  `Lobauto_Propostas`) and static resource `LobautoEmailLogo`, the navbar
  lockup on the navbar gradient, served publicly by the site at
  `/sfsites/c/resource/LobautoEmailLogo`. The total merges as
  `{!Quote.TotalPrice}`: `{!Quote.GrandTotal}` renders blank in Classic
  templates.
- Field `Quote.DescontoDeVolume__c` (percent), field `Opportunity.ValorAceite__c`
  (currency, read-only for salespeople).
- Apex `CotacaoAceite` (invocable): replaces the deal lines with the accepted
  quote's lines and records the accepted value and discount. Flow
  `Passar_a_Cotacao_Aceite_ao_Negocio` calls it when a quote becomes Accepted.
- Flow `Nova_Cotacao_Substitui_a_Anterior` (quote created).
- Flow `Valor_do_Negocio_Segue_a_Proposta` (quote Presented, deal without lines).
- Flows `Aplicar_Desconto_de_Volume` (quote volume % changed → lines) and
  `Linha_Herda_o_Desconto_de_Volume` (new line inherits the quote's %).
- Flow `Linha_de_Cotacao_Congelada` (before delete of a line of a frozen quote).
- Validation rules: `Quote.Cotacao_congelada` (volume % after submission),
  `QuoteLineItem.Linha_congelada` (line changes after submission),
  catalogue price on quote lines (by permission or rule, see below).
- Quote Lightning page with a Path (`PathAssistant` on Quote.Status).

Changed:

- `LobautoQuotePdfGenerator` saves a `QuoteDocument` instead of a File.
- `Quote.Apresentar_so_com_desconto_aprovado` uses the quote's own discount,
  total and approval.
- `CPCV_completo` and `FaltaParaCPCV__c`: every vehicle line allocated; fleet
  deal equals the accepted value.
- `Submeter_Aprovacao_do_Desconto` and `Desconto_carece_de_aprovacao`: private
  sales only.
- `QuoteStatus` labels and Needs Review inactive.
- Layouts: quote (lists: lines, Quote PDFs, Files, activity; Submit for
  Approval back; no Notes & Attachments); fleet deal (no Notes & Attachments,
  Products list without Add/Edit Products).
- Fleet Path guidance (Proposta / Cotação, Negociação, CPCV) and key fields.
- `B2BComercialQuotes`: QuoteLineItem.Discount editable again; catalogue
  prices enforced (remove Edit Product Sale Price if it covers quote lines,
  otherwise a rule `ListPrice = UnitPrice` on QuoteLineItem).

Removed: rule `Quote.Cotacao_igual_ao_negocio`, flow
`Reabrir_Financiamento_ao_Subir_Valor`.

Kept from 2026-09-29: no sync, the Cotações list on the fleet deal, quotes only
on fleet deals in Proposta / Cotação or Negociação, 30-day validity, Financiamento
Aprovado read-only for the fleet salesperson.

## Tests

`PercursoComercialB2BTest` follows the real path (quote, approval, acceptance,
vehicles, CPCV, Ganho) and adds: one line per vehicle on acceptance (plans stay
one line), volume discount on all lines, frozen lines, a new quote replacing the
previous one, deal value following the presented quote, the CPCV guard, and
approval before presenting. After first use it also covers: the approval
presenting the quote (PDF and deal value), Mark Status as Complete presenting a
quote within the limits and refusing one above them, no acceptance without the
bank unless Pronto pagamento, an accepted quote not becoming Recusada by hand,
and the email template (subject, logo, total). `LobautoQuotePdfGeneratorTest` checks the Quote PDF.
`CotacaoAceiteTest` covers the Apex. The private-sale journey
(`PercursoComercialB2CTest`) must still pass unchanged. All local tests run in a
validation before the deploy.

## Data

Existing deals keep their lines; the 6 quotes keep their status. A quote accepted
after this change rebuilds its deal's lines, so the vehicles of that deal are
allocated again.

## Build order

1. New fields, the quote statuses and the permission changes, deployed on their
   own (no Apex); then wait until the Comercial B2B permission set group has
   recalculated, because tests that run as the salesperson need the new access.
2. Everything else in one package, validated with all local tests, then
   quick-deployed.
3. The replaced flow is deactivated and deleted through the Tooling API (the
   Metadata API refuses to delete flows in this org); the replaced rule goes in
   a destructive change. Then retrieve, compare with the repo, and commit.

## Revision after first use (2026-09-30)

The user tried the process on quote 00000013 (Aveiro Express) and found:

- **A quote was accepted without the bank.** The rule skipped a blank
  Modalidade de Financiamento as if it were cash. Now only Pronto pagamento
  waives the bank (`Quote.Aceite_financiado_exige_banco`), and the fleet
  Path's Proposta / Cotação step shows the modality as a key field.
- **Mark Status as Complete on Aprovada "asked for approval again".** The next
  status in the list was Não Aprovada, which only the approval may set. The
  user chose to drop Aprovada: the approval now presents the quote itself.
  The same button was made safe on Rascunho (within limits it presents) and on
  Aceite (refused, instead of turning an accepted proposal into Recusada; the
  replacement flow now clears the deal's accepted value before it refuses the
  older quotes, which is what `Quote.Cotacao_nao_recua` checks).
- **An email to send the PDF**, with the website's navbar logo: the
  Proposta de Frota template described under Components.
- **Accepting 00000012 on Beira failed** with "O valor do sinal não pode ser
  superior ao valor total do negócio". `CotacaoAceite` deleted the old deal
  lines before inserting the new ones, so for a moment the deal was worth 0,
  below its €10,000 deposit, and `Opportunity.Sinal_nao_superior_ao_valor`
  refused the delete. The new lines now go in first. A proposal worth less
  than the deposit is refused up front with a clear message
  (`Quote.Proposta_aceite_cobre_o_sinal`).

Quote 00000013 itself was set to Recusada on 30 September, minutes before
`Quote.Cotacao_nao_recua` would have refused that; its deal keeps its five
lines and its accepted value.

## Vehicles, stock and the contract (2026-10-01)

Approved by the user after the review of how deals, quotes and vehicles work
together:

- **Escolher Viaturas** (button on the fleet deal, flow `Escolher_Viaturas`,
  Apex `EscolherViaturas`): fills every vehicle line without a vehicle with a
  free vehicle in stock of the line's model, oldest manufacture date first, and
  reports what has no stock. Free means `Em Stock` and on no open deal.
- **A revised proposal keeps the chosen vehicles** (`CotacaoAceite`): when an
  accepted quote rebuilds the lines, each vehicle already chosen moves to a new
  line of the same model and is reserved again; the ones whose model left the
  proposal go back to stock.
- **Stock on the quote lines**: `Product2.ViaturasEmStock__c`, kept by the flow
  `Contar_Stock_do_Modelo` (Apex `StockDoModelo`) whenever a vehicle changes
  stock state or model; the quote lines show `Em Stock` and `A Encomendar`.
  Vehicles already reserved for the same deal are not counted (a formula cannot
  know which deal is reading it); they move to the new lines on acceptance.
- **The fleet contract is created at Ganho** (flow
  `Criar_Contrato_de_Frota_em_Ganho`, Apex `ContratoDeFrota`) when the
  salesperson chose none: starts at delivery (or the CPCV date), lasts the plan
  sold, else the deal's contract term, else 36 months; its fleet type comes from
  the vehicles. It covers each vehicle itself, because
  `Cobrir_Viaturas_no_Contrato` does not run again in the same save. The rule
  `Contrato_de_servico_obrigatorio` is deleted.

Apex called from a flow reads and writes with the running user's field access
in this org, so these classes read `WITH SYSTEM_MODE` where the salesperson
cannot see a field (such as the line's plan flag).

## No quote sync, again (2026-10-01)

Sync Quote had come back on the quote page's actions, and two deals were
synced: Aveiro Express (quote 00000013, since 30 September) and Renovação Frota
Longo Curso - 4 Actros (quote 00000014, a test that removed two Actros from the
deal and lowered it from 448,850 EUR to 242,200 EUR). What sync does here:

- it keeps only the deal lines a quote line was copied from; it deletes every
  other deal line (freeing its reserved vehicle) and adds lines without a
  vehicle, so syncing an accepted quote undoes the one-line-per-vehicle deal;
- a deal synced to a presented or refused quote cannot change its lines: the
  sync copies each new deal line to the quote, `Linha_congelada` refuses it,
  and so the next acceptance fails (seen in a rolled-back rehearsal on Aveiro).

The user stopped both syncs from the quotes (no line or value changed) and
`SyncQuote` was removed from `Cotacao_de_Frota`'s actions. The quote layout
already excludes it, and this is the org's only quote page.
