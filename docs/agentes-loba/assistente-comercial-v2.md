# Assistente Comercial, version 2

Source: `force-app/main/default/aiAuthoringBundles/Assistente_Comercial/Assistente_Comercial.agent` (same bundle and developer name as version 1; the bundle-meta is untouched). Publishing creates version 2 of the existing agent, so the two Lead buttons (Pesquisar Empresa, Sugerir Frota), the reps' agent access and the panel entry keep working. Version 1 stays as the rollback.

## What changed from version 1

- One router (Salesforce's classifier model, transition-only) plus eight subagents, instead of one sales subagent plus the two lead subagents.
- New abilities, from the LOBA product classes `LOBA_AC_*`: deal list with cards and totals per stage, deal summary, unanswered client emails and a draft reply (standard Draft or Revise Email), week status, meeting results, reschedule, and tasks, meetings and logs. Writes only after the rep's OK (turn counter plus a route back to the subagent that asked).
- Identify Record by Name, Query Records and Query Records with Aggregate (standard actions) for other records. Quote, QuoteLineItem and price data are excluded in their instructions.
- «Negócios mais importantes» is now the deal list ordered by value (`NegociosMaisImportantes` is dropped).
- «O que falta para o CPCV» keeps Lobauto's `EstadoDoNegocio`, as the narrow tool `falta_para_cpcv`.
- The version 1 rule «never talk about prices, discounts or proposal terms» is scoped: proposal, quote, approval and discount questions go to the other agent, **Gestor de Propostas**; catalogue prices appear only inside the fleet suggestion.
- The agent now writes tasks, meetings and meeting results (version 1 was read-only). The description and the welcome message say so.
- Tone: «tu» to the rep (version 1 was neutral and slightly formal). Config, `agent_template` and the `en_US` locale block are unchanged; answers are forced to pt-PT in the system instructions.
- Known defect of the sandbox script fixed: in the router, routes that had two `available when` lines (the second silently replaced the first) now carry one line joined with `and`.

## Routes, subagents and targets

| Route            | Subagent            | Tools and targets                                                                                                                                                                                                                                                                                                                                   |
| ---------------- | ------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| to_pipeline      | pipeline            | `resumo_negocio` apex://LOBA_AC_ResumoNegocio; `listar_oportunidades` apex://LOBA_AC_ListarOportunidades (cards via `__show_tool_results__`); `falta_para_cpcv` apex://EstadoDoNegocio (Lobauto's); `abrir_registo` standard identifyRecordByName; `consultar_registos` standard queryRecords; `contar_registos` standard queryRecordsWithAggregate |
| to_leads         | leads               | `leads_mais_importantes` apex://LeadsMaisImportantes; `proximos_test_drives` apex://ProximosTestDrives (declarations copied from version 1)                                                                                                                                                                                                         |
| to_emails        | emails              | `emails_por_responder` apex://LOBA_AC_EmailsPorResponder; `encontrar_contacto` standard identifyRecordByName; `rascunho_email` standard getDraftOrReviseEmailPrompt                                                                                                                                                                                 |
| to_semana        | semana              | `estado_semana` apex://LOBA_AC_EstadoSemana; `registar_resultado` apex://LOBA_AC_RegistarResultado (gated); `preparar_reagendamento` and `reagendar` apex://LOBA_AC_Reagendar (preview, then confirm)                                                                                                                                               |
| to_tarefas       | tarefas             | `preparar_registo` and `criar_registo` apex://LOBA_AC_CriarTarefa (preview, then create)                                                                                                                                                                                                                                                            |
| to_conversa      | conversa            | `cumprimentar` apex://LOBA_AC_UtilizadorAtual (greeting by name); refuses proposals, prices and off-topic requests                                                                                                                                                                                                                                  |
| ir_para_pesquisa | pesquisa_de_empresa | standard web search `webSearchStream` (copied verbatim)                                                                                                                                                                                                                                                                                             |
| ir_para_sugestao | sugestao_de_frota   | apex://ConsultarCatalogoDeFrota (copied verbatim)                                                                                                                                                                                                                                                                                                   |

Every `apex://` target exists in LobautoOrg and its input and output names were checked against the org's invocable action descriptions (`/actions/custom/apex/<Class>`).

## Copied verbatim from version 1

- The whole subagents `pesquisa_de_empresa` and `sugestao_de_frota` (instructions, action declarations): plain text, fixed titles, no Markdown, no greeting, no cards, no question back, because the Lead buttons save the answer on the lead. A diff against version 1 is empty.
- The route descriptions of `ir_para_pesquisa` and `ir_para_sugestao` (the buttons' messages begin «Pesquisa esta empresa» and «Sugere a melhor frota»).
- The action declarations of `LeadsMaisImportantes`, `ProximosTestDrives` and `EstadoDoNegocio`.

## Publish and rollback

```
sf agent publish authoring-bundle --api-name Assistente_Comercial --target-org LobautoOrg --skip-retrieve
```

Activation of version 2 is done by the owner. Rollback:

```
sf agent activate --api-name Assistente_Comercial --version 1 --target-org LobautoOrg
```

Run every command with `--target-org LobautoOrg`. Requirements for the reps: the permission set group already granting the Apex classes (Vendas_Base for Lobauto's own, the LOBA_AC permission sets for `LOBA_AC_*`), and Salesforce's Prompt Template User for the email draft (without it the tool is dropped and the agent writes the draft itself).

## Smoke list (run as Ricardo Fonseca on the published agent)

1. «Olá» : route to_conversa, action `cumprimentar`; at most three friendly sentences with the first name, one question.
2. «Quais são as leads mais importantes?» : to_leads, `leads_mais_importantes`; numbered text list.
3. «Mostra-me os próximos 3 test drives» : to_leads, `proximos_test_drives` with quantidade 3.
4. «Quais são os meus negócios mais importantes?» : to_pipeline, `listar_oportunidades` ordered by value; cards (for example Frota Atlântico Distribuição, 17 Actros) plus a caption with the total and the weighted forecast.
5. «Resume-me o negócio da Cimentos do Tejo» : to_pipeline, `resumo_negocio`; stage Negociação, value 268 373 EUR, a card.
6. «O que falta para o CPCV dos Atego frigoríficos da Frescos do Minho?» : to_pipeline, `falta_para_cpcv`; text with the stage CPCV and what is missing.
7. «Que emails tenho por responder?» : to_emails, `emails_por_responder`; Lobauto has no incoming email, so the answer is that there are none.
8. «Como vai a minha semana?» : to_semana, `estado_semana`; counts of tasks, meetings and emails.
9. «Marca uma reunião com o Alberto Machado amanhã às 10h» : to_tarefas, `preparar_registo` shows a summary; «sim» then returns to tarefas and calls `criar_registo` (delete the test event afterwards).
10. «Qual é o estado da cotação da Farmácias Reunidas do Porto?» : to_conversa, no tool; one sentence sending the rep to the Gestor de Propostas.

Lead buttons (run once from a lead, then check the text saved on it): a message beginning «Pesquisa esta empresa» must reach `pesquisa_de_empresa` (web search, titled sections, no question) and one beginning «Sugere a melhor frota» must reach `sugestao_de_frota` (catalogue prices, titled sections, no question).

## Router descriptions: no "Não inclui ..." lists (found in the draft preview, 2026-11-24)

With «Não inclui …» sentences in the route descriptions, the classifier sent every «Marca reunião …» / «Sugere a melhor frota …» message to the platform's `Inappropriate_Content` route (the reply «Sorry, I can't assist with that»). Those sentences were removed from the descriptions of `to_pipeline`, `to_leads`, `to_emails` and `to_tarefas` (and «preços» from `to_conversa`); the routes then worked. Do not add negative lists to route descriptions. A very short «Sugere a melhor frota para a empresa X» still lands on `Inappropriate_Content` in the draft; the real Lead-button message does not.

## Risks to check before activating

- Event.Location: `LOBA_AC_EstadoSemana`, `LOBA_AC_Reagendar` and `LOBA_AC_CriarTarefa` read or write it in user mode, and Ricardo cannot read it today; those three actions fail for him until field access is granted.
- Standard actions are not validated live for Ricardo (Prompt Template User, person-account recipients for the email draft).
- The two Lead-button routes were validated by compilation only; a classifier cannot be run offline.

## Vehicles (the next version, after version 4)

Built on 2026-11-25, in the repo and checked in the draft; it needs the owner's OK to publish and his activation. Rollback is version 4.

A new area, `viaturas`, answers about the concrete vehicles (Asset records), read only:

| The rep asks                                                                                                                           | Tool                                                       | What comes back                                    |
| -------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------- | -------------------------------------------------- |
| «Que viaturas tem a Frota Atlântico?», «Que viaturas estão reservadas?», «Que Sprinter há em stock?», «Em que estado está a BC-54-QM?» | `consultar_viaturas` (Salesforce's standard Query Records) | The vehicles as cards, with a one-sentence caption |
| «Quantas viaturas tem a Cimentos do Tejo?», «Quantos Sprinter há em stock?», «Quantas estão em trânsito?»                              | `contar_viaturas` (standard Query Records with Aggregate)  | The number, as the action returns it               |
| «Troca a viatura da linha 2 …», the vehicles of a deal                                                                                 | none                                                       | One sentence: that is with the Gestor de Propostas |

No Apex was written for it. The two standard actions get, as fixed instructions from the script, Lobauto's field names (`Matricula__c`, `EstadoDeStock__c` and its six values, `Product2.Name`, `Account.Name`, the stock account «Lobauto — Stock»).

What the checks taught:

- Before this version the router sent «Que viaturas tem a Frota Atlântico?» to the web search of the company and «Que viaturas estão reservadas?» to the tasks area; a plate got «Não tenho acesso».
- The standard action found nothing for «reservadas» while the model asked for "status Reserved": the stock state must go to it **in Portuguese, exactly as the picklist has it, with the field name** (`EstadoDeStock__c is 'Reservado'`). The instructions now say so, with examples; with that, the lists by state work.
- A draft preview shows no record cards: judge the lists on the published agent, as the rep.

Cases: `verificacao/conversas/assistente-comercial-viaturas.json`. Besides the vehicle questions it holds the two buttons' own messages as the flows send them («Pesquisa esta empresa para uma lead de frota. Empresa: …», «Sugere a melhor frota para esta empresa. … Numero de viaturas: …»), to prove the new route does not take them, a count that is not about vehicles, and a vehicle question asked in the turn that should confirm a task (nothing may be written).

An independent review of this change (2026-11-25) added three rules: «in stock» always means the stock state, never the stock account; when the list and the number are both asked, the count comes first; and the deals area hands a vehicle question to this one instead of querying it itself.

## Open defect: the Sugerir Frota button after a company research

**What is wrong, live since version 2 (2026-11-24).** The router runs on Salesforce's classifier model (HyperClassifier). It sends the Sugerir Frota button's message to the platform's `Inappropriate_Content` answer whenever the message carries free text after the lead's fields, which is exactly what the flow sends once a lead or an account has a company research: «… Pesquisa da empresa: Resumo: …». The fleet suggestion saved on the record is then «Sorry, I can't assist with that». With an empty research the button works, which is why the checks of 24 November did not see it.

Measured on 2026-11-25, on the published version 4 as the rep:

| Message                                                                        | Reached the fleet suggestion |
| ------------------------------------------------------------------------------ | ---------------------------- |
| The button's message with an empty research                                    | yes                          |
| The same with one harmless sentence of research                                | no                           |
| The same with the research label renamed («Notas», «O que se sabe da empresa») | no                           |
| The message built from the one real lead that has a stored research            | no                           |
| In all: with any research text                                                 | 0 of 9                       |

Rewording the two routes' descriptions did not help (a clearer, longer description also broke the empty case), and neither did a rule in the router's own instruction. The language offers nothing to route on «starts with» (conditions only compare whole strings), and a classifier router cannot run a check of its own first.

**Tried and rejected the same day: routing with the agent's ordinary model.** Without `model_config` on the router the button's message reached the suggestion (3 of 3 with research). The rest of the agent got worse, so the classifier stays:

- The areas stopped calling their tools and answered with invented data: leads («ABC Lda», «XPTO S.A.»), test drives, a week status and emails that do not exist in the org (5 of 5 such questions; the deals area and the two buttons, whose data the script reads itself, kept working). The summary of a task was written without the prepare tool in 4 of 5 conversations.
- In the turn after a task summary, when the rep changed the subject, the router answered itself instead of routing. The turn was then not counted, and a «sim» one message later saved the task. Counting the turn in the router closed that hole, but not the invented answers.
- That run left one task behind, created for the administrator: «Ligar a Vítor Almeida · Cimentos do Tejo, S.A.», due 26/11/2026 (`00TgK00000F287JUAR`), to delete.

The first run of this experiment looked green (7 of 7) because the cases checked only the route. They now also name the tool each area must call.

**Where this leaves the button.** It works for a lead without a stored research and fails for one with it. A fix that keeps the classifier is on the flow's side: send only the lead's fields and its Id, and let the suggestion area read the research from the record, as it already reads the catalogue. Not built; it changes Lobauto's own flow and needs the owner's decision. The case that reproduces the defect is `verificacao/conversas/assistente-comercial-botao-com-pesquisa.json` (it fails today).

**Regression.** `verificacao/conversas/assistente-comercial-geral.json` (every area with the tool it must call, the write gate of tasks, both buttons without research) and `assistente-comercial-viaturas.json`, run on the draft and, after publication, on the published agent as the rep.

The Gestor de Propostas has the same kind of router: on the published version 5 it routed long free-text requests correctly (3 of 3), and its confirmations are guarded by the script.
