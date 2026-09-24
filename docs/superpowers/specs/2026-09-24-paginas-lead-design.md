# Lead pages — a useful right column

Date: 2026-09-24
Status: design approved in conversation, awaiting spec review

## Goal

Both Lead record pages in the LOBAUTO app look empty: every field sits in the
Details tab of the main column, and the right column holds only a "Related"
tab. Rebalance both pages so the right column carries the cards a salesperson
uses while working a lead: possible duplicates, what the customer wants, the
deal's key numbers and the activity timeline.

Success means a salesperson opening a lead sees, without scrolling or changing
tabs, whether the person already exists, the model they want with the cars we
have of it (B2C) or the size and shape of the fleet (B2B), and can log a call
or book a test drive from the same screen.

## Decisions taken with the user

| Question                    | Decision                                                                                                                                                                          |
| --------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Starting point              | The suggestions the user pasted, with the corrections below. Field names are the real, current API names.                                                                         |
| Model of interest and stock | **One custom card** with the model's photo and the cars in stock of that model (instead of the standard Related Record card plus a separate stock card).                          |
| Related lists               | Move to a **"Relacionados" tab in the main column**, next to Detalhes and Chatter (instead of the bottom of the right column, below the activity timeline).                       |
| Campaign History card       | **Not added.** Lead has no `CampaignId`, no lead is a campaign member and the web form sets no campaign, so the card would be empty on every lead. `LeadSource` is already shown. |
| Trade-in card               | Shows the **"Tem Viatura de Retoma" checkbox itself**, plus the plate only when it is ticked. The checkbox is not on the page today.                                              |
| Optional extras             | **Both**: Rating in the highlights panel, and a **"Marcar test drive" button** on the B2C lead.                                                                                   |
| Design language             | Standard Lightning / SLDS 2, like the Catálogo tab.                                                                                                                               |

## What the org holds today

Checked in `LobautoOrg` on 2026-09-24:

- **The org is newer than the repo.** The live B2C page (`Lead_Record_Page`)
  uses Dynamic Forms; the repo still has the older layout-based version. The
  live B2B page (`Lead_Record_Page1`) differs from both the last commit and the
  user's staged copy, and uses a field that is not in the repo at all
  (`Lead.InformacoesGeradIA__c`, rich text, "Informações Gerada IA"). All work
  starts from the org versions.
- **Page assignment:** `Lead_Record_Page` for record type Particular B2C
  (Comercial B2C Lobauto and Admin), `Lead_Record_Page1` for Empresa B2B
  (Comercial B2B Lobauto and Admin). Both use
  `flexipage:recordHomeWithSubheaderTemplateDesktop` (header, subheader, main,
  sidebar).
- **Dynamic Forms places each field only once per page**, so a "card" in the
  right column is a field section moved out of Details, not a copy.
- **Highlights panel:** the Lead object uses the system default compact layout.
  The custom compact layouts `Particular_B2C` and `Empresa_B2B` exist but are
  not assigned to their record types, so they have never been shown.
- **Path (B2C):** the step "Test Drive Agendado" has `DataTestDrive__c` as its
  key field, so the date can always be entered from the path.
- **No validation rules on Lead** (org and repo).
- **Stock:** 112 Assets have `EstadoDeStock__c = 'Em Stock'`, all with a price,
  plate and location, most with a colour. Car models have 9–10 each; vans and
  trucks 1–3. An Asset's catalogue model is `Asset.Product2Id` (`Modelo__c` is
  plain text). All stock belongs to one Account of type Other, which the
  sharing rule "Stock da Lobauto visível aos dois" shares read-only with both
  salespeople; Asset sharing is controlled by the parent Account.
- **Access:** Vendas Base already gives both salespeople read on Asset and on
  every Asset field the stock card shows, and on the Product2 fields it shows.
  **Neither salesperson has "Run Flows".**
- **Existing test-drive automation:** when a lead converts,
  `Herdar_Dados_da_Lead_Convertida` copies `DataTestDrive__c` to the new
  Opportunity. `Agendar_Test_Drive_no_Calendario` (Opportunity, after save)
  then looks for an Event with `WhatId` = the opportunity and
  `Subject = 'Test Drive'`: it moves that event's date, or creates an all-day
  "Test Drive" event if there is none.

## Layout

### B2C page (`Lead_Record_Page`)

```
[Highlights: Nome · Estado · Rating · Modelo de interesse · Prazo de decisão · Telefone]
[Actions: Editar · Marcar test drive · Converter · …]
[Path — unchanged]
┌ Tabs: Detalhes | Relacionados | Chatter ┐  ┌ Right column ──────────────────────┐
│ Identificação  (unchanged)              │  │ Possíveis duplicados               │
│ Contacto       (unchanged)              │  │ Modelo de interesse (custom card)  │
│ Interesse: Interesse comercial,         │  │ Orçamento e financiamento          │
│            Modelo de interesse          │  │ Retoma                             │
│ Origem e Notas (unchanged)              │  │ Test drive (only when date filled) │
│                                         │  │ Actividade                         │
└─────────────────────────────────────────┘  └────────────────────────────────────┘
```

