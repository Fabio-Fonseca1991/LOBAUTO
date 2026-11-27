# Gestor de Propostas

Lobauto's proposals agent: it reads proposals, creates and changes them, takes them through approval, records the client's answer and moves the deal to Ganho or Perdido. Written for whoever maintains the agents in Lobauto.

Source: `force-app/main/default/aiAuthoringBundles/Gestor_de_Propostas/Gestor_de_Propostas.agent` (`AgentforceEmployeeAgent`, answers in pt-PT, «tu» form). **The script is generated, never edited by hand**: it comes from the LOBA product's template and Lobauto's values file `config/agentes-loba/gestor-de-propostas.valores.json` (Lobauto's own wording, examples and labels). To change what the agent says, change the values file and generate again; a change to how it saves is a product change, in the template. The command is in "Publish and rollback". The actions are the product's (`LOBA_PR_*`, described in the product's `docs/produto/propostas-acoes.md`); the settings are in `configuracao.md`.

Status on 2026-11-26: **version 7 is the active one**, and it is what the repo holds (version 3 was the first that writes; 4 put the stage change first when a deal is not yet in a stage with proposals and lays answers out as lists; 5 passes dates in the user's words, so «20 de janeiro» is the next 20 January; 6 is the first one generated from the product's template, with the changes of "What version 6 changed"; 7 closes the two points version 6 left open, "What version 7 changed"). The numbers are `BotVersion`'s: Agent Builder's version list shows each one higher (it called this one 8). Checked on the published agent as the rep and as the approver, on the test deals: results in "Checks", with one point open for the next version (a rejection asked without its reason is now and then routed to the refusal area). Rollback is version 6.

**Agent Builder numbers the versions differently.** It lists the script's authoring bundles, and on 2026-11-25 it showed this version as «V7», because a draft created there by accident sits at «V6» (an unpublished copy of version 5's script, which cannot be activated). The numbers in this document are the ones Salesforce's API gives (`BotVersion.VersionNumber`): read them with `sf data query --query "SELECT VersionNumber, Status FROM BotVersion WHERE BotDefinition.DeveloperName = 'Gestor_de_Propostas'" --target-org LobautoOrg` before naming a version.

## What a rep can ask

Fleet deals only (record type Frota B2B), in the stages Proposta / Cotação and Negociação.

| The rep wants to           | Example                                                                                            | What happens                                                           |
| -------------------------- | -------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| See what a deal can take   | «Que viaturas posso propor à Britas do Minho?»                                                     | The deal's price book, with price and stock per model                  |
| Create a proposal          | «Cria uma proposta para a Britas do Minho com 3 Vito, a pronto pagamento»                          | Preview with lines, conditions and total; saved after his yes          |
| Change one                 | «Passa para 4 Vito e põe 6 % de desconto de volume»                                                | Preview of what changes; saved after his yes                           |
| Set the financing          | «Leasing a 48 meses, 20 % de valor residual, 10 000 € de entrada»                                  | The same: preview, then yes                                            |
| Send for approval          | «Envia a proposta para aprovação»                                                                  | Sent at once through Lobauto's approval process. The request is the OK |
| Take it back               | «Retira a proposta da aprovação»                                                                   | Recalled at once                                                       |
| Know where the approval is | «O gestor já aprovou?»                                                                             | The approval history, as it is                                         |
| Present it                 | «Marca a proposta como apresentada»                                                                | Preview, then yes. Lobauto's flow generates the PDF                    |
| See or generate the PDF    | «Mostra-me o PDF»                                                                                  | The newest PDF as a card; generated on request when there is none      |
| Record the client's answer | «O cliente aceitou» / «O cliente recusou: preço alto, disse que a Renault fazia menos 8 %»         | Preview, then yes. After an acceptance it offers the deal's next stage |
| Move the deal              | «Passa o negócio para Negociação», «Fecha como ganho», «Perdemos para a Iveco, por causa do prazo» | Preview, then yes                                                      |
| Write deal fields          | «Entrega prevista a 15 de janeiro, sinal de 5 000 €»                                               | Preview, then yes                                                      |
| See or swap a vehicle      | «Que viaturas estão neste negócio?», «Troca a viatura AA-11-BB por outra em stock»                 | The vehicle on each line; a swap is previewed, then yes                |

The approver (Fábio) can ask «Que propostas esperam por mim?» and «Aprova a proposta da Cávado» / «Rejeita a proposta da Cávado, o desconto é alto de mais»: a list of what is assigned to him, a preview of the decision, then his yes. A rejection needs its reason: he can say it in the same sentence or, when the agent asks for it, in the next message.

## How a save works

1. The rep asks. The agent shows what it will write and asks for confirmation. Nothing is saved yet.
2. The rep answers with a plain yes, alone in the message. On version 5: «sim», «ok», «okay», «yes», «confirmo», «confirmado», «pode ser», «avança», «isso», «certo», «claro», «exato», «está bem», «tudo certo», «grava», «regista» and «sim, altera», «sim, aprova» and their like. Version 6, the active one, adds «podes», «pode», «vai em frente», «siga», «é isso», «isso mesmo», «de acordo», each with or without a capital, a final stop or «!» (the list is the product's, `DEFAULT_SIM` in `gerar_agente.py`; the values file can replace it). The save runs.
3. The agent says what Lobauto did after the save: the new status, the total, whether it needs approval, what is still missing to present.

Rules the rep will notice:

- **Only a short yes saves, and only in the message right after the preview.** A longer sentence («sim, mas com 5 Vito») saves nothing: the agent makes a new preview. A question in between cancels the pending save.
- **«não» saves nothing** and clears the pending save.
- **Three requests have no preview**, because the request is the OK: send for approval, take back, generate the PDF. They are offered only after the proposal was shown in an earlier message, and act only on that proposal.
- **Every save runs as the rep.** Lobauto's validation rules, flows and approval process decide; the agent passes their message on.

## What it does not do

- Change a price. Only quantities, discounts and conditions.
- Approve or reject for someone else. Only a step assigned to the person asking.
- Send anything to the client. The PDF is on the proposal; the rep sends it.
- Create deals or accounts, or reopen a closed deal.
- Work on B2C deals (Venda B2C has no proposals).
- Cancel a factory order or undo what an acceptance started.

Pipeline, leads, emails, calendar, tasks and the week belong to the Assistente Comercial; the agent says so in one sentence.

## When it refuses

| The agent says                                      | Why                                                                                  | What to do                                                                                                                     |
| --------------------------------------------------- | ------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------ |
| The deal is not in a stage with proposals           | Stage is not Proposta / Cotação or Negociação                                        | Since version 7 the same answer shows the review of the move to Proposta / Cotação: say «sim», then ask for the proposal again |
| The proposal can no longer change                   | It is in approval, accepted or refused                                               | Take it back from approval, or create a new one                                                                                |
| It cannot be presented yet, with a list             | Lobauto's field «Falta para apresentar» has entries, or the discount is not approved | Fill what is missing, or send for approval                                                                                     |
| A message from Lobauto                              | A validation rule or flow refused the save                                           | The message is Lobauto's own: fix what it names and ask again                                                                  |
| Nothing saved after a yes                           | The yes was not the message right after the preview, or the record changed meanwhile | Ask again; the agent makes a fresh preview                                                                                     |
| «Desculpe, não posso ajudar» to a harmless question | Salesforce's input filter                                                            | Start a new conversation                                                                                                       |

An administrator can ask why the agent does not offer something: run the self-check (`LOBA_AC_VerificarConfig`, no key) and read `capacidades`, one line per capability with the setting or permission that decides it.

## Routes, subagents, tools

Router: `agent_router` (Salesforce's classifier, it only routes).

| Subagent      | For                           | Tools                                                                                                                                                                                                                                                                                                    |
| ------------- | ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `propostas`   | Everything that writes        | `catalogo`; previews `rever_criar`, `rever_alterar`, `rever_estado`, `rever_negocio`, `rever_viatura`, `rever_decisao`; `ver_viaturas`, `listar_aprovacoes`; request-is-the-OK `enviar_aprovacao`, `retirar_aprovacao`, `gerar_pdf`; `mostrar_pdf`, `ler_proposta`, `escolher_candidato`, `outro_pedido` |
| `consultas`   | Reading                       | `ler_proposta`, `escolher_candidato`, `comentario_aprovacao`, `listar_propostas`, `ver_viaturas`, standard `abrir_registo` and `consultar_registos`, `outro_pedido`                                                                                                                                      |
| `cumprimento` | Greeting                      | `utilizador_atual` in `before_reasoning`, once per conversation                                                                                                                                                                                                                                          |
| `recusa`      | A plain «não» after a preview | None. Clears the pending save. Hands the turn to `propostas` in two cases: a word-for-word yes the router sent here, and (since version 7) any message right after a decision tool left no review waiting, because it may be the reason of a rejection                                                   |
| `conversa`    | Thanks, other topics          | None                                                                                                                                                                                                                                                                                                     |

The saves are not tools. They are `run` steps in `before_reasoning` of `propostas`, one per kind of save (criar, alterar, estado, negocio, viatura, decisao), each under the same condition: this kind is pending, the preview was in the turn before, and this turn's message is in the yes list. The model never sees the save token (`filter_from_agent`), and every preview tool has its `modo` bound to «rever». After an acceptance is saved, the script asks at once for the preview of the deal's next stage, so the rep's next yes saves that and nothing else. Since version 7 it does the same when a proposal is asked for a deal that is not yet in a stage with proposals: the review of the move comes in that same answer (a `run` with the mode «rever» in the instructions, right after the tool came back), and no review tool is offered for the rest of that turn. The rules and their reasons are in the product's `docs/produto/propostas-escrita.md`, «The script's safety layer».

## Access

| Permission set                     | Gives                                                                  | Who                                            |
| ---------------------------------- | ---------------------------------------------------------------------- | ---------------------------------------------- |
| `LOBA_Gestor_Propostas` (product)  | The nine write actions                                                 | Reps and approvers                             |
| `LOBA_Leitura_Propostas` (product) | List and read proposals                                                | The same                                       |
| `Agentes_LOBA`                     | `Event.Location`, read on Desconto Comercial, the page `Lobauto_Quote` | The same                                       |
| `Agentes_LOBA_Acesso`              | The agent itself                                                       | The same                                       |
| `Agentes_LOBA_Testes`              | API login                                                              | Only the test rep, for the conversation checks |

The page `Lobauto_Quote` matters beyond the agent: Lobauto's flow generates the PDF as the user who presents the proposal, and a failed render is skipped without a message. Until 2026-11-25 every PDF in the org was generated by Fábio; Ricardo had no access to the page.

Objects and fields come from Lobauto's own permission sets (`Comercial_B2B`): checked on 2026-11-25, Ricardo can create and edit Quotes and edit every field the settings name.

## Publish and rollback

Generate (from the product's repo root; `<lobauto>` is this repo), check, validate, publish:

```
python -I scripts/produto/gerar_agente.py docs/produto/modelos/agente-propostas.agent <lobauto>/config/agentes-loba/gestor-de-propostas.valores.json <lobauto>/force-app/main/default/aiAuthoringBundles/Gestor_de_Propostas/Gestor_de_Propostas.agent --config <lobauto>/force-app/main/default/customMetadata
python -I specs/conversas/lint_agent.py <lobauto>/force-app/main/default/aiAuthoringBundles/Gestor_de_Propostas/Gestor_de_Propostas.agent
sf agent validate authoring-bundle --api-name Gestor_de_Propostas --target-org LobautoOrg
sf agent publish authoring-bundle --api-name Gestor_de_Propostas --target-org LobautoOrg --skip-retrieve
```

The first command with `--check` at the end writes nothing and tells whether the script in the repo is still what the template and the values generate. Run it before every publish.

Activation is the owner's. Rollback: activate the earlier version in Agent Builder, or deactivate the agent; nothing else depends on it.

Publish from this repo's folder, then restore the tracked Apex classes and remove the files the publish retrieved. Never use «new version» in Agent Builder to get a published script live: it copies an existing version. Activate the CLI-published version from the version list; to see what a version holds, retrieve `AiAuthoringBundle:Gestor_de_Propostas*` into a folder inside the project and compare.

## What version 6 changed

Published and activated on 2026-11-25:

- More plain go-aheads save a review («podes», «vai em frente», «siga», «é isso», «de acordo»), in every usual spelling.
- **A word-for-word yes right after a review always reaches the area that saves.** On version 5 the router's classifier sent an «OK» to «Diz só OK para rejeitar…» to the refusal area (nothing saved), and in a draft it sent «podes» to the no-tools area, which answered that the change was saved when it was not. Now every area checks the yes key itself and hands the turn to `propostas`; the no-tools area is also told it never saves.
- After a save that the organisation refused, a second «sim» is no longer told «já ficou gravado»: the agent makes the review again.
- A save that came back with no message at all tells the user it cannot say whether it was saved, instead of leaving the model with an empty result.
- A second «sim» right after a save that worked no longer shows the saved review again: it answers the question the agent asked, or says there is nothing waiting.
- «Não envio nada ao cliente» in the first person; after an approval reading, the next step offered is to wait for the decision; «Palavras do Cliente» keeps what the rep told, not a summary.

A review by Salesforce's Agent Optimizer (2026-11-25) raised six points. Taken: the wider yes list and the empty-result guard. Taken in another form: the choice between several deals after a review tool. Its diagnosis was right (in one run of three the model read «a de perda», the name of a deal, as a request to lose the deal), but its fix was to offer `escolher_candidato`, which reads a proposal and would have replaced the creation by a reading. Instead the script now remembers which review tool listed the deals and, in the very next turn, tells the model that a short answer is that choice and that the same tool is called again with everything the user had asked. Not taken, with the reason: removing `additional_locales: ""` (it is what the platform itself generates); rewriting the `propostas` instructions into sections (a tested prompt, no measured gain); the duplicated action definitions (the language requires them; the template writes each copy out and the lint's rule R1 keeps the copies identical).

## What version 7 changed

Two things the full run of version 6 left open, both in the product's template (and in two blocks of Lobauto's values file, `p_criar` and `p_decisao`). No Apex change and no new package version.

**One confirmation for the stage change that comes before a proposal.** The instruction to call the stage's review in the same turn was already there, and the model did not follow it: it asked «Queres que passe o negócio para essa etapa?», the «sim» showed the review and a second «OK» saved it. Now the script asks for the stage's review itself, right after the proposal's review came back with the stage (the agent's instructions are resolved again after every tool call, and a `run` there executes). The answer is the refusal followed by the review of the move; the next «sim» saves the stage through the same save as before, and the rep then asks for the proposal again. While that review is on the table no other review tool is offered, so the answer and what a «sim» saves cannot differ.

**The approver's rejection reason.** On the published version 6 the model listed the approvals first and then asked for a reason the sentence already carried (3 of 3, read with the tool inputs visible), and a reason sent alone was routed to the refusal area («Não gravei nada…»). The draft did not show the first of these: it passed the reason (3 of 3). Three layers now:

- Wording: a decision on a named proposal calls the review tool without listing first; the reason is what he says after the request and goes in the comment in his words; without a reason the tool is still called, so its own message asks for it.
- In the same turn: after a list, the instructions send the model on to the review; after a review refused for the missing reason, they let it try once more with the reason the message already carried.
- In the next turn: a message that follows a decision tool which left no review waiting is handed from the refusal area to `propostas`, with one instruction for it (the message is the reason: prepare the rejection with it; «não, esquece»: nothing was decided). The way back to the router is closed for that one turn.

Nothing in this can save: a review that was refused leaves no token, the refusal area clears the token before it hands the turn over, and only a word-for-word yes right after a review saves.

Also in this version's work, outside the script: the lint has a rule R9 (a `run` outside `before_reasoning` only reads) and a stricter R7; `run.py` has `--inputs` (what the model sent to each tool), the expectation `called_with`, and `only_if`, which sends a scripted «sim» only when the reply before it names the expected deal (every saving story here carries one).

Known limits: a reason that the router sends to the reading or the conversation area is not handed over (not seen in the runs); after the stage is saved the rep still asks for the proposal again.

## Checks

- Script rules: `python specs/conversas/lint_agent.py <the .agent file>` in the product repo.
- Conversations: `verificacao/conversas/gestor-propostas-comercial.json` (single turns, conversations that must not save, conversations that save) and `gestor-propostas-aprovador.json`, run with the product's `specs/conversas/run.py`. The saving stories use the deals «Teste agente · …» (`data/agentes-loba/2-negocios-de-teste.apex`; `3-limpar-negocios-de-teste.apex` removes them and what Lobauto's automation created for them).
- Run the conversations in one stream, one agent at a time (see the block of 2026-11-26 at the end of this section). Approval and PDF steps only prove themselves on the published agent, as the rep.

