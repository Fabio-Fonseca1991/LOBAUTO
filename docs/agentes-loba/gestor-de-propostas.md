# Gestor de Propostas

Lobauto's proposals agent, version 3: it reads proposals, and now also creates and changes them, takes them through approval, records the client's answer and moves the deal. Written for whoever maintains the agents in Lobauto.

Source: `force-app/main/default/aiAuthoringBundles/Gestor_de_Propostas/Gestor_de_Propostas.agent` (`AgentforceEmployeeAgent`, answers in pt-PT, «tu» form). The actions are the LOBA product's (`LOBA_PR_*`, described in the product's `docs/produto/propostas-acoes.md`); what is Lobauto's is the script and the settings in `configuracao.md`.

Status on 2026-11-25: published as version 3 (the product's actions and Lobauto's settings are deployed; `sf agent validate authoring-bundle` 0 errors, `lint_agent.py` 0 findings, draft conversations run). It answers users once the owner activates it; until then version 2, read-only, is the live one.

## What a rep can ask

Fleet deals only (record type Frota B2B), in the stages Proposta / Cotação and Negociação.

| The rep wants to | Example | What happens |
| --- | --- | --- |
| See what a deal can take | «Que viaturas posso propor à Britas do Minho?» | The deal's price book, with price and stock per model |
| Create a proposal | «Cria uma proposta para a Britas do Minho com 3 Vito, a pronto pagamento» | Preview with lines, conditions and total; saved after his yes |
| Change one | «Passa para 4 Vito e põe 6 % de desconto de volume» | Preview of what changes; saved after his yes |
| Set the financing | «Leasing a 48 meses, 20 % de valor residual, 10 000 € de entrada» | The same: preview, then yes |
| Send for approval | «Envia a proposta para aprovação» | Sent at once through Lobauto's approval process. The request is the OK |
| Take it back | «Retira a proposta da aprovação» | Recalled at once |
| Know where the approval is | «O gestor já aprovou?» | The approval history, as it is |
| Present it | «Marca a proposta como apresentada» | Preview, then yes. Lobauto's flow generates the PDF |
| See or generate the PDF | «Mostra-me o PDF» | The newest PDF as a card; generated on request when there is none |
| Record the client's answer | «O cliente aceitou» / «O cliente recusou: preço alto, disse que a Renault fazia menos 8 %» | Preview, then yes. After an acceptance it offers the deal's next stage |
| Move the deal | «Passa o negócio para Negociação», «Fecha como ganho», «Perdemos para a Iveco, por causa do prazo» | Preview, then yes |
| Write deal fields | «Entrega prevista a 15 de janeiro, sinal de 5 000 €» | Preview, then yes |
| See or swap a vehicle | «Que viaturas estão neste negócio?», «Troca a viatura AA-11-BB por outra em stock» | The vehicle on each line; a swap is previewed, then yes |

The approver (Fábio) can ask «Que propostas esperam por mim?» and «Aprova a da Cávado» / «Rejeita, o desconto é alto de mais»: a list of what is assigned to him, a preview of the decision, then his yes.

## How a save works

1. The rep asks. The agent shows what it will write and asks for confirmation. Nothing is saved yet.
2. The rep answers with a plain yes: «sim», «ok», «confirmo», «confirmado», «pode ser», «avança», «isso», «certo» (and «sim, altera», «sim, aprova»). The save runs.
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

| The agent says | Why | What to do |
| --- | --- | --- |
| The deal is not in a stage with proposals | Stage is not Proposta / Cotação or Negociação | Move the deal first («passa o negócio para Proposta / Cotação») |
| The proposal can no longer change | It is in approval, accepted or refused | Take it back from approval, or create a new one |
| It cannot be presented yet, with a list | Lobauto's field «Falta para apresentar» has entries, or the discount is not approved | Fill what is missing, or send for approval |
| A message from Lobauto | A validation rule or flow refused the save | The message is Lobauto's own: fix what it names and ask again |
| Nothing saved after a yes | The yes was not the message right after the preview, or the record changed meanwhile | Ask again; the agent makes a fresh preview |
| «Desculpe, não posso ajudar» to a harmless question | Salesforce's input filter | Start a new conversation |

