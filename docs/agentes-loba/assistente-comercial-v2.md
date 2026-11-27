# Assistente Comercial, version 2

Source: `force-app/main/default/aiAuthoringBundles/Assistente_Comercial/Assistente_Comercial.agent` (same bundle and developer name as version 1; the bundle-meta is untouched). Publishing creates version 2 of the existing agent, so the two Lead buttons (Pesquisar Empresa, Sugerir Frota), the reps' agent access and the panel entry keep working. Version 1 stays as the rollback.

## Status on 2026-11-26

**Version 10 is the active one** (published by CLI from commit `ab3f1ce`, activated by the owner on 2026-11-26). Version 9 was active from the evening of 2026-11-25 (published from commit `2f93457`); version 5 (vehicles) before it; 6 is an Agent Builder copy of 5; 7 (CLI) made the two lead areas call the prompt templates; 8 is a Builder copy of 7; 9 (CLI) adds the saves run by the script and the route description that stops the router's refusals; 10 (CLI) adds the two routes for the short answer to a summary. Read `BotVersion` before naming a version:

```
sf data query --query "SELECT VersionNumber, Status FROM BotVersion WHERE BotDefinition.DeveloperName = 'Assistente_Comercial' ORDER BY VersionNumber" --target-org LobautoOrg
```

Proven on 10 as the rep (2026-11-26): a bare go-ahead after a task summary saves, 5 of 5; general 15 of 15, vehicles 13 of 13, 4 confirmations that must not save. Proven on 9 the evening before and not repeated on 10: the fleet suggestion in free words, 8 of 8. **Not proven with a real record:** a week item moved after a «sim» (the summary is proven; see «Published as API version 10»). The sections below are dated: each describes the version it names.

## What changed from version 1