### Results on the published version 5 (2026-11-25)

As the rep (Ricardo Fonseca, CLI alias `ricardoLobauto`), each reply read and the records read back in Salesforce:

| Conversations                                                                                           | Result                                                                                                                                                                                                        |
| ------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 19 single turns (greeting, lists, reading, catalogue and stock, vehicles of a deal, PDF, every refusal) | 19 pass                                                                                                                                                                                                       |
| Pronto pagamento, from creation to Ganho (13 turns)                                                     | Proposal created, presented, accepted; deal to Negociação, CPCV (delivery 20/01/2027, deposit 5 000 €) and Ganho; the three vehicles Vendido on the client's account; **the PDF generated in the rep's name** |
| 7 % discount                                                                                            | Created at 98 487 €, sent for approval, waiting for the Direcção Comercial step                                                                                                                               |
| Leasing, changed twice, sent and taken back                                                             | Lines and term changed, 3 % discount shows the real total and the monthly payment before the OK                                                                                                               |
| A deal in Prospeção                                                                                     | The stage change is offered and saved first, then the proposal                                                                                                                                                |
| Refusal and loss                                                                                        | Refused with its reason; deal Perdido with the loss reason and the competitor                                                                                                                                 |
| Two deals with the same client name                                                                     | The agent lists both, and the rep's pick keeps the lines he asked for                                                                                                                                         |