An administrator can ask why the agent does not offer something: run the self-check (`LOBA_AC_VerificarConfig`, no key) and read `capacidades`, one line per capability with the setting or permission that decides it.

## Routes, subagents, tools

Router: `agent_router` (Salesforce's classifier, it only routes).

| Subagent | For | Tools |
| --- | --- | --- |
| `propostas` | Everything that writes | `catalogo`; previews `rever_criar`, `rever_alterar`, `rever_estado`, `rever_negocio`, `rever_viatura`, `rever_decisao`; `ver_viaturas`, `listar_aprovacoes`; request-is-the-OK `enviar_aprovacao`, `retirar_aprovacao`, `gerar_pdf`; `mostrar_pdf`, `ler_proposta`, `escolher_candidato`, `outro_pedido` |
| `consultas` | Reading | `ler_proposta`, `escolher_candidato`, `comentario_aprovacao`, `listar_propostas`, standard `abrir_registo` and `consultar_registos` |
| `cumprimento` | Greeting | `utilizador_atual` in `before_reasoning`, once per conversation |
| `recusa` | A plain «não» after a preview | None. Clears the pending save |
| `conversa` | Thanks, other topics | None |

The saves are not tools. They are `run` steps in `before_reasoning` of `propostas`, one per kind of save (criar, alterar, estado, negocio, viatura, decisao), each under the same condition: this kind is pending, the preview was in the turn before, and this turn's message is in the yes list. The model never sees the save token (`filter_from_agent`), and every preview tool has its `modo` bound to «rever». After an acceptance is saved, the script asks at once for the preview of the deal's next stage, so the rep's next yes saves that and nothing else. The rules and their reasons are in the product's `docs/produto/propostas-escrita.md`, «The script's safety layer».

## Access

| Permission set | Gives | Who |
| --- | --- | --- |
| `LOBA_Gestor_Propostas` (product) | The nine write actions | Reps and approvers |
| `LOBA_Leitura_Propostas` (product) | List and read proposals | The same |
| `Agentes_LOBA` | `Event.Location`, read on Desconto Comercial, the page `Lobauto_Quote` | The same |
| `Agentes_LOBA_Acesso` | The agent itself | The same |
| `Agentes_LOBA_Testes` | API login | Only the test rep, for the conversation checks |

The page `Lobauto_Quote` matters beyond the agent: Lobauto's flow generates the PDF as the user who presents the proposal, and a failed render is skipped without a message. Until 2026-11-25 every PDF in the org was generated by Fábio; Ricardo had no access to the page.

Objects and fields come from Lobauto's own permission sets (`Comercial_B2B`): checked on 2026-11-25, Ricardo can create and edit Quotes and edit every field the settings name.

## Publish and rollback

```
sf agent validate authoring-bundle --api-name Gestor_de_Propostas --target-org LobautoOrg
sf agent publish authoring-bundle --api-name Gestor_de_Propostas --target-org LobautoOrg --skip-retrieve
```

Activation is the owner's. Rollback: activate the earlier version in Agent Builder (the read-only one), or deactivate the agent; nothing else depends on it.

## Checks

- Script rules: `python specs/conversas/lint_agent.py <the .agent file>` in the product repo.
- Conversations: `verificacao/conversas/gestor-propostas-comercial.json` (single turns, conversations that must not save, conversations that save) and `gestor-propostas-aprovador.json`, run with the product's `specs/conversas/run.py`. The saving stories use the deals «Teste agente · …» (`data/agentes-loba/2-negocios-de-teste.apex`; `3-limpar-negocios-de-teste.apex` removes them and what Lobauto's automation created for them).
- Run the conversations in one or two streams with pauses. Approval and PDF steps only prove themselves on the published agent, as the rep.
