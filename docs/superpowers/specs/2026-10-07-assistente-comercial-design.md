# Assistente Comercial: one Agentforce chat — Design

Date: 2026-10-07
Org: `LobautoOrg` · Branch: `paginas-lead`
Replaces the two agents of `2026-09-28-b2b-lead-ai-research-and-suggestions-design.md`
(Pesquisador de Empresas, Consultor de Frota) with a single employee agent.

## What the user decided

| Question                                    | Decision                                                                                                   |
| ------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| How many chats                              | One: **Assistente Comercial**, in place of Pesquisador de Empresas and Consultor de Frota                  |
| What it does                                | 10 most important leads, 10 most important deals, next 5 test drives, plus one "simple and impressive" ask |
| The impressive ask                          | **"O que falta para fechar este negócio?"**, read from the same rule that gates the CPCV                   |
| The Pesquisar Empresa and Sugestões buttons | **Keep working**, now answered by the new agent                                                            |
| "Most important" leads                      | Rating Hot → Warm → Cold → none, then decision time (Imediato first), then budget                          |
| "Most important" deals                      | Weighted value (Expected Revenue = amount × stage probability), ties by nearest close date                 |
| Next test drives                            | From today, leads and deals together, nearest first                                                        |
| Bug found while designing                   | Fix "Falta para o CPCV" showing blank on a ready fleet deal (blank test-drive date broke the formula)      |

## The agent

`Assistente_Comercial` (Agent Script employee agent, read-only). A HyperClassifier router sends
**every message** to one of three areas; each area does one job:

| Area                  | Actions                                                                                           | Used by                    |
| --------------------- | ------------------------------------------------------------------------------------------------- | -------------------------- |
| `vendas`              | `LeadsMaisImportantes`, `NegociosMaisImportantes`, `ProximosTestDrives`, `EstadoDoNegocio` (Apex) | The chat                   |
| `pesquisa_de_empresa` | Standard Search the Web; instructions kept word for word from Pesquisador de Empresas             | Chat and Pesquisar Empresa |
| `sugestao_de_frota`   | `ConsultarCatalogoDeFrota`; instructions kept from Consultor de Frota                             | Chat and Sugestões         |

Built and checked in preview:

- **No transitions between areas.** Each new message passes through the router (seen in the traces:
  `agent_router > vendas` on every turn). A transition from the suggestion area to the research area
  made the Sugestões message run a web search and mix both answers, so the areas have none.
- The button areas stop after their last heading (no "posso ajudar"), because the text is saved on the lead.
- The answers list the action's lines in order; when fewer exist than asked, the agent says so.

## The Apex actions

Each one is `with sharing`, queries `WITH USER_MODE` (the agent runs as the person chatting) and
returns plain text, one line per record, through the shared `FormatoDoAssistente`.

- **LeadsMaisImportantes**: open leads (not converted, not `Closed - Not Converted`); the whole order is
  in the SOQL, because ORDER BY on a picklist follows the Setup order of its values.
- **NegociosMaisImportantes**: open deals by `ExpectedRevenue`. Salespeople could not read Expected
  Revenue, so `Vendas_Base` now grants it read-only.
- **ProximosTestDrives**: test drives are a private-sales field; a user who cannot read it (the fleet
  salesperson) gets a sentence saying so instead of an error.
- **EstadoDoNegocio**: finds open deals by deal or customer name with one query for all requests; one
  match (or an exact name) gives the stage, value, close date, financing and "Falta para o CPCV"; several
  give a list to choose from. The formula's "—" (already in CPCV) becomes a sentence.

Tests run as the real B2C and B2B salespeople: 31 new methods in four classes, plus
`PercursoComercialB2BTest.umaFrotaProntaDizQueJaPodePassarAoCpcv` for the formula fix (seen failing
first). The validation before the deploy ran all local tests; the final run after every change: 223 tests, all passing, 92% org coverage.

## Access

- `Vendas_Base` (both salespeople and the admin): the agent, the four classes and the catalogue class.
  Every user of the agent needs every action's class, because the planner checks all actions at start-up.
- `Gestao_de_Frotas_B2B`: the two old agents removed.
- Flávia (B2C): `CopilotSalesforceUser` instead of `CopilotSalesforceAdmin`, as Ricardo already has.

## Retiring the old agents

The flows `Pesquisar_Empresa` and `Sugerir_Frota` (version 3, active) point to `Assistente_Comercial`.
Both old agents are deactivated, which takes them off the chat list. A published agent cannot be
deleted through the CLI or the Metadata API: a check-only destructive deploy of their Bot,
GenAiPlannerBundle and AiAuthoringBundle was refused with "invalid cross reference id". So they stay
in the org, deactivated, and their authoring bundles stay in the repo to match the org. Deleting them
completely is done in Setup, if wanted.

## Status (done 2026-10-07)

- Formula fix, `Vendas_Base` Expected Revenue read, the five Apex classes and their tests.
- Agent compiled with `@sf-agentscript/agentforce` 2.9.27 (0 diagnostics), previewed live on all six
  abilities (both button messages included), published and activated as version 1.
- Access deployed and checked in the org: `Vendas_Base` grants the agent and its five classes;
  `Gestao_de_Frotas_B2B` no longer lists the old agents; Flávia has `CopilotSalesforceUser` only.
- The published agent answered "o que falta para fechar a Frescos do Minho" (a deal in CPCV) correctly.
- Pending: the user's check of both buttons on a fleet lead, since they open a screen flow in the UI.