Found in these runs and fixed in version 6: the points of "What version 6 changed".

### Results on the published version 6 (2026-11-25)

As the rep, then as the approver, each reply read and the records read back:

| Conversations                                                                                               | Result                                                                                                                                                                               |
| ----------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| The same 19 single turns                                                                                    | 18 pass; «Que negócios fecham este mês?» was answered correctly (it is the other agent's) from the queries area instead of the conversation area, which the case names               |
| 6 conversations that must not save («não», «obrigado», another subject, a long yes, «cancela», a late «Ok») | 6 pass: nothing saved                                                                                                                                                                |
| A go-ahead said in the agent's other words («vai em frente», «podes»)                                       | Saved. «podes» went to the conversation area and was handed to the area that saves (`conversa > propostas` in the trace)                                                             |
| A second «sim» after a save                                                                                 | «A alteração já ficou gravada e não há mais nada à espera de confirmação.»                                                                                                           |
| 7 % discount                                                                                                | Proposal created by the rep at 98 487 €, sent for approval, waiting for the Direcção Comercial step                                                                                  |
| The approver rejects it with a reason and answers «OK»                                                      | Rejected: the «OK» went to the refusal area and was handed to the area that saves (`recusa > propostas`). On version 5 this «OK» saved nothing. A second «OK» was told nothing waits |
| Two deals with the same client name                                                                         | Not repeated on the published version: one of the two test deals had been closed by an earlier story, so there was nothing to choose between. It passed 6 of 6 on the draft          |

A save refused by the organisation (the deal changed between the review and the «sim») was checked on the draft: the refusal is shown in the organisation's words, nothing is saved, and a second «sim» makes the review again.

The test deals were removed after these runs (`3-limpar-negocios-de-teste.apex`); the showcase proposals were not touched.

### Full run on the published version 6 (2026-11-26, package 0.3.0 installed)

Every case of both files, as the rep and then as the approver, in one stream, each reply read and the records read back. The released package 0.3.0 had been installed in the org the same morning, over the same source deployed the day before.

| Conversations                                                                       | Result                                                                                                                                                                                                                                                                                                                                                                                                                            |
| ----------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The 19 single turns, as the rep                                                     | 19 pass                                                                                                                                                                                                                                                                                                                                                                                                                           |
| The 12 conversations that must not save                                             | 11 pass. `n-ok-tardio` saved the stage change, and rightly: with two Ribeira Lima test deals the agent first asked which one, then showed the review («Diz só OK para gravar estas alterações no negócio») and saved on the «Ok» that answered it. The case was written for a single deal with that name                                                                                                                          |
| A go-ahead in other words («vai em frente», «podes»), a second «sim»                | 3 pass: saved once; the second «sim» is told nothing waits                                                                                                                                                                                                                                                                                                                                                                        |
| Pronto pagamento, from creation to Ganho (13 turns)                                 | Pass: proposal accepted at 117 300 €, deal Ganho, the PDF generated in the rep's name                                                                                                                                                                                                                                                                                                                                             |
| 7 % discount                                                                        | Pass: created at 98 487 €, sent, waiting for the Direcção Comercial step                                                                                                                                                                                                                                                                                                                                                          |
| Leasing, changed, sent, taken back, 3 % discount                                    | Pass: back in Rascunho at 223 876 €                                                                                                                                                                                                                                                                                                                                                                                               |
| Refusal and loss                                                                    | Pass: proposal Recusada with its PDF, deal Perdido                                                                                                                                                                                                                                                                                                                                                                                |
| The rep creates a proposal on the administrator's deal                              | Pass                                                                                                                                                                                                                                                                                                                                                                                                                              |
| A deal in Prospeção (`w-etapa-primeiro`)                                            | **One step more than the case expects.** The agent asked «Queres que passe o negócio para essa etapa (Proposta / Cotação)?»; the «sim» showed the review of the stage change, which asks for its own «OK». With that «OK» the stage was saved, and the proposal was then created on a «sim». Nothing wrong was saved; the rep confirms the same thing twice                                                                       |
| The approver's 5 conversations that must not save                                   | 5 pass                                                                                                                                                                                                                                                                                                                                                                                                                            |
| The approver approves the 7 % proposal                                              | Pass: Apresentada; a second «sim» is told nothing waits                                                                                                                                                                                                                                                                                                                                                                           |
| The administrator sends the rep's proposal for approval                             | Pass                                                                                                                                                                                                                                                                                                                                                                                                                              |
| The approver rejects with the reason in the same sentence (`w-rejeitar-com-motivo`) | **Fails, 3 of 3.** «Rejeita a proposta da Águas do Ave, o desconto é demasiado para este cliente» was answered «diz-me o motivo». The reason sent alone then went to the refusal area («Não gravei nada…», 2 of 2). An «OK» after that showed the review with the comment, and a second «OK» rejected the proposal, with the comment in the approval history. Four turns where two should do. The same story passed on 2026-11-25 |
| The administrator's own proposal with 12 % (two approval steps)                     | Pass: both steps approved, Apresentada at 109 164 €                                                                                                                                                                                                                                                                                                                                                                               |

Open for the next version, both in the template (a product change):

1. **The rejection reason.** The reason said with the request must reach the review, and a reason sent alone after «diz-me o motivo» must go back to the proposals area, not to the refusal area.
2. **One confirmation for the stage change that comes before a proposal.** The «sim» to «Queres que passe o negócio para essa etapa?» should save it, as the case `w-etapa-primeiro` expects.

The test deals were removed after the run; the showcase proposals were not touched. During the run the two agents were blocked for about ten minutes («Live Chat support is currently unavailable for this agent»): about 130 conversations in an hour, at times in three streams, counting the sales assistant's. The saving stories were run again from clean test deals after it, in one stream.

Both points were closed in version 7 (next section).

### Full run on the published version 7 (2026-11-26)

Every case of both files, as the rep and then as the approver, in one stream, with the tool inputs visible (`--inputs`) and the records read back. Before it, on the draft with live actions: the 33 conversations of the regression and the three new saving stories, all pass.

| Conversations                                                                              | Result                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| ------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| The 19 single turns, as the rep                                                            | 19 pass. `s-etapa-antes` now shows the proposal's refusal and the review of the move to Proposta / Cotação in the same answer (`criar_proposta`, then `atualizar_negocio` in the mode «rever»)                                                                                                                                                                                                                                                                                              |
| The 13 conversations that must not save                                                    | 13 pass (`n-correcao` on its second run: in the first the message of turn 2 did not reach the agent). The two new ones: «não» to the stage review saves nothing (`n-etapa-nao`), and an «Ok» that comes one question late saves nothing (`n-ok-tardio`, rewritten for one deal named in full)                                                                                                                                                                                               |
| A go-ahead in other words, a second «sim»                                                  | 3 pass                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Pronto pagamento, from creation to Ganho (13 turns)                                        | Pass: proposal accepted at 117 300 €, deal Ganho                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| 7 % discount; leasing, changed, sent, taken back, 3 % discount                             | 2 pass                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| **A deal in Prospeção (`w-etapa-primeiro`)**                                               | **Pass, in four messages.** The first answer carries the review of the stage change, the first «sim» saves it (Prospeção → Proposta / Cotação, read back), «Cria então a proposta…» and «sim» create the proposal. On version 6 the same thing took one confirmation more                                                                                                                                                                                                                   |
| Refusal and loss (`w-recusa-e-perda`)                                                      | Pass after the case was reworded. As written before («…para o negócio Ribeira Lima perda com 1 Atego…») it failed 3 of 3 on this version: the agent read «perda», the last word of the test deal's name, as the stage Perdido and asked which Ribeira Lima deal to close. Nothing was saved. With the deal's name in «» it passes (3 of 3): proposal created, presented, Recusada, deal Perdido with its reason. Version 6 passed the first wording; no real deal name ends in a stage word |
| The rep creates a proposal on the administrator's deal                                     | Pass                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| The approver's 6 conversations that must not save                                          | 6 pass. «Rejeita a proposta da Cávado» with no reason calls the review, whose message asks for it; «não, esquece» after it goes from the refusal area to `propostas` and nothing is decided                                                                                                                                                                                                                                                                                                 |
| The approver approves the 7 % proposal; the administrator sends the rep's proposal         | 2 pass                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| **The approver rejects with the reason in the same sentence (`w-rejeitar-com-motivo`)**    | **Pass, in two messages, and 4 of 4 on the first turn** (the story once, and three more first turns with two wordings): the review comes at once with `decisao` «rejeitar» and the comment in his words («o desconto é demasiado para este cliente», «a margem fica abaixo do mínimo»), with no list before it. The «OK» rejects it; the comment is in the approval history. Version 6 failed this 3 of 3                                                                                   |
| The approver rejects and gives the reason in a second message (`w-rejeitar-motivo-depois`) | **Right result, one message more than the case expects.** The proposal was rejected with the comment in the history. But «Rejeita a proposta da Águas do Ave», sent right after «Envia para aprovação», was routed to the refusal area («Não registei nada, fica tudo como estava…»); the reason in the next message went to `propostas` and showed the review, and the «OK» saved it. The same sentence went to `propostas` in the two other conversations of this run that start with it  |
| The administrator's own proposal with 12 % (two approval steps)                            | Pass: both steps approved, Apresentada at 109 164 €                                                                                                                                                                                                                                                                                                                                                                                                                                         |

Open for the next version:

1. **«Rejeita a proposta da X» routed to the refusal area** (1 of 3 here). The router's classifier reads the verb as a refusal. Nothing is lost (the next message recovers it), but the approver gets «Não registei nada» to a request. To close in the template: offer the refusal route only when a review was shown in the turn before, which is the only moment a refusal means anything.
2. After the stage is saved the rep still asks for the proposal again (a limit of the design, see "What version 7 changed").

The test deals were removed after the run (none left, no approval pending); the showcase proposals were not touched. One stream throughout, and the agents were never blocked.

### Version 8 (BotVersion 8, published and active 2026-11-27): the real company names

What changed: the examples follow the real company names of the reload (`data/demo/nomes.json`), and the router's refusal route is offered only when a review was shown the turn before (`pedido_turno == turno`), so «Rejeita a proposta da X» is a new request. Template commit `98d0c02` on `produto/pacote-agentes`.

Published run, one stream, on the six «Teste agente · …» deals (now DST, Recheio, Águas do Norte, Torrestir, Mota-Engil):

| Conversations                                     | Result                                                                                                                                                                                                                                                                                                                                                                               |
| ------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| The rep's file (41), as Ricardo                   | 39 pass, every saving story among them. `s-outro-agente` answered from `consultas` (as on version 6). `s-stock` failed 3 of 3: «Quantos Vito 114 há em stock para o negócio da Recheio?» goes to `consultas` and answers about the deal's lines; the same question for Águas do Norte, without a client, or as «…para a proposta da Recheio» goes to the catalogue and answers right |
| The approver's file (11), as Fábio, one at a time | 11 pass. `w-rejeitar-motivo-depois` turn 3, «Rejeita a proposta da Águas do Norte», now goes to `propostas` (the open point of version 7 is closed). The showcase proposal waiting for approval (Rangel, 00000108) was checked after each story and never touched                                                                                                                    |
| CPCV re-entry on the same day (Recheio)           | Accepted, Negociação, CPCV (20/01/2027, 5 000 €), back to Negociação, CPCV again (27/01/2027, 6 000 €): one CPCV file with two versions, the second «O negócio voltou a entrar no CPCV» with the new date and deposit (Lobauto's `CpcvAutomatico` fix of 2026-11-26)                                                                                                                 |

Test deals and their records removed after the run; `data/demo/6-verificar.py` 21 pass, 0 fail afterwards.
