# Catálogo — product grid for the LOBAUTO app

Date: 2026-09-24
Status: design approved in conversation, awaiting spec review

## Goal

Give LOBAUTO staff a faster way to browse the product catalogue than the
standard Produtos list view: a grid of product tiles with filters on the left
and a detail panel on the right, modelled on the "Product Explorer" page of the
E-Bikes Trailhead sample app.

Success means a salesperson can open one tab, narrow 47+ products down by
family, price and vehicle characteristics in a few clicks, and read a
product's key data without leaving the page.

## Decisions taken with the user

| Question                      | Decision                                                                                                                                                |
| ----------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Where does the grid live?     | A new **Catálogo** tab in the LOBAUTO Lightning app, placed right after the standard Produtos tab. The standard Produtos tab is left untouched.         |
| Design language               | Standard **SLDS 2** (Lightning base components, SLDS utility classes). Not the Mercedes black/silver brand, which belongs to the Experience Cloud site. |
| Which price is "value"?       | The product's price in the **Standard Price Book**. It is the only price every product has.                                                             |
| What does clicking a tile do? | Selects it and shows a **detail panel** on the right, with an "Abrir registo" button to open the record.                                                |
| Filters                       | Search, Família, Preço, plus the vehicle filters Tipo de viatura, Série / Modelo, Segmento, Combustível, Transmissão, Potência and Ano.                 |
| Architecture                  | One parent component with three child components; the data is loaded once and filtered in the browser. No Lightning Message Service, no dynamic SOQL.   |

## What the org holds today

Checked in `LobautoOrg` on 2026-09-24:

- 47 active Product2 records: 10 Mercedes-Benz Cars, 10 Mercedes-Benz Vans,
  10 Mercedes-Benz Trucks, 14 Peças e Serviços, 3 Planos de Manutenção.
- Every product has an active Standard Price Book entry (6,50 € to 170 250 €).
  `PrecoPVPFabrica__c` is filled only on the 30 vehicles.
- No product has `ImagemURL__c` or `DisplayUrl` filled in.
- Vehicle attributes: 16 distinct `SerieModeloMercedes__c` values, 4
  `Segmento__c` (cars only), 4 `Combustivel__c`, 2 `Transmissao__c`, 2
  `AnoDoModelo__c`.
- Parts and plans sit on the `Ligeiro` record type, so the record type alone
  does not tell a car from a brake kit. **`Family` is the classifier**: the
  three `Mercedes-Benz …` families are vehicles, everything else is not.

## Layout

```
┌ Filtros ───────┐ ┌ 47 produtos        [Ver lista] ┐ ┌ Detalhe ────────────┐
│ Pesquisar…     │ │ ┌────┐ ┌────┐ ┌────┐          │ │ [imagem / ícone]    │
│ ☐ Família      │ │ │tile│ │tile│ │tile│          │ │ GLC 300 e 4MATIC    │
│ Preço min–max  │ │ └────┘ └────┘ └────┘          │ │ 68 500,00 €         │
│ ─ Viaturas ─   │ │ ┌────┐ ┌────┐ ┌────┐          │ │ Família, Série, …   │
│ ☐ Tipo viatura │ │ │tile│ │tile│ │tile│          │ │                     │
│ Série ▾        │ │ └────┘ └────┘ └────┘          │ │ [Abrir registo]     │
│ ☐ Segmento …   │ │ ‹ Anterior  Página 1/4  Seg. ›│ │                     │
│ [Limpar]       │ └────────────────────────────────┘ └─────────────────────┘
```

- A `lightning-layout` with three items: filters (3 of 12 columns), grid (6 of
  12), detail (3 of 12). On narrow screens the three columns stack.
- The grid shows **12 tiles per page** with "Anterior / Seguinte" buttons and
  a "Página N de M" label. Changing any filter returns to page 1.
- "Ver lista" navigates to the standard Product2 list view.
- All labels are in Portuguese (pt-PT). Prices are formatted as EUR.

## Components

### `LobautoProductExplorerController` (Apex)

`public with sharing`. One method:

`@AuraEnabled(cacheable=true) public static List<ProductDTO> getProducts()`

- One SOQL query: active Product2 records, ordered by Family then Name,
  `LIMIT 2000`, with a subquery for the product's active Standard Price Book
  entry.
- The query runs `WITH USER_MODE` and selects **only fields the Vendas Base
  permission set can read**. A spike in `LobautoOrg` (2026-09-24) showed that,
  running as the B2C salesperson, selecting a field she cannot read
  (`DisplayUrl`, `Description`) makes the whole query fail with "No such
  column". `stripInaccessible` cannot help because the query never returns. The
  Apex test that runs as the B2C salesperson is the guard against a future
  field breaking the page.
- Returns a flat `ProductDTO` per product:

| DTO field                                         | Source                                                                |
| ------------------------------------------------- | --------------------------------------------------------------------- |
| `id`, `name`, `productCode`, `family`             | `Id`, `Name`, `ProductCode`, `Family`                                 |
| `imageUrl`                                        | `ImagemURL__c` (`DisplayUrl` is not used: salespeople cannot read it) |
| `price`                                           | Standard Price Book `UnitPrice`; `null` when there is none            |
| `isVehicle`                                       | `true` when `Family` is one of the three `Mercedes-Benz …` families   |
| `tipoDeViatura`                                   | `RecordType.Name`, **only for vehicles** (null otherwise)             |
| `serie`, `segmento`, `combustivel`, `transmissao` | the matching custom fields                                            |
| `potenciaCv`, `anoModelo`                         | `PotenciaCv__c`, `AnoDoModelo__c` (year as Integer)                   |

