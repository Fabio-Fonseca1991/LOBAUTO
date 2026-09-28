# Fleet Lead AI: Company Research and Fleet Suggestions — Design

Date: 2026-09-28
Org: `LobautoOrg` · Branch: `paginas-lead`
Origin: decision D1 of the B2B audit, Stage 1
(`docs/superpowers/specs/2026-09-28-b2b-sales-process-audit-design.md`)

## Goal

On a fleet (B2B) lead, the salesperson clicks **Pesquisar Empresa** and an
Agentforce agent researches the company on the web. They then click
**Sugestões** and a second Agentforce agent proposes the best fleet from
Lobauto's B2B catalogue, with what is in stock. The salesperson reads and edits
each text before saving it, and both texts follow the company to its Account
and its deal when the lead is converted.

## Decisions (2026-09-28)

| #   | Question                              | Decision                                                                                                              |
| --- | ------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| 1   | What "agent" means                    | An Agentforce agent in `LobautoOrg`                                                                                   |
| 2   | Where the research comes from         | A live web search: the standard Agentforce action "Search the Web"                                                    |
| 3   | Where the fleet comes from            | The "Pricebook B2B Grandes Frotas" catalogue, with in-stock counts                                                    |
| 4   | What starts the research              | A "Pesquisar Empresa" button                                                                                          |
| 5   | What the suggestion becomes           | Editable text, carried over on conversion; no Opportunity products are created                                        |
| 6   | Architecture                          | Two agents, one job each, each with its own button and screen flow                                                    |
| 7   | The old field `InformacoesGeradIA__c` | Replaced by `PesquisaDaEmpresa__c`, then deleted                                                                      |
| 8   | The B2B salesperson's AI access       | Gets `CopilotSalesforceUser`; loses `CopilotSalesforceAdmin`, `AgentforceServiceAgentBuilder`, `AgentPlatformBuilder` |

## What the salesperson sees

1. On a fleet lead, the header shows **Editar · Pesquisar Empresa · Sugestões · Converter**.
2. **Pesquisar Empresa**: a confirmation, then the agent searches (up to a
   minute), then the result in an editable box. **Guardar** saves it to
   _Pesquisa da Empresa_.
3. **Sugestões**: if _Tipo de Frota Pretendido_ or _Dimensão da Frota_ is empty,
   a "Faltam dados" screen stops there. Otherwise a confirmation, the agent's
   proposal in an editable box, and **Guardar** saves it to _Sugestão de Frota_.
4. Both fields sit in a new section, **Pesquisa e Sugestão (IA)**, on the lead
   page, where they can also be edited later.
5. On conversion, the research goes to the company's Account and the
   suggestion to the Frota B2B deal, read-only in both places.

## Data

### New fields

| Object      | Label               | API name               | Type                               | Salesperson's access |
| ----------- | ------------------- | ---------------------- | ---------------------------------- | -------------------- |
| Lead        | Pesquisa da Empresa | `PesquisaDaEmpresa__c` | Long text area, 32,768, plain text | Read and edit        |
| Lead        | Sugestão de Frota   | `SugestaoDeFrota__c`   | Long text area, 32,768, plain text | Read and edit        |
| Account     | Pesquisa da Empresa | `PesquisaDaEmpresa__c` | Long text area, 32,768, plain text | Read                 |
| Opportunity | Sugestão de Frota   | `SugestaoDeFrota__c`   | Long text area, 32,768, plain text | Read                 |

They are plain text because the flow's edit box is plain text; formatted text
would show HTML tags while it is being edited. The Admin profile gets read and
edit on all four, like the other Lobauto fields.

### Carry-over on conversion

`Herdar_Dados_da_Lead_Convertida` stays the single place that copies lead data
on conversion. It gains two copies, and each happens only when the lead field
has text, so an empty lead never erases anything:

- **Research to the Account.** If the lead converts into an Account that already
  has research, the lead's newer research replaces it.
- **Suggestion to the deal.** Copied after the other fleet fields, under the
  flow's existing rule: a deal that already has products is never touched.

Today the flow only starts when the conversion creates or links a deal. Its
start condition becomes "the lead was converted", and a new decision sends only
the conversions that have a deal down the existing Opportunity path. That way
the research still reaches the Account when a lead is converted without a deal.
Private (B2C) conversions run through the same flow; B2C leads never have
research or a suggestion, so nothing changes for them.

### The old AI field

`InformacoesGeradIA__c` (formatted text, empty on all 19 leads when checked) is
removed from the B2B lead page and layout **and from the B2C lead page
(`Lead_Record_Page`) and layout**, where it also sits, then deleted. Right
before deleting, it is checked again that it is still empty and that nothing
else in the org uses it.

## The two agents

Both are Agentforce **employee agents** written in Agent Script
(`AiAuthoringBundle`). They run as the salesperson who clicks, so they only see
what that person can see. Both are **read-only**: they never write to
Salesforce. Only the screen flow saves, after the salesperson has read and
edited the text.