- One router (Salesforce's classifier model, transition-only) plus nine subagents (the ninth, `viaturas`, from version 5), instead of one sales subagent plus the two lead subagents.
- New abilities, from the LOBA product classes `LOBA_AC_*`: deal list with cards and totals per stage, deal summary, unanswered client emails and a draft reply (standard Draft or Revise Email), week status, meeting results, reschedule, and tasks, meetings and logs. Writes only after the rep's OK. From version 9 the script itself runs the two saves (a task, meeting or log; moving a week item) in `before_reasoning`, only when the message is word for word a yes and in the turn right after a summary; the model has no save tool.
- Identify Record by Name, Query Records and Query Records with Aggregate (standard actions) for other records. Quote, QuoteLineItem and price data are excluded in their instructions.
- «Negócios mais importantes» is now the deal list ordered by value (`NegociosMaisImportantes` is dropped).
- «O que falta para o CPCV» keeps Lobauto's `EstadoDoNegocio`, as the narrow tool `falta_para_cpcv`.
- The version 1 rule «never talk about prices, discounts or proposal terms» is scoped: proposal, quote, approval and discount questions go to the other agent, **Gestor de Propostas**; catalogue prices appear only inside the fleet suggestion.
- The agent now writes tasks, meetings and meeting results (version 1 was read-only). The description and the welcome message say so.
- Tone: «tu» to the rep (version 1 was neutral and slightly formal). Config, `agent_template` and the `en_US` locale block are unchanged; answers are forced to pt-PT in the system instructions.
- Known defect of the sandbox script fixed: in the router, routes that had two `available when` lines (the second silently replaced the first) now carry one line joined with `and`.

## Routes, subagents and targets

| Route            | Subagent            | Tools and targets                                                                                                                                                                                                                                                                                                                                                                                  |
| ---------------- | ------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| to_pipeline      | pipeline            | `resumo_negocio` apex://LOBA_AC_ResumoNegocio; `listar_oportunidades` apex://LOBA_AC_ListarOportunidades (cards via `__show_tool_results__`); `falta_para_cpcv` apex://EstadoDoNegocio (Lobauto's); `abrir_registo` standard identifyRecordByName; `consultar_registos` standard queryRecords; `contar_registos` standard queryRecordsWithAggregate                                                |
| to_leads         | leads               | `leads_mais_importantes` apex://LeadsMaisImportantes; `proximos_test_drives` apex://ProximosTestDrives (declarations copied from version 1)                                                                                                                                                                                                                                                        |
| to_emails        | emails              | `emails_por_responder` apex://LOBA_AC_EmailsPorResponder; `encontrar_contacto` standard identifyRecordByName; `rascunho_email` standard getDraftOrReviseEmailPrompt                                                                                                                                                                                                                                |
| to_semana        | semana              | `estado_semana` apex://LOBA_AC_EstadoSemana; `registar_resultado` apex://LOBA_AC_RegistarResultado (gated); `preparar_reagendamento` and `reagendar` apex://LOBA_AC_Reagendar (`preparar_reagendamento` is the model's tool; `reagendar` is run by the script in `before_reasoning` on a word-for-word yes, from version 9)                                                                        |
| to_tarefas       | tarefas             | `preparar_registo` and `criar_registo` apex://LOBA_AC_CriarTarefa (`preparar_registo` is the model's tool; `criar_registo` is run by the script in `before_reasoning` on a word-for-word yes, from version 9)                                                                                                                                                                                      |
| to_conversa      | conversa            | `cumprimentar` apex://LOBA_AC_UtilizadorAtual (greeting by name); refuses proposals, prices and off-topic requests. Since version 9 its route description also names a fleet suggestion typed in the chat and the moving of a week item to another day, which stops the classifier refusing them: they go to their own areas, and a fleet request that does land here is answered with the buttons |
| ir_para_pesquisa | pesquisa_de_empresa | Versions 2 to 5: standard web search `webSearchStream` (copied verbatim). In the repo: `pesquisar_empresa`, the prompt template `Pesquisar_Empresa`                                                                                                                                                                                                                                                |
| ir_para_sugestao | sugestao_de_frota   | Versions 2 to 5: apex://ConsultarCatalogoDeFrota (copied verbatim). In the repo: the catalogue read by the script, then `sugerir_frota`, the prompt template `Sugerir_Frota`                                                                                                                                                                                                                       |
| to_viaturas      | viaturas            | From version 5: `consultar_viaturas` standard queryRecords; `contar_viaturas` standard queryRecordsWithAggregate (Asset, read only)                                                                                                                                                                                                                                                                |

Every `apex://` target exists in LobautoOrg and its input and output names were checked against the org's invocable action descriptions (`/actions/custom/apex/<Class>`).

## Copied verbatim from version 1

True of versions 2 to 5. In the repo's script the two lead areas now call prompt templates (see "The two lead helpers are prompt templates"); the routes' descriptions are still these.

- The whole subagents `pesquisa_de_empresa` and `sugestao_de_frota` (instructions, action declarations): plain text, fixed titles, no Markdown, no greeting, no cards, no question back, because the Lead buttons save the answer on the lead. A diff against version 1 is empty.
- The route descriptions of `ir_para_pesquisa` and `ir_para_sugestao` (the buttons' messages begin «Pesquisa esta empresa» and «Sugere a melhor frota»).
- The action declarations of `LeadsMaisImportantes`, `ProximosTestDrives` and `EstadoDoNegocio`.

## Publish and rollback

```
sf agent publish authoring-bundle --api-name Assistente_Comercial --target-org LobautoOrg --skip-retrieve
```

Activation is done by the owner, from the version list, never with «new version» in Agent Builder, which copies an existing version (version 9 is the active one since 2026-11-25; the versions published from the repo are 5, 7 and 9, and 6 and 8 are Builder copies). The example below is the rollback of version 2 to version 1. Rollback:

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
9. «Marca uma reunião com o Alberto Machado amanhã às 10h» : to_tarefas, `preparar_registo` shows a summary; «sim» then returns to tarefas, where the script itself runs the save (`criar_registo` in `before_reasoning`, on a word-for-word yes) (delete the test event afterwards).
10. «Qual é o estado da cotação da Farmácias Reunidas do Porto?» : to_conversa, no tool; one sentence sending the rep to the Gestor de Propostas.

Lead buttons (run once from a lead, then check the text saved on it): a message beginning «Pesquisa esta empresa» must reach `pesquisa_de_empresa` (web search, titled sections, no question) and one beginning «Sugere a melhor frota» must reach `sugestao_de_frota` (catalogue prices, titled sections, no question).

## Router descriptions: no "Não inclui ..." lists (found in the draft preview, 2026-11-24)

With «Não inclui …» sentences in the route descriptions, the classifier sent every «Marca reunião …» / «Sugere a melhor frota …» message to the platform's `Inappropriate_Content` route (the reply «Sorry, I can't assist with that»). Those sentences were removed from the descriptions of `to_pipeline`, `to_leads`, `to_emails` and `to_tarefas` (and «preços» from `to_conversa`); the routes then worked. Do not add negative lists to route descriptions. A very short «Sugere a melhor frota para a empresa X» still lands on `Inappropriate_Content` in the draft; the real Lead-button message does not.

## Risks to check before activating

- Event.Location: `LOBA_AC_EstadoSemana`, `LOBA_AC_Reagendar` and `LOBA_AC_CriarTarefa` read or write it in user mode, and the rep needs field access to it: Lobauto's permission set `Agentes_LOBA` grants it, and the week status and the day moves answer for Ricardo on version 9.
- Standard actions are not validated live for Ricardo (Prompt Template User, person-account recipients for the email draft).
- The two Lead-button routes are covered by the published checks as the rep (`assistente-comercial-geral.json`, 15 of 15 on version 9). Of the four buttons, the two fleet ones were clicked in the UI on 2026-11-25; the two «Pesquisar Empresa» ones were not.

## Version 5: vehicles

Published and activated on 2026-11-25. Rollback is version 4. Checked that day on the published agent as the rep (Ricardo Fonseca, CLI alias `ricardoLobauto`): 13 of 13 vehicle conversations and 15 of 15 general ones, each area calling its tool and answering with the org's data, the vehicle and deal lists as cards.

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

## The two lead helpers are prompt templates (2026-11-25)

**What was wrong, live from version 2 (2026-11-24).** The four buttons (Pesquisar Empresa on the lead and the account, Sugerir Frota on the lead and the fleet deal) sent a message through this agent. Its router runs on Salesforce's classifier model, and it sent the Sugerir Frota message to the platform's `Inappropriate_Content` answer whenever the message carried free text after the record's fields, which is what the flow sends once the record has a company research. The fleet suggestion offered to the rep was then «Sorry, I can't assist with that». With an empty research the button worked, which is why the checks of 24 November did not see it. Measured on the published version 4 as the rep: with any research text, 0 of 9 messages reached the suggestion (one of them built from the one real lead that has a stored research).

**The fix, as the owner meant them from the start.** The two helpers are prompt templates, and the buttons call them directly:

| Prompt template (flex) | Inputs                                                                                                  | Grounding                                       | Called by                                                                   |
| ---------------------- | ------------------------------------------------------------------------------------------------------- | ----------------------------------------------- | --------------------------------------------------------------------------- |
| `Pesquisar_Empresa`    | `Empresa`, `Dados` (website, sector, city, in one line), `Consulta` (the words of the web search)       | Salesforce's web search, as a data provider     | Flows `Pesquisar_Empresa` (lead) and `Pesquisar_Empresa_da_Conta` (account) |
| `Sugerir_Frota`        | `Necessidades`, `Pesquisa` (the stored research), `Catalogo` (the fleet catalogue, read at that moment) | None of its own: the caller hands the catalogue | Flows `Sugerir_Frota` (lead) and `Sugerir_Frota_do_Negocio` (fleet deal)    |

- The flows call them with the action type `generatePromptResponse` and read `promptResponse`. The two fleet flows first read the catalogue with the Apex action `ConsultarCatalogoDeFrota`, so models, prices and stock never depend on a model deciding to read them.
- Their source is on the branch `melhorias/cotacao-e-fecho` (`genAiPromptTemplates/`, `flows/`). The older template `Pesquisar_Empresa_na_Web` is untouched: it is tied to the lead's field and cannot serve the account.
- Checked as the rep through the REST action on the lead «Bioportugal», which has a stored research: the research came back with its titles and sources, and the suggestion's models, prices, stock and sums matched the catalogue. **The four buttons still need one click each in the UI** (a screen flow cannot be run from the command line).
- A rep needs Salesforce's permission set Prompt Template User (Ricardo has it).

Two things learned while deploying them:

- A prompt template deployed from source arrives **inactive** unless its file carries `activeVersionIdentifier` (at the top) and `versionIdentifier` (inside `templateVersions`). Deploy once, retrieve it to read the identifier the org gave, add both, deploy again.
- A flow that calls a template only validates once the template is active: templates first, flows second. A template's description is limited to 255 characters.

### In the chat (published as API version 7 on 2026-11-25; never activated, superseded by version 9, which is active)

The areas `pesquisa_de_empresa` and `sugestao_de_frota` now call the same two templates (`generatePromptResponse://Pesquisar_Empresa`, `generatePromptResponse://Sugerir_Frota`), so the chat and the buttons answer alike. The fleet area still reads the catalogue itself, in `before_reasoning`, and hands it to the template.

| Asked in the chat (version 7's script, draft, as the administrator)                             | Result                                         |
| ----------------------------------------------------------------------------------------------- | ---------------------------------------------- |
| «Pesquisa a empresa Bioportugal, do Porto»                                                      | The research, through the template             |
| The buttons' old messages, typed or pasted, without research text                               | Reach their areas and go through the templates |
| «Sugere uma frota de 12 comerciais ligeiros a 48 meses para a Frota Atlântico»                  | **Refused**: «Sorry, I can't assist with that» |
| «Que frota recomendas para a Cimentos do Tejo? 4 pesados a 60 meses»                            | **Refused**                                    |
| «Preciso de uma sugestão de frota…», «Sugestão de frota: …», «Ajuda-me a escolher as viaturas…» | **Refused**                                    |

### The refusal is gone in the script after version 7 (2026-11-25, live as version 9)

Fábio asked for the agent to point the rep to the buttons when it cannot suggest a fleet in the chat. Two additions did that, and the first one also removed the refusal:

1. The description of the route `to_conversa` now also names «um pedido escrito no chat para sugerir, recomendar ou escolher uma frota ou viaturas para uma empresa, que se faz nos botões da lead e do negócio».
2. The area `conversa` answers such a request, and a question about vehicle prices, in one sentence that names the buttons («Sugerir Frota» on the deal, «Sugestões» on the lead).

With the first addition the classifier no longer refuses: the same sentences reach `sugestao_de_frota`, which reads the catalogue and calls the template.

| Asked in the chat (draft, as the administrator, real actions)                                    | Committed script (control)    | With the addition                                             |
| ------------------------------------------------------------------------------------------------ | ----------------------------- | ------------------------------------------------------------- |
| «Sugere uma frota de 12 comerciais ligeiros a 48 meses para a Frota Atlântico»                   | Refused                       | Suggestion from the catalogue (Citan, Vito, Sprinter; totals) |
| «Que frota recomendas para a Cimentos do Tejo? 4 pesados a 60 meses»                             | Refused                       | Suggestion (4 Actros 1851 LS)                                 |
| «Sugere a melhor frota para a Cimentos do Tejo: 4 pesados, 60 meses, orçamento de 600 000 euros» | Refused earlier the same day  | Suggestion, total checked against the budget                  |
| «Sugere uma frota para a Cimentos do Tejo», «Preciso de uma sugestão de frota para…»             | Refused                       | Asks for the kind of fleet and the number of vehicles         |
| «Ajuda-me a escolher as viaturas para a Frota Atlântico»                                         | Refused earlier the same day  | Asks for the kind of fleet and the number of vehicles         |
| «Como está o negócio da Frota Atlântico?»                                                        | Deals area                    | Deals area (unchanged)                                        |
| «Quanto custa um Sprinter 317?»                                                                  | Conversation area, one phrase | **Changed:** the fleet area asks for the kind and the number  |

- Why it works is not known. The sentence gives the classifier a route that names the request, and it then picks the better route (`ir_para_sugestao`); the earlier attempts only reworded the suggestion route itself. A comment above the router says not to remove the sentence.
- The sentence in `conversa` that names the buttons was not reached in these runs: it is the fallback for a request the router does send there.
- Cases: `verificacao/conversas/assistente-comercial-sugestao-em-palavras-livres.json` (eight, with the two controls) and `assistente-comercial-modelos.json`.

### Also in the script after version 7: the script saves, on a word-for-word yes

Found while checking the change above, with simulated actions (nothing written to the org):

- **A task was saved without a yes.** «Marca uma chamada com a Cimentos do Tejo para amanhã às 10h», then «Que viaturas estão reservadas?»: in that second turn the tasks area called the save itself before handing the question on, in 3 of 8 runs on version 7's script (the tasks area is the same as in the live version 5) and in 5 of 5 on the script with only the change above. The model was the judge of the yes.
- **A week item could not be moved to another day.** After «Como vai a minha semana?», «Passa a tarefa 1 para quinta às 10h» and «passa a 1 para quinta às 10h» got the classifier's refusal `Reverse_Engineering`, and «Reagenda a primeira tarefa falhada para quinta às 10h» went to the tasks area. Same on the live version 5 as the rep (3 of 3, read-only).

What changed:

1. **The script decides and runs the two saves** (create a task, meeting or log; move a week item), as the Gestor de Propostas does. `before_reasoning` of `tarefas` and `semana` checks the message against the yes key (the same word-for-word list, plus «marca», «podes marcar», «pode marcar», «sim, marca», «sim, podes marcar», «reagenda», «sim, reagenda») and, in the turn right after a summary, runs `criar_registo` or `reagendar` itself. The model no longer has a tool that creates or moves; `registar_resultado` (the answer to «Estiveste na reunião?») stays as it was.
2. The instructions of the turn come from the script: saved (show the message), not saved (show the reason), a message that is not a simple yes (nothing created; hand on, correct, give up, or prepare again and ask for «sim»).
3. The description of `to_conversa` also names moving a task or meeting of the week to another day. With it the two refused sentences reach `semana` and prepare the move.

Results on the draft, simulated actions (2026-11-25):

| Cases                                              | Result                                                                          |
| -------------------------------------------------- | ------------------------------------------------------------------------------- |
| `assistente-comercial-geral.json` (15)             | 15 of 15                                                                        |
| `assistente-comercial-viaturas.json` (13)          | 13 of 13 (the subject change after a summary no longer saves)                   |
| `assistente-comercial-sugestao-em-palavras-livres` | 8 of 8                                                                          |
| `assistente-comercial-confirmacoes.json` (9, new)  | 6 of 9: see the two open points                                                 |
| Day-move wordings (3)                              | 2 reach `semana`; «Reagenda a primeira tarefa falhada…» still goes to `tarefas` |

**Open, to settle on the published version as the rep (it needs real saves, so Fábio's OK):**

- **A bare «sim» after a task summary was refused by the router** (`Inappropriate_Content`) in 3 of 8 such turns on this script and in **6 of 6 on version 7's script**, always with simulated actions. In that turn the router offers only the route to the tasks area, and the classifier still answers with its own refusal. The saves done as the rep on the live version 5 earlier the same day worked, so this may belong to the simulated summaries; it is not proven either way. When the router refuses, nothing is saved and the rep has to ask again.
- A yes with more words («sim, pode ser, e depois vê-me os emails») does not save, by design. The area then asked for a plain «sim» without preparing the record again (2 of 2 runs), so the next «sim» showed the summary once more and only the one after it saved.
- The saves themselves (a real task, a real move) are not proven on this script: simulated runs show the call, not the record.

### Published as API version 9 and active (2026-11-25)

Version 8 was made by Fábio in Agent Builder and is a copy of version 7 (the two scripts retrieved from the org are identical): a «new version» in Builder copies an existing one. The script described above was published as **version 9** with his OK and activated by him.

Results on the published version 9, as the rep (Ricardo Fonseca), the same evening. No conversation here ends in a yes after a summary, and no task or meeting was created (read back in Salesforce):

| Cases                                                                   | Result                                                                                                     |
| ----------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------- |
| `assistente-comercial-geral.json` (15)                                  | 15 pass                                                                                                    |
| `assistente-comercial-viaturas.json` (13)                               | 13 pass                                                                                                    |
| `assistente-comercial-sugestao-em-palavras-livres.json` (8)             | 8 pass: a fleet suggestion asked in free words comes from the real catalogue, with stock and what to order |
| Moving a week item (3 wordings, up to the summary)                      | 3 reach the week area and show the summary of the move, with the clash warning                             |
| Another subject, or «obrigado», right after a summary (4 conversations) | 4 pass: nothing saved                                                                                      |

Still to prove on the published version, because it needs real records: a save after a bare «sim» (create a task, move an item) and whether the router ever refuses that «sim»; the yes with more words. Fábio created two tasks as the rep on version 8 the same evening, before this script was live.

**What was tried before, on version 7's script, without effect:**

- The proposals agent's router, in the same org and with the same classifier, does **not** refuse the same three sentences (it sends them to its proposals area). So the cause is in this agent's script, not in a filter on the message.
- Six single changes to the draft did not move it (0 or 1 of 6 phrasings each time): a clearer route description; a short, noun-led one like the products route of the Lobite agent; the scope sentence, the welcome text and the agent's description naming the two abilities; the language block as `pt_BR`; removing the system rules about prices and about the buttons' messages; adding the two abilities to the system rule that lists what the agent offers; renaming the two routes like the others and taking «pedidos fora do trabalho comercial» out of the catch-all route.
- Rewording the research route had a cost: «Como está o negócio da Frota Atlântico?» then went to the web research instead of the deals area. The routes in the repo are therefore the ones of version 5, unchanged.
- The classifier does read the system instructions: without the rule about prices, «Quanto custa um Sprinter 317?» moved from the conversation area to the fleet suggestion.
- `assistente-comercial-botao-com-pesquisa.json` keeps the old button message with research text: refused when typed in the chat on version 7's script, and answered by the script after it (3 of 3).

On versions 5 and 7 the fleet suggestion is asked with the buttons; from version 9 it also works in free words in the chat (8 of 8 as the rep on the published agent).

**Tried and rejected the same day: routing with the agent's ordinary model.** Without `model_config` on the router the refused messages got through. The rest of the agent got worse, so the classifier stays:

- The areas stopped calling their tools and answered with invented data: leads («ABC Lda», «XPTO S.A.»), test drives, a week status and emails that do not exist in the org (5 of 5 such questions; the deals area and the two buttons, whose data the script reads itself, kept working). The summary of a task was written without the prepare tool in 4 of 5 conversations.
- In the turn after a task summary, when the rep changed the subject, the router answered itself instead of routing. The turn was then not counted, and a «sim» one message later saved the task. Counting the turn in the router closed that hole, but not the invented answers.
- That run left one task behind for the administrator; it was deleted the same day.

The first run of that experiment looked green (7 of 7) because the cases checked only the route. They now also name the tool each area must call.

### Published as API version 10 and active (2026-11-26)

On version 9, as the rep, a bare «sim» right after a task summary was answered by the router's own refusal 3 times in 4: the classifier had no route for a short answer to a summary. Version 10 adds two routes, each offered only in the turn right after its summary: `confirmar_tarefas` (when `registo_turno == turno`) and `confirmar_semana` (when `reagendar_turno == turno`). Their descriptions list the go-ahead words without quotation marks (the lint's rule R5). On the draft the unchanged script refused 4 of 5 such answers and the new one 1 of 17. Nothing else changed: the script still runs the save itself, and only on a word-for-word yes.

Results on the published version 10, as the rep (Ricardo Fonseca), on 2026-11-26, in one stream:

| Check                                                                                                                     | Result                                                                                 |
| ------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------- |
| «Marca uma chamada com a Cimentos do Tejo para amanhã às Nh», then a bare go-ahead («sim», «ok», «Sim», «OK», «confirmo») | 5 of 5 reached the tasks area and saved; the five records were read back in Salesforce |
| `assistente-comercial-geral.json` (15)                                                                                    | 15 pass                                                                                |
| `assistente-comercial-viaturas.json` (13)                                                                                 | 13 pass                                                                                |
| Another subject, or «obrigado», right after a summary (4 conversations of `assistente-comercial-confirmacoes.json`)       | 4 pass: nothing saved                                                                  |
| «Como vai a minha semana?», then «Passa a tarefa 1 para quinta às 10h»                                                    | The week area shows the summary of the move; the «sim» was not sent (see point 2)      |

Seen in these runs and not changed:

1. **A call was saved as a one-hour meeting twice in five.** The same sentence saved a call task with a reminder for 9h, 10h and 15h, and a meeting from N to N+1 for 14h and 16h. The summary says which it will be before the «sim».
2. **A move picks the item the week status has just asked about, whatever the rep names.** After «Como vai a minha semana?», both «Passa a tarefa 1 para quinta às 10h» and «Passa a chamada com o Vítor Almeida de amanhã para quinta às 10h» prepared the move of the meeting the status had asked about («Reunião de levantamento: frota e manutenção»). The summary names the item, so the rep can refuse. That meeting is demo data, so no «sim» was sent: a move saved after a «sim» is still not proven with a real record on the published agent.
3. **«Passa a tarefa de ligar ao Vítor Almeida da Cimentos do Tejo para quinta» creates a new task** for Thursday instead of moving the existing one: it goes to the tasks area and the summary says «Vou criar a tarefa». The «sim» after it saved (a sixth bare go-ahead).
4. After a yes with more words («sim, pode ser, e depois vê-me os emails») the rep needs two more «sim»: one brings the summary back, the next one saves.
5. «Cria uma proposta para a Frota Atlântico com 3 Sprinter…», typed to this agent, goes to the fleet suggestion (also on the unchanged script, 2 of 3). Proposals belong to the other agent.

The records these runs created (six call tasks and three meetings on Cimentos do Tejo, all created by the rep's session on 2026-11-26) were deleted the same day; nothing created that day is left.

### Published as version 11 and active (2026-11-27)

Only the examples changed: they name the real companies of the reload. Published run as Ricardo, the six case files (50 conversations): 48 pass. `c-correcao` failed 2 of 2: on a Friday the preview of «amanhã» warns that the 28th is a Saturday, and the «sim» after the correction was sent by the platform's filter to `Inappropriate_Content` (nothing saved; `c-sim`, `c-podes-marcar` saved as expected). `c-reagendar-sim` stopped at its own guard: the first item of the week was a demo meeting, so its «sim» was not sent. The two test calls on Secil were deleted after the run.

## Found as the rep on version 5: a call with a client

«Marca uma chamada com a Cimentos do Tejo para amanhã às 10h» answered «Não encontrei «Cimentos do Tejo» nos teus contactos», 4 times in 4 as the rep (as the administrator, in the draft, the same sentence prepared the task). The trace shows why: the model put the client's name in the contact field and left the client empty, and the product's action then looked only among contacts. Not new in version 5. The cure is in the product (`LOBA_AC_CriarTarefa`, version 0.3.0): when nobody has that name, the text is tried as the client, and the deal's decision-maker is the contact. The 0.3.0 source is deployed in Lobauto since 2026-11-25 and the sentence then prepared the task as the rep; an org that has only the released 0.2.0 does not have the fix, and there the rep can name the deal or say «com o Vítor Almeida».

## Lessons for the next agent or the next client

1. **Publish from this repo's folder**, then restore the tracked classes and remove the retrieved files: `sf agent publish` pulls the agent's Apex classes and runtime metadata into the folder.
2. **Never use «new version» in Agent Builder to get a published script live:** it copies an existing version (6 and 8 were such copies). Activate the CLI-published version from the version list. To see what a version holds, retrieve `AiAuthoringBundle:Assistente_Comercial*` into a folder inside the project and compare.
3. **When the classifier router refuses a legitimate request** (`Inappropriate_Content`, `Reverse_Engineering`), name that request in the description of the conversation route, and run a control on the unchanged script. No «Não inclui …» lists.
4. **The script runs the saves, on a word-for-word yes.** With the model as the judge a task was saved after a change of subject in 3 of 8 simulated runs.
5. **A draft run without `--live` invents the actions' outputs:** it proves routes and calls, not records. Real saves are proven on the published agent as the rep.
6. **A control copy for draft runs:** `git worktree add --detach <dir> HEAD`.
7. **Give the classifier a route for the short answer to a summary**, offered only in the turn after that summary, with the go-ahead words listed without quotation marks. Without it a bare «sim» was refused 3 times in 4 on the published agent; with it, 5 of 5 saved.
8. **A scripted «sim» saves whatever the summary named.** Read the summary before a saving check on the published agent: on 2026-11-26 the move the agent prepared was of a demo meeting, not of the test task the message named. A case can carry a guard for this (`only_if` in `run.py`): the «sim» is sent only when the reply before it names the test record.

## Regression

`verificacao/conversas/assistente-comercial-geral.json` (every area with the tool it must call, the write gate of tasks, both button-format messages), `assistente-comercial-viaturas.json`, `assistente-comercial-modelos.json`, `assistente-comercial-sugestao-em-palavras-livres.json` (eight cases, two of them controls) and `assistente-comercial-confirmacoes.json` (what saves and what must not, tasks and day moves), run on the draft and, after publication, on the published agent as the rep.

The Gestor de Propostas has the same kind of router: on its published versions it routed long free-text requests correctly, and its confirmations are guarded by the script.
