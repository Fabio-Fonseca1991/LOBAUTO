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

| Route | Subagent | Tools and targets |
| --- | --- | --- |
| to_pipeline | pipeline | `resumo_negocio` apex://LOBA_AC_ResumoNegocio; `listar_oportunidades` apex://LOBA_AC_ListarOportunidades (cards via `__show_tool_results__`); `falta_para_cpcv` apex://EstadoDoNegocio (Lobauto's); `abrir_registo` standard identifyRecordByName; `consultar_registos` standard queryRecords; `contar_registos` standard queryRecordsWithAggregate |
| to_leads | leads | `leads_mais_importantes` apex://LeadsMaisImportantes; `proximos_test_drives` apex://ProximosTestDrives (declarations copied from version 1) |
| to_emails | emails | `emails_por_responder` apex://LOBA_AC_EmailsPorResponder; `encontrar_contacto` standard identifyRecordByName; `rascunho_email` standard getDraftOrReviseEmailPrompt |
| to_semana | semana | `estado_semana` apex://LOBA_AC_EstadoSemana; `registar_resultado` apex://LOBA_AC_RegistarResultado (gated); `preparar_reagendamento` and `reagendar` apex://LOBA_AC_Reagendar (preview, then confirm) |
| to_tarefas | tarefas | `preparar_registo` and `criar_registo` apex://LOBA_AC_CriarTarefa (preview, then create) |
| to_conversa | conversa | `cumprimentar` apex://LOBA_AC_UtilizadorAtual (greeting by name); refuses proposals, prices and off-topic requests |
| ir_para_pesquisa | pesquisa_de_empresa | standard web search `webSearchStream` (copied verbatim) |
| ir_para_sugestao | sugestao_de_frota | apex://ConsultarCatalogoDeFrota (copied verbatim) |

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