Right column, top to bottom:

1. **Possíveis duplicados** — `runtime_sales_merge:mergeCandidatesPreviewCard`,
   moved out of the Related tab.
2. **Modelo de interesse** — the new `lobautoLeadModelStock` card (below).
3. **Orçamento e financiamento** — field section with `OrcamentoEstimado__c`,
   `ModalidadeDeFinanciamento__c`, `PrazoDeDecisao__c` (moved from Interesse).
4. **Retoma** — field section with `Retoma__c`, and `MatriculaRetoma__c`
   visible only when `Retoma__c` is ticked.
5. **Test drive** — field section with `DataTestDrive__c` (moved from
   Interesse), visible only when the date is filled.
6. **Actividade** — `runtime_sales_activities:activityPanel`, moved out of the
   main tabs.

Main column: the tabset keeps Detalhes (active) and Chatter, loses the
Activity tab and gains **Relacionados** (`force:relatedListContainer`, moved
from the right column). Details keeps Identificação, Contacto and Origem e
Notas unchanged; Interesse keeps only `InteresseComercial__c` and
`ModeloDeInteresse__c`.

### B2B page (`Lead_Record_Page1`)

```
[Highlights: Nome · Empresa · Estado · Rating · Dimensão da frota · Tipo de frota]
[Path — unchanged]
┌ Tabs: Detalhes | Relacionados | Chatter ┐  ┌ Right column ──────────────────────┐
│ Interlocutor   (unchanged)              │  │ Possíveis duplicados               │
│ Negócio: Tipo de registo, Estado,       │  │ Empresa                            │
│   Proprietário | Interesse comercial,   │  │ Frota                              │
│   Orçamento, Prazo de decisão           │  │ Actividade                         │
│ Morada e Origem (unchanged)             │  │                                    │
└─────────────────────────────────────────┘  └────────────────────────────────────┘
```

Right column, top to bottom:

1. **Possíveis duplicados** — moved out of the Related tab.
2. **Empresa** — `Company`, `Industry`, `NumberOfEmployees`, `AnnualRevenue`,
   `Website` (moved from the main Empresa section).
3. **Frota** — `TipoDeFrotaPretendido__c`, `DimensaoDaFrota__c`,
   `PrazoPretendidoMeses__c`, `OperadorActual__c`, `CentroLogistico__c`
   (moved from Frota Pretendida and Operação Actual).
4. **Actividade** — moved out of the main tabs.

Main column: same tab changes as B2C. Details becomes Interlocutor
(unchanged), a new **Negócio** section (`RecordTypeId`, `Status`, `OwnerId` |
`InteresseComercial__c`, `OrcamentoEstimado__c`, `PrazoDeDecisao__c`) and
Morada e Origem (unchanged).

Right-column sections use one column; field behaviour (required / read-only)
stays exactly as it is today.

## Components

### `lobautoLeadModelStock` (LWC, B2C lead page)

A `lightning-card` titled "Modelo de interesse".

- Reads the lead's `ModeloDeInteresse__c` with `getRecord`, so the card follows
  the model as soon as the salesperson changes it and saves.
- Passes the model Id to Apex and shows:
    - the model's **photo** (`ImagemURL__c`; the `standard:product` icon when
      there is no photo or it fails to load), its **name** as a link to the
      product record, and one line with série · combustível · potência;
    - **"N viaturas em stock"** and one row per car: plate, condição, colour,
      km, stand and price, each row opening the Asset record;
    - the first 5 rows, with a **"Mostrar todas (N)"** button when there are
      more.
- Messages: "Este lead ainda não tem modelo de interesse." when the field is
  empty; "Sem viaturas deste modelo em stock." when the list is empty; an
  error message if the call fails.

### `LobautoModelStockController` (Apex)

`public with sharing`. One method:

`@AuraEnabled(cacheable=true) public static ModelStock getModelStock(Id modelId)`

- Reads the model (`Name`, `ImagemURL__c`, `SerieModeloMercedes__c`,
  `Combustivel__c`, `PotenciaCv__c`) and the cars where
  `Product2Id = :modelId AND EstadoDeStock__c = 'Em Stock'` (`Name`,
  `Matricula__c`, `Condicao__c`, `CorExterior__c`, `Quilometragem__c`,
  `LocalizacaoStand__c`, `Price`), ordered by condição then price,
  `LIMIT 50`.
- Both queries run `WITH USER_MODE` and select only fields the B2C
  salesperson can read (a field she cannot read makes the query fail — the
  lesson from the Catálogo).
- Returns a flat DTO: the model's fields plus a list of cars.

### "Marcar test drive" (screen flow + quick action, B2C)

Screen flow `Marcar_Test_Drive`, started from the quick action
`Lead.Marcar_Test_Drive` ("Marcar test drive"), placed right after Editar in
the B2C page layout's actions.

1. Reads the lead (status, model) and shows the model name.
2. Asks for **date and time** (required, must be in the future) and **local**
   (optional, free text).
