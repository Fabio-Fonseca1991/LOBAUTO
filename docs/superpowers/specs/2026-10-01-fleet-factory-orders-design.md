# Fleet Factory Orders — Design

Date: 2026-10-01
Org: `LobautoOrg` · Branch: `paginas-lead`
Builds on: `2026-09-30-fleet-quote-process-design.md` (quotes, acceptance,
vehicle choice, stock on quote lines).

## What the user decided

| Question                               | Decision                                                                    |
| -------------------------------------- | --------------------------------------------------------------------------- |
| When the proposal has too little stock | Order the missing vehicles from Mercedes-Benz (a factory order)             |
| How ordered vehicles appear            | Each one is a vehicle (Asset) `Em Trânsito`, already reserved for the deal  |
| When the order is made                 | Automatically when the customer accepts the quote, only for what is missing |

## Proposed decisions (to confirm)

1. **Acceptance also picks the stock vehicles**, with the same rule as the
   Escolher Viaturas button (free vehicles of the model, oldest manufacture
   first). Otherwise another deal could take the stock between acceptance and
   the salesperson's click, and that shortfall would never be ordered. After
   acceptance every vehicle line has a vehicle: from stock or on order. The
   button stays for swaps and for older deals.
2. **The order is a standard Salesforce Order**: supplier account
   `Mercedes-Benz Portugal` (a new business account), linked to the deal, one
   order product per model with the missing quantity at the model's cost price
   (`Product2.PrecoDeCusto__c`, filled for every vehicle). It is placed when the
   customer accepts, so it is created already `Encomendada`; purchasing fills
   `Data Prevista de Chegada` when Mercedes-Benz confirms, and marks it
   `Recebida` when the vehicles arrive. No intermediate "to order" state, so
   nothing needs cancelling.
3. **One ordered vehicle is one vehicle record** (`Em Trânsito`, model, stock
   account, condition `Novo`, `Encomenda__c` → the order), put straight on an
   empty deal line. Plate and VIN are filled when it arrives.
4. **In transit, the vehicle stays `Em Trânsito`** on the line. The line is what
   promises it (a vehicle on an open deal cannot go on another). The reservation
   and release flows leave `Em Trânsito` vehicles alone.
5. **On arrival** (order `Recebida`), each vehicle becomes `Reservado` if it is
   still on an open deal line (back to `Em Stock` if that deal is lost), `Em
Stock` if it is on none, and stays `Vendido` if its deal was already won.
6. **CPCV and Ganho can happen with vehicles still in transit**: the customer
   commits before delivery, and Ganho is the CPCV signature, not the delivery.
   The CPCV PDF prints "Em encomenda" where plate and VIN would be.
7. **A lost deal or a revised proposal does not cancel the order**: the order is
   already placed, and its vehicles arrive as free stock.

## Components

- Fields: `Asset.Encomenda__c` (lookup to Order), `Order.DataPrevistaDeChegada__c`.
- Order status values `Encomendada` and `Recebida` (category Activated).
- Data: account `Mercedes-Benz Portugal`.
- Apex: the stock-picking part of `EscolherViaturas` becomes a method shared
  with acceptance; new `EncomendaAFabrica` creates the order, its products and
  the vehicles on the empty lines; `CotacaoAceite` calls both after carrying
  over the vehicles already chosen.
- Flow `Receber_Encomenda` (order becomes `Recebida`) updates its vehicles.
- Flows `Reservar_*` and `Libertar_*` skip `Em Trânsito`.
- CPCV page: "Em encomenda" for a vehicle in transit.
- Fleet deal page: Orders list. Fleet salesperson: read on Order and the new
  fields, through `Gestao_de_Frotas_B2B`.
- Quote Path (Apresentada) and fleet Path (Negociação) guidance updated.

## Tests

Accepting a proposal with more vehicles than free stock: stock lines get the
oldest free vehicles, the rest get new `Em Trânsito` vehicles on one order with
the right quantities and cost; acceptance with enough stock creates no order;
receiving the order reserves the vehicles still on the deal and frees the
others; a won deal's vehicles stay `Vendido`; the reservation flows leave
`Em Trânsito` alone; the whole fleet journey still reaches Ganho. All local
tests run in a validation before the deploy.

## Confirmed 2026-10-06

The user confirmed the seven proposed decisions ("Yes, as designed") after
Delta- could not get vans from stock. Rulings made while building, against
the lessor model that came after this design:

- **Leasing and renting**: a vehicle still in transit at Ganho becomes
  `Em Contrato` like the others (the handover flow already does it); the
  Contract starts on the delivery date; on arrival it stays `Em Contrato`.
  Decision 5's "stays Vendido" reads "stays as the won deal left it".
- **Order statuses**: `Encomendada` is a Draft-category status and `Recebida`
  an Activated one. Acceptance runs as the salesperson; activating an Order
  needs the Activate Orders permission and locks its products, so the order is
  placed in a status that needs neither, and becomes Activated when purchasing
  marks it `Recebida`.
- **Supplier account**: `Mercedes-Benz Portugal` is created by the first order
  if it does not exist, so no data step is needed before the feature works.
- **Cost**: an order product costs the model's `PrecoDeCusto__c`; a model
  without one would show 0 (all 30 models have one).
- **Ordered vehicle name**: `<model> — em encomenda`; whoever registers the
  plate on arrival renames it to `<model> — <plate>`.
- **Stock in the demo org**: before this, every model was topped up to 5
  vehicles in stock (96 new vans and trucks), within the 5 MB data limit.