The class has one job: it loads the catalogue. It does not filter.

### `lobautoProductExplorer` (parent LWC, exposed on `lightning__AppPage`)

- Loads the products with `@wire(getProducts)`.
- Holds the current filter state, the current page and the selected product.
- Builds the filter options from the loaded products (distinct, sorted
  values), so the filter never offers a value that matches nothing.
- Renders the three columns, the tile grid and the pager.
- Contains a helper file, `productFilters.js`, exporting one plain function
  `filterProducts(products, filters)`. All the filtering rules live there, so
  they can be read and unit-tested on their own.

### `lobautoProductFilter` (child LWC)

A `lightning-card` titled "Filtros":

- **Pesquisar** — `lightning-input type="search"`, matches name or product
  code, case-insensitive.
- **Família** — `lightning-checkbox-group`.
- **Preço (€)** — two `lightning-input type="number"` fields, Mín and Máx.
- A "Características da viatura" section:
    - **Tipo de viatura** — checkbox group (Ligeiro / Comercial Ligeiro /
      Comercial Pesado).
    - **Série / Modelo** — `lightning-combobox`, "Todas" plus the series (16 is
      too many for checkboxes).
    - **Segmento**, **Combustível**, **Transmissão**, **Ano** — checkbox groups.
    - **Potência (cv)** — Mín / Máx number fields.
- A **Limpar** button that resets every filter.

It receives `options` and `value` from the parent and emits a `filterchange`
event carrying the complete new filter state on every change. It holds no data
of its own.

### `lobautoProductTile` (child LWC)

- Shows the image when `imageUrl` is set, otherwise a neutral placeholder with
  the SLDS `standard:product` icon. No image is stored in the org.
- Name, product code, a `lightning-badge` with the family, and the price as
  EUR (or "Sem preço").
- Clicking it emits `productselect` with the product id. The selected tile
  gets a highlighted border.

### `lobautoProductDetail` (child LWC)

- A `lightning-card`. Empty state: "Seleciona um produto para ver os
  detalhes."
- For the selected product: image or placeholder, name, price, and a
  `lightning-record-view-form` with `lightning-output-field`s. It needs no
  extra Apex, and it respects field-level security.
    - Vehicles: Família, Código, Série / Modelo, Segmento, Carroçaria,
      Combustível, Transmissão, Tração, Potência, Ano, Lugares, Portas,
      Consumo, Emissões CO2, Garantia.
    - Parts and plans: Família, Código, Descrição, Duração do plano.
- An **Abrir registo** button that navigates to the record page.

## Filter rules

- Several ticks **inside one group** match any of them (OR). **Different
  groups** must all match (AND). An empty group does not restrict anything.
- Price and power limits are inclusive. A product with no price is excluded
  whenever a price limit is set; the same applies to power.
- Setting any vehicle filter hides parts and plans, because they have no
  vehicle values. This is intended.
- The selected product stays in the detail panel until another tile is
  clicked, even if a later filter hides its tile.

## Metadata and access

- New FlexiPage `Lobauto_Catalogo` (App Page, one region) holding
  `lobautoProductExplorer`.
- New custom tab `Lobauto_Catalogo`, label **Catálogo**, pointing at that page.
- `LOBAUTO.app-meta.xml`: add the tab right after `standard-Product2`.
- Permission set **Vendas Base** (already gives both salespeople the Produtos
  tab and Product2 read): tab visibility for Catálogo, Apex class access to
  `LobautoProductExplorerController`, and read access to `Product2.Description`
  so the detail panel can show it for parts and plans. No profile changes,
  following the project's minimum-access model. Salespeople hold Vendas Base
  through the Comercial B2B / Comercial B2C permission set groups.
- Everyone who has the tab sees all five families, matching the standard
  Produtos tab today.

## Error and edge cases

- While loading: `lightning-spinner`.
- If the Apex call fails: an error message inside the grid card.
- If no product matches: "Nenhum produto corresponde aos filtros." with a
  Limpar button.
- If a product has no Standard Price Book entry: the tile shows "Sem preço".

## Testing and verification

- **Apex**: `LobautoProductExplorerControllerTest` — maps the standard price
  and the vehicle fields, marks vehicles vs parts correctly, excludes inactive
  products, and returns `null` price for a product with no price entry.
- **Jest**: `filterProducts` (each filter, the OR/AND rules, the price edge
  cases), the filter component emitting `filterchange`, and the tile emitting
  `productselect`.
- `npx prettier --check` and `npx eslint` on every new file.
- Deploy to `LobautoOrg`, open the Catálogo tab as a real user, and check the
  filters, pager and detail panel on the live page before calling it done.

## Out of scope

- Sorting (a Nome / Preço ↑ / Preço ↓ dropdown could be added later).
- Comparing products, editing products from the grid, uploading images.
- Changing the standard Produtos tab or the Experience Cloud site catalogue.
- Server-side filtering and paging; these can wait until the catalogue
  approaches the 2 000-row query limit.