3. Looks for this lead's existing "Test Drive" event
   (`WhoId` = lead, `Subject = 'Test Drive'`). If there is one it is moved to
   the new time (rescheduling); otherwise a new **one-hour** event is created:
   `Subject = 'Test Drive'`, `WhoId` = the lead, owned by the salesperson who
   runs the flow, with the model's name in the description.
4. Sets `DataTestDrive__c` to the chosen date and, **only** when the status is
   "Open - Not Contacted", "Working - Contacted" or "Qualificado", moves it to
   "Test Drive Agendado". It never moves a lead backwards.
5. Shows "Test drive marcado para …". Any error ends on a screen with the
   message instead of a generic failure.

The subject is exactly "Test Drive" on purpose: it is the name the Opportunity
flow looks for after conversion.

Known edge: the flow takes the date part of the chosen time in GMT. Lisbon is
at most one hour ahead, so only a test drive booked between 00:00 and 01:00
would get the previous day in `DataTestDrive__c` — not a real case for
showroom hours.

### Highlights panel

- `Particular_B2C` compact layout: `Name`, `Status`, **`Rating`**,
  `ModeloDeInteresse__c`, `PrazoDeDecisao__c`, `Phone`.
- `Empresa_B2B` compact layout: `Name`, `Company`, `Status`, **`Rating`**,
  `DimensaoDaFrota__c`, `TipoDeFrotaPretendido__c`.
- Each is **assigned to its record type**, which also switches the highlights
  from the system default to these layouts.

## Interaction with existing automation

After conversion a lead with a booked test drive must end with **exactly one**
"Test Drive" event and no error. The lead's event moves to the new person
contact and opportunity during conversion, and the Opportunity flow then finds
it by subject. An Apex test proves this. If it shows a duplicate or an error
(for example the Opportunity flow changing the date of a timed event), the
Opportunity flow gets the smallest change that fixes it, decided from what the
test shows.

## Metadata and access

- FlexiPages `Lead_Record_Page` and `Lead_Record_Page1`: the org versions plus
  the changes above.
- New: LWC `lobautoLeadModelStock`; Apex `LobautoModelStockController` and its
  test; Flow `Marcar_Test_Drive`; QuickAction `Lead.Marcar_Test_Drive`.
- Layout `Lead-Lead Particular B2C`: the action added.
- Compact layouts `Particular_B2C`, `Empresa_B2B`: Rating added. Record types
  `Lead.Particular_B2C`, `Lead.Empresa_B2B`: compact layout assigned.
- `Lead.InformacoesGeradIA__c`: retrieved into the repo, so the pages' source
  is complete.
- Permission set **Particulares B2C** (B2C only): Apex class access to
  `LobautoModelStockController` and flow access to `Marcar_Test_Drive`. The
  flow requires that explicit access ("override default behaviour"), so
  nobody needs the broad "Run Flows" permission. No profile changes.

## Source of truth and safe deployment

- Every changed file starts from the **org version**, compared before editing.
  Where the repo copy is older, the org version replaces it. Where the repo
  holds changes the org lacks (permission sets), only this work's lines are
  added and the deploy is built from the org copy plus those lines, as for the
  Catálogo.
- The user's staged copies of the B2B page and the two compact layouts are
  older than, or equal to, the org. The commit carries the org version plus
  these changes, and those files are taken out of the user's staged set so
  they do not undo it. All other staged work is left exactly as it is.
- Work happens on a new branch, `paginas-lead`, from `catalogo-produtos`.

## Error and edge cases

- Lead without a model: message in the card, no Apex call.
- Model with no stock, or only reserved/sold cars: "Sem viaturas deste modelo
  em stock."
- Photo missing or broken: product icon.
- Test drive booked twice: the same event is moved, not duplicated.
- Lead already at "Test Drive Agendado" or closed: the date and event change,
  the status does not.

## Testing and verification

- **Apex** `LobautoModelStockControllerTest`: returns only "Em Stock" cars of
  the given model (reserved, sold and other models excluded), the model's
  fields, an empty list when there is no stock; runs as a B2C salesperson
  created in the test (profile, role and permission set group), so field
  access and the stock sharing rule are both exercised.
- **Apex** conversion test: a lead with a timed "Test Drive" event and
  `DataTestDrive__c` converts with no error and ends with exactly one "Test
  Drive" event.
- **Jest** for the card: no model, cars listed, more than 5 cars, no stock,
  broken photo, error, clicking a row.
- `npx prettier --check`, `npx eslint`, SLDS linter on the new component.
- Deploy to `LobautoOrg`, then open both pages as the matching salesperson:
  cards in the right column, conditional cards appearing and disappearing, the
  test-drive button run end to end (event created, date and status set), and
  the throwaway test lead deleted afterwards.

## Out of scope

- Campaign History card (no campaign data yet).
- Stock card on the B2B page (B2B leads have no model of interest).
- Einstein Lead Scoring.
- Changes to the Opportunity pages or flows, except the smallest fix the
  conversion test may require.
