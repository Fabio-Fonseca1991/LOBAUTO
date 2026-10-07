# Public website: model pages, fleet contact page, Sobre nós — Design

Date: 2026-10-07
Org: `LobautoOrg` · Branch: `paginas-lead` · Site: `Lobauto1` (LWR, network "Lobauto")
Live: https://mercedeslobauto-dev-ed.develop.my.site.com

Goal from the user: "bring this website to the next level", with Domus Eborae as the inspiration,
detail cards for the Stand's cars, and a Frotas page that is only a contact page ("it makes no sense to
see fleets of trucks in a webpage").

## What the user decided

| Question                     | Decision                                                                        |
| ---------------------------- | ------------------------------------------------------------------------------- |
| Car detail                   | **Its own page**, `/modelo?id=<Product2 Id>`, opened from "Ver detalhes"        |
| What a fleet request creates | A **Lead Empresa B2B** (owner rules send it to the B2B team)                    |
| Frotas URL                   | `/frota` becomes the fleet contact page; the old `/empresas` page is deleted    |
| Extras                       | A **financing simulator** on each model page, and a **Sobre nós** page with map |

## Pages

| Page         | URL          | Component            | What it shows                                                                                                                                         |
| ------------ | ------------ | -------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Stand        | `/veiculos`  | `lobautoCatalogPage` | Unchanged grid; "Ver detalhes" now opens `/modelo`, "Tenho interesse" opens Contactos with the model                                                  |
| Modelo (new) | `/modelo`    | `lobautoModelDetail` | Photo, technical sheet in four groups, PVP, stock ("10 em stock · entrega imediata" / "Por encomenda"), Marcar test drive, Tenho interesse, simulator |
| Frota        | `/frota`     | `lobautoFleetPage`   | Hero, three advantages (compra/leasing/renting, manutenção, gestor dedicado) and the fleet form                                                       |
| Sobre (new)  | `/sobre`     | `lobautoAboutPage`   | Quem somos, Stand / Oficina / Frotas cards, Onde estamos with contacts, hours and a Google Maps embed                                                 |
| Contactos    | `/contactos` | `lobautoWebToLead`   | Unchanged form; a `?mensagem=` in the address is written into the message box                                                                         |

Navbar and footer only point at pages that exist: Modelos, Frotas, Sobre nós, Contactos. Test drive,
revisão and "Tenho interesse" links go to Contactos with the message already written.

## Components

- `lobautoFinanciamento` — two pure functions (`valorFinanciado`, `prestacaoMensal`), the French
  amortisation formula. No UI, so the maths is tested on its own.
- `lobautoFinancingSimulator` — entrada slider 0–50 % (default 20 %), prazo 24–84 months (default 48),
  TAN from the page setting (default 6,9 %). "Pedir proposta de financiamento" opens Contactos with the
  simulation in the message. Marked as indicative, not a contract.
- `lobautoModelDetail` — reads `id` from the page address and the model from the same cached Apex call
  as the Stand (`getVehicles('stand')`), so opening a model from the Stand does not call the server again.
- `lobautoFleetForm` — posts straight to Web-to-Lead with the Empresa B2B record type; the fleet type
  picks Lead.InteresseComercial\_\_c (Ligeiros → Cars, Comerciais Ligeiros → Vans, Pesados → Trucks).
- `lobautoVehicleCard` — "Ver detalhes" goes to `/modelo`; the CTA may carry `{name}`; prices are
  formatted in pt-PT ("52 000 €") so the Stand and the model page agree.

## Data and access

- `LobautoVehicleCatalogController` returns `emStock` (Product2.ViaturasEmStock\_\_c); the visitor
  permission set `Site_Lobauto_Visitantes` reads that field.
- **Guest sharing rule `Viaturas_do_Stand_para_Visitantes`** (Product2, Read): active products with a
  Mercedes model series. With secure guest access, visitors only see records shared with them, and
  Product2 had no guest rule, so the Stand showed "0 veículos" to anyone not logged in. Workshop
  materials have no model series and stay hidden.
- Flow `Marcar_Leads_da_Web_como_B2C` (label "Marcar o Tipo das Leads da Web"): a web lead with a
  company becomes Empresa B2B, without a company Particular B2C. Before, every web lead became B2C.
- CSP trusted site `Google_Maps` (frame-src only) so the Sobre map can load.

## Theme links

The site theme styles every link with `a:link:not(.slds-button, .slds-dropdown__item > a)` (specificity
0,2,2), which beats a component class, so links turned brand blue and button-links lost their
background. Each link class also lists `:link` and `:visited`, the pattern `lobautoNavbar` already used.
A comment in each stylesheet explains it.

## Checked

- Jest: 9 suites, 32 tests for the site components.
- Live, as a visitor: Stand lists the 10 cars; `/modelo?id=01tgK00000E0E1LQAV` (Classe C 220 d) shows
  63 900 €, 10 em stock and 1 222 €/mês at 20 % / 48 months (checked by hand); `/frota`, `/sobre` and
  `/contactos?mensagem=…` render; phone width (390 px, device emulation) has no sideways scroll.
- Web-to-Lead: a fleet submission created Empresa B2B → Ricardo with fleet size, type and timeframe; a
  private one created Particular B2C → Flávia with the message. Both test leads were deleted.

## Left for later

- Privacidade and Termos pages: the footer no longer links to pages that do not exist.
- The map embed is a static address search; a real pin needs the dealership's exact coordinates.