Both answer in **one turn and never ask a follow-up question**, because the
flow sends one message and waits for one answer. Both write **plain text
without Markdown** (no asterisks, no `#`), because the answer lands in a
plain-text field.

### Pesquisador de Empresas (`Pesquisador_de_Empresas`)

- **Action:** the standard **Search the Web**, wired the way Salesforce's own
  Agent Script examples wire it (`forcedotcom/sf-skills`):
  `source: "EmployeeCopilot__WebSearch"`,
  `target: "standardInvocableAction://webSearchStream"`. The agent writes the
  search query (`searchQuery`) from the flow's message. Its "Fontes" section
  names each source ("Site oficial da empresa", "Wikipédia"...) without links:
  Agentforce masks any link the model writes in its answer (`URL_Redacted`).
- **Message from the flow:** company data only: name, website, industry and
  city. The contact person's name, e-mail and phone are never sent.
- **Rules:** European Portuguese. Use only facts found on the web, never
  invent. If the company can't be found, say so. If several companies share the
  name, pick the one matching the website or city; if none matches, say so and
  list them instead of guessing.
- **Answer:** fixed sections: Resumo · Setor e atividade · Dimensão ·
  Localizações · Indícios de frota/viaturas · Notícias recentes · Fontes.
  Short enough to read in a minute. When the company isn't found, the whole
  answer is one sentence saying so.

### Consultor de Frota (`Consultor_de_Frota`)

- **Action:** **Consultar Catálogo de Frota** (the Apex class below).
- **Message from the flow:** the company name and the lead's needs: type of
  fleet, number of vehicles, contract length, range of interest, estimated
  budget, logistics centre and current operator. Also the saved company
  research, or a note that there is none.
- **Rules:** European Portuguese. Always check the catalogue first, and suggest
  only catalogue models, with their exact names and fleet prices. For each
  model give the quantity, fleet price, subtotal and "X em stock / Y a
  encomendar". Show the total against the budget; if it is over, say by how
  much and offer a cheaper mix. Explain why each model fits, and give one
  alternative. Offer the maintenance plan that matches the contract length as
  an optional extra.
- **Answer:** plain text in the same style as the research.

The figures are a draft: the result screen reminds the salesperson to check
them before saving.

### Catalogue action: `ConsultarCatalogoDeFrota`

