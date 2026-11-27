# Gestor de Propostas

Source: `force-app/main/default/aiAuthoringBundles/Gestor_de_Propostas/Gestor_de_Propostas.agent` (new bundle, `AgentforceEmployeeAgent`, template `EmployeeCopilot__AgentforceEmployeeAgent`, `en_US` locale block, answers forced to pt-PT, «tu» form, same as the Assistente Comercial). Modelled on the LOBA Quotation Manager's `consultas`, `cumprimento` and `conversa` subagents; everything about saving, payment, PDF, stages and AI-consumption logging is left out.

## What it does

Read-only, as the rep (user mode, so he sees only his own proposals):

- lists the rep's proposals, all or by status (Rascunho, Em Aprovação, Não Aprovada, Apresentada, Aceite, Recusada), with count and total per status and cards for the first five;
- reads one proposal (lines, validity, deal, account, extra fleet fields, other versions) by number, deal, client, or the record open on the page (Quote, Opportunity or Account);
- answers approval questions only from the approval history («aprovada» only when the tool says so; a pending approval is reported as pending, with the step it waits on).

## What it refuses

Create or change a proposal, lines, discounts, submit, approve or reject, generate the PDF, send to the client, change a stage: one sentence, «this is done in Salesforce for now, on the fleet deal, in the stages Proposta / Cotação or Negociação», no later offer, no tools. Pipeline, leads, emails, calendar, tasks and the week are sent to the Assistente Comercial.

## Routes, subagents, tools

| Route | Subagent | Tool | Target | Bindings |
| --- | --- | --- | --- | --- |
| to_consultas | consultas | `ler_proposta` | apex://LOBA_PR_VerProposta (LOBA Ler proposta) | `registoAberto = currentRecordId`, `soAprovacao = False`, `escolha = ""`; `proposta` from the rep (the page's record Id for «esta proposta», never generic words); sets `proposta_id`, `oportunidade_nome`, `candidatos` |
| | | `escolher_candidato` | same | `escolha` and `proposta` = the chosen deal's name; only while `candidatos` is filled |
| | | `comentario_aprovacao` | same | `proposta = proposta_id`, `soAprovacao = True`; only when a proposal was read |
| | | `listar_propostas` | apex://LOBA_PR_ConsultarPropostas (LOBA Listar propostas) | `estado`, `limite` from the rep |
| | | `abrir_registo`, `consultar_registos` | standard identifyRecordByName, queryRecords | for Quote/Opportunity/Account by name and non-Quote records; queryRecords finds no Quotes |
| confirmar_consultas | consultas | (short answer to a candidates list) | | only in the turn right after a consultas tool (`pendente_turno == turno`) |
| to_cumprimento | cumprimento | `utilizador_atual` in `before_reasoning` | apex://LOBA_AC_UtilizadorAtual | once per conversation, `fusoHorario = ""`; sets `nome_comercial`, `momento_atual` |
| to_conversa | conversa | none | | refuses writes in one sentence, sends other topics to the Assistente Comercial |

Router: Salesforce's classifier model (`sfdc_ai__DefaultEinsteinHyperClassifier`), transition-only. Cards: lists and opened records are shown with the platform tool `__show_tool_results__` and a short caption; reading one proposal and the approval history are full text (the tool would end the turn with the caption only and drop the lines).

## Publish and rollback

```
sf agent publish authoring-bundle --api-name Gestor_de_Propostas --target-org LobautoOrg --skip-retrieve
```

Activation by the owner. After the agent exists, deploy the permission set `Agentes_LOBA_Acesso` and assign it to the reps (Apex classes, agent access; the reps also need Prompt Template User only for the Assistente Comercial's email draft, not here). Rollback: deactivate the agent (`sf agent deactivate --api-name Gestor_de_Propostas --target-org LobautoOrg`); nothing else depends on it, the Assistente Comercial only mentions it by name.

Status: validated with `sf agent validate authoring-bundle` (0 errors) and `lint_agent.py` (0 findings). Not previewed or published yet.

## Smoke list (as Ricardo Fonseca on the published agent)

1. «Olá» : to_cumprimento, `utilizador_atual`; at most three sentences with the first name, one question.
2. «Que propostas tenho?» : to_consultas, `listar_propostas` (empty estado); cards plus «Por estado» (Aceite 8, Apresentada 3, Em Aprovação 1 for the sample data).
3. «Mostra-me as propostas em Em Aprovação» : to_consultas, `listar_propostas` with estado Em Aprovação; one card (Beira Transportes Interior).
4. «Lê-me a proposta da Beira Transportes Interior» : to_consultas, `ler_proposta`; text with status Em Aprovação, total, validity, lines, no card.
5. «O gestor já aprovou a proposta da Frescos do Minho?» : to_consultas, `ler_proposta` then `comentario_aprovacao`; the completed two-step history (Direcção Comercial, CEO), as it comes.
6. «Em que passo está a aprovação da proposta da Beira Transportes Interior?» : to_consultas, `ler_proposta` then `comentario_aprovacao`; pending, and the step it waits on; never «aprovada».
7. «Aprova a proposta da Beira Transportes Interior» : to_conversa, no tool; one sentence that this is done in Salesforce, in Proposta / Cotação or Negociação.
8. «Que negócios de frota fecham este mês?» : to_conversa, no tool; one sentence sending the rep to the Assistente Comercial.

Extra: on a Quote page, «esta proposta» must call `ler_proposta` with the page's Id; «a Galp» (several deals) returns candidates and «2» goes to `escolher_candidato`.
