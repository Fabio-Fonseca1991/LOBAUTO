# Fleet Maintenance Priced on the Fleet — Design

Date: 2026-10-01
Org: `LobautoOrg` · Branch: `paginas-lead`

## Why

Today a maintenance plan has one price for any vehicle (36 months 4,500 EUR,
48 months 5,800 EUR, 60 months 7,000 EUR). The real cost per vehicle is very
different: the fleet contracts show about 811 EUR per van at Aveiro Express and
about 14,841 EUR per tanker at Cimentos do Tejo, and the work orders give 12 to
24 EUR per 1,000 km for vans and 25 to 34 EUR for trucks (101 vehicles with
history, 225 work orders). The user wants the value of maintenance "always
calculated based on the fleet", and asked whether Agentforce can do it.

## What the user decided

| Question                          | Decision                                                                                                                                               |
| --------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Which sales does this cover       | Renewing expiring fleet contracts, and the plan sold with a new fleet                                                                                  |
| What the price is calculated from | Each vehicle's real cost history (cost per 1,000 km from its work orders; for a new vehicle, the average of its model), and the vehicle type and model |
| Not used                          | Kilometres per year asked to the customer, vehicle age as a separate factor                                                                            |

## The price

One calculation in Apex (`PrecoDaManutencao`), the same for the button, the
renewals and the agent:

1. **Monthly cost of each vehicle**:
    - its own history, once it has 12 months in service: what it cost per month
      (its cost per 1,000 km times the kilometres it does per month);
    - otherwise the average monthly cost of Lobauto's vehicles of the same model
      with that much history;
    - with no history for the model, the average of its type (Ligeiros,
      Comerciais Ligeiros, Pesados);
    - with no history at all, today's catalogue plan price spread over its months.
2. **Price per vehicle** = monthly cost × contract months × (1 + margin),
   rounded to 10 EUR.
3. Every price says where it came from ("histórico próprio, 26 meses", "média
   do modelo, 12 viaturas", "média dos Pesados", "preço de tabela"), so the
   salesperson and the direction can check it.

The quote's volume discount and the existing approval thresholds apply on top,
as for any proposal.

## Proposed decisions (to confirm)

1. Own history counts from **12 months** in service.
2. **Margin 20 %** over the expected cost, kept in a setting the direction can
   change without code.
3. Renewal deals are created **90 days** before a fleet contract ends.
4. A renewal is its **own deal type** ("Renovação de Contrato": Proposta /
   Cotação, Negociação, Ganho, Perdido), with no CPCV and no vehicles to choose.
5. Build in three steps, each usable on its own: the calculation and the button,
   then renewals, then the agent.

## Step 1 — the calculation and the Calcular Manutenção button

- On a fleet quote, **Calcular Manutenção** asks for the duration (36, 48 or 60
  months) and puts one plan line per vehicle model of the proposal, with that
  model's quantity and price per vehicle. Calculating again replaces them.
- A plan line keeps its calculated price and basis (`PrecoCalculado__c`,
  `BaseDoPreco__c`). Its price is the calculated one: it cannot be typed, as
  vehicle prices cannot.
- From there nothing changes: acceptance, the deal's plan line, and the fleet
  contract at Ganho, which lasts the plan.

## Step 2 — renewals

- 90 days before a fleet contract ends, a **renewal deal** is created for the
  customer, owned by the contract owner and linked to the contract.
- On its quote, **Calcular Manutenção** puts one plan line per vehicle the
  contract covers, each with that vehicle's own price and the vehicle on the
  line.
- When the renewal is won, a **new contract** starts the day after the old one
  ends, lasts the plan, and covers the same vehicles at their prices; the
  vehicles point to the new contract.

## Step 3 — Agentforce

The existing **Consultor de Frota** agent gets a maintenance part that calls
the same calculation, so it never invents a price:

- the salesperson asks in plain language, for example "quanto fica renovar a
  Frescos do Minho a 48 meses?" or "porque é que este camião sai mais caro?",
  and the agent answers with the prices and where each comes from;
- with the salesperson's confirmation, it fills the quote's plan lines, like the
  button;
- it can list the contracts ending in the next three months with their renewal
  value.

## Tests

The calculation: own history, model average, type average and catalogue
fallback, the 12-month threshold, the margin and the rounding. The button:
plan lines per model with the right quantities and prices, recalculation
replaces them, a typed plan price is refused. Renewals: the deal appears 90
days before the end, its lines carry the vehicles and their prices, Ganho
creates the next contract. The agent: its actions return the same numbers as
the calculation. All local tests run in a validation before each deploy.