One Apex class with one `@InvocableMethod` (label "Consultar Catálogo de
Frota"). It is `with sharing` and queries `WITH USER_MODE`, like
`LobautoModelStockController`.

- **Input:** `gama`, optional: "Mercedes-Benz Cars", "Vans" or "Trucks" to see
  only that range; empty for the whole catalogue (a mixed fleet). Agentforce
  requires every action to have at least one input. Maintenance plans always
  come back.
- **Output:** `catalogo`, a text with one line per active entry of "Pricebook
  B2B Grandes Frotas":
    - **vehicles** (range from `Product2.Family`): range, model, fleet price and
      how many Assets of that model have _Estado de Stock_ = "Em Stock";
    - **maintenance plans** ("Planos de Manutenção"): name and price per vehicle,
      marked as an optional extra.
- Today that is 10 cars, 10 vans, 10 trucks and 3 plans.

## Buttons and screen flows

| Button (Lead quick action)                   | Screen flow         | Saves to                    |
| -------------------------------------------- | ------------------- | --------------------------- |
| Pesquisar Empresa (`Lead.Pesquisar_Empresa`) | `Pesquisar_Empresa` | `Lead.PesquisaDaEmpresa__c` |
| Sugestões (`Lead.Sugerir_Frota`)             | `Sugerir_Frota`     | `Lead.SugestaoDeFrota__c`   |

Both follow the pattern of "Marcar Test Drive": the flow requires an extra
permission to run, and a permission set grants that one flow.

**Pesquisar Empresa**

1. Reads the lead.
2. **Confirmation screen:** the company, website and city being searched. It
   says the search uses Agentforce credits and takes up to a minute, and, if
   research already exists, that saving will replace it. The industry is sent
   too but not shown, because the flow would show its internal English value
   (for example "Transportation") instead of the Portuguese label.
3. Calls the agent through the flow's AI Agent action (`generateAiAgentResponse`),
   then takes the text out of its answer, which the action returns wrapped in
   JSON (`{"type":"Text","value":...}`), with the Apex action
   `TextoDaRespostaDoAgente`.
4. **Result screen:** an editable box filled with the agent's answer.
   **Guardar** saves; closing the window discards it.
5. **Error screen:** if the agent or the save fails, time-outs included, it
   shows the reason and nothing is saved.

**Sugestões**

1. Reads the lead.
2. If _Tipo de Frota Pretendido_ or _Dimensão da Frota_ is empty: the "Faltam
   dados" screen, and the flow stops. Both are already key fields of the Path's
   "Contactado" step, so the salesperson is told in advance.
3. **Confirmation screen:** the needs being sent and whether company research
   exists (without it, the suggestion uses only the needs). If a suggestion
   already exists, saving will replace it.
4. Agent call, result screen, **Guardar** and error screen, as above.

## Pages

- **B2B lead page (`Lead_Empresa_B2B`):**
    - a new section, "Pesquisa e Sugestão (IA)", with both fields at full width,
      where the old AI field was;
    - the header shows 4 buttons instead of 3.
- **B2B lead layout:** the two buttons after Editar and before Converter, and
  the two fields in place of the old one.
- **Company Account:** company Accounts open with Salesforce's default page,
  which shows the "Account Layout". The research is added there, read-only.
- **Frota B2B deal (`Opportunity_Record_Page1`):** the suggestion, read-only, in
  its own section.

## Access

Everything goes through the `Gestao_de_Frotas_B2B` permission set:

- the field access in the table above;
- the Apex class `ConsultarCatalogoDeFrota`;
- the flows `Pesquisar_Empresa` and `Sugerir_Frota`;
- the agents `Pesquisador_de_Empresas` and `Consultor_de_Frota`;
- read access to anything the catalogue action needs that the salesperson
  can't read yet. The Apex test run as the salesperson shows what is missing.

The B2B salesperson (Ricardo) is assigned the standard `CopilotSalesforceUser`
permission set, which lets a user use employee agents. Ricardo's assignments of
`CopilotSalesforceAdmin`, `AgentforceServiceAgentBuilder` and
`AgentPlatformBuilder` are removed, because a salesperson doesn't build or
change agents. This closes the Stage 8 finding about those permission sets.

## Step 0: repo against org (checked 2026-09-28)

- **B2B lead page:** the section "Interlocutor" was renamed "Cliente" in the org
  (10:40 UTC, by hand). The repo is synced to that first, in its own commit.
- **Account Layout:** the repo is ahead. It already removes 7 Salesforce sample
  fields that the org still shows, a cleanup waiting for Stage 2's review. So
  the research field is added to the org's current copy and deployed from it.
  The same field is added to the repo's copy, which keeps the pending cleanup.
- **Frota B2B Opportunity layout:** the repo is ahead (`FaltaParaCPCV__c`,
  owned by Stages 3 and 5). This sub-project doesn't touch it, because the deal
  page shows its own fields.
- The conversion flow, the permission set, the deal page, the B2B lead layout
  and the B2C lead page and layout all match the org. On the B2B lead layout,
  the only difference is an empty column the org adds when retrieving it.

## Build order and going live

- **Prove the chain first.** Before anything depends on it, the research agent
  is shown to work from a flow: once active, it appears as an AI Agent flow
  action and answers a test message as the salesperson. The org already
  supports that action type (`generateAiAgentResponse`). What has to be proven
  is that an employee agent written in Agent Script shows up under it. If it
  doesn't, work stops and the options come back to you.
- **Publishing and activating each agent needs your explicit approval**, since
  it makes the agent live and spends Agentforce credits.

## Testing

- **`ConsultarCatalogoDeFrotaTest`** (its own test data, run as the B2B
  salesperson):
    - a van with 2 "Em Stock" Assets and 1 "Vendido" Asset shows 2 in stock;
    - a maintenance plan is marked as an optional extra;
    - a product outside the price book is not listed.
- **`PercursoComercialB2BTest`**, extended (run as the B2B salesperson):
    - a converted lead with research and a suggestion puts the research on the
      Account and the suggestion on the deal;
    - a lead without research, converted into an Account that has research,
      leaves that research alone;
    - a lead with research, converted without a deal, still puts the research on
      the Account.
- **`PercursoComercialB2CTest`** still passes.
- **Agents:** a few recorded test conversations each, including a company that
  doesn't exist, an ambiguous name, a budget that is too small and a lead
  without research. They use the live actions and spend credits, so you confirm
  before they run.
- **Your final check:** as Ricardo (Login As), both buttons on a fleet lead,
  then a conversion.

## Out of scope

- Creating Opportunity products from the suggestion.
- The same feature for private (B2C) leads.
- Refreshing the research automatically, or research on Contacts.

## Risks

| Risk                                                         | What covers it                                                                                                             |
| ------------------------------------------------------------ | -------------------------------------------------------------------------------------------------------------------------- |
| The org rejects the web search action                        | The org validates each agent before it is published; if it rejects the action, work stops and the options come back to you |
| The flow's AI Agent action doesn't accept our employee agent | Proven first, before anything depends on it                                                                                |
| The web research is slow                                     | Error screen on time-out; nothing is saved                                                                                 |
| The suggestion's arithmetic is wrong                         | The salesperson checks and edits it before saving                                                                          |
