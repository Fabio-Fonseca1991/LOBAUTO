# LOBA agents in Lobauto: configuration layer

The LOBA product reads its per-client words from records of the custom metadata type `LOBA_Config_Org__mdt` (field `LOBA_Valor__c`, text 255; lists are separated by `;`, no spaces; a blank value counts as no record and the code default applies). The reader is `LOBA_AC_Config`. The type was already in Lobauto with no records; these files add them. Nothing in Lobauto's own metadata is changed.

Deploy: `sf project deploy start --manifest manifest/agentes-loba.xml --target-org LobautoOrg` (33 components since the writing side: 31 settings and 2 permission sets; dry-run validated on 2026-11-25 with `NoTestRun`).

## Keys

All values verified with read-only queries and describes against LobautoOrg on 2026-11-24.

| Key | Value in Lobauto | Meaning in the code | How verified |
| --- | --- | --- | --- |
| `Campo_Valor` | `Amount` | Field that holds a deal's value (checked against the schema, falls back to Amount). | 29 of 30 opportunities carry Amount; the one without is a Frota_B2B deal in Proposta / Cotação. |
| `Etapa_Qualificar` | `Qualificação` | Stage that plays "qualify". Only the test data builder reads it. | Stage exists in both record types. |
| `Etapa_Demo` | `Proposta de Valor` | Stage that plays "demonstration". Only the test data builder reads it. Lobauto has no demonstration stage; the nearest is the value presentation (Frota_B2B only). | Stage picklist. Blank is not possible: the reader skips a blank and falls back to the default `Demonstration`, which does not exist here. |
| `Etapa_Proposta` | `Proposta / Cotação` | The proposal stage. Key stage for email urgency and tagged "(fase de proposta)" in the pipeline-by-stage line. | Stage picklist; 3 deals there. Venda_B2C has no such stage (see limits). |
| `Etapa_Negociar` | `Negociação` | The negotiation stage. Key stage for email urgency. | Stage picklist; used by both record types. |
| `Tipos_Registo` | `Frota_B2B;Venda_B2C` | Opportunity record types the pipeline lists show (by name or developer name). | Both active on Opportunity. |
| `Papel_Decisor` | `Decision Maker` | Contact role that marks the decision-maker (deal summary, calendar, email priority). | Valid `OpportunityContactRole.Role` value (active). |
| `Tipo_Cliente` | `Customer - Direct` | `Account.Type` that makes a sender an existing client (email priority). | 8 Business_Account accounts have it. `Customer - Channel` also exists but nothing uses it. Person Accounts have no Type. |
| `Horario_Empresa` | `Default` | Business Hours whose holidays count in the week plan. | The only Business Hours (active, default, Europe/Lisbon). |
| `Campos_Extra_Oportunidade` | `TipoDeFrotaPretendido__c;DimensaoDaFrota__c;ModalidadeDeFinanciamento__c;PrazoContratoMeses__c;DescontoComercial__c;DescontoDeVolume__c;EstadoDaAprovacao__c;FaltaParaCPCV__c;DataCPCV__c` | Extra Opportunity fields shown to the agent (new key, read by another lane). | All nine exist with this exact spelling (describe). 185 characters, within 255: no `_2` continuation needed. |
| `Campos_Extra_Proposta` | `Modalidade__c;PrazoMeses__c;Mensalidade__c;DescontoDeVolume__c;ValorDeEntrada__c;PercentagemResidual__c` | Extra Quote fields (new key). | All six exist (describe). 103 characters. |

### Keys of the writing side (Gestor de Propostas, version 3)

Read by the product's write actions (`LOBA_PR_*`). A blank key switches its capability off; the self-check's `capacidades` shows which.

| Key | Value in Lobauto | What it decides |
| --- | --- | --- |
| `Tipos_Registo_Com_Proposta` | `Frota_B2B` | Deals that can have proposals. Venda B2C is refused. |
| `Etapas_Com_Proposta` | `Proposta / Cotação;Negociação` | Stages in which a proposal can be created or changed. |
| `Campos_Condicoes_Proposta` | `Modalidade__c;PrazoMeses__c;PercentagemResidual__c;ValorDeEntrada__c;ExpirationDate` | Quote fields the rep can set by words while the proposal can change. |
| `Campos_Proposta_Apos_Apresentar` | `AprovacaoDoBancoRecebida__c` | Quote fields that can still be written after presenting. |
| `Campos_Recusa_Proposta` | `MotivoDaRecusa__c;PalavrasDoCliente__c` | Where a refusal's reason and the client's words go. |
| `Campo_Desconto_Proposta` | `DescontoDeVolume__c` | The proposal's discount field. |
| `Campo_Precisa_Aprovacao` | `PrecisaDeAprovacao__c` | Read after a save, to say whether the proposal needs approval. |
| `Campo_Falta_Proposta` | `FaltaParaApresentar__c` | Read after a save, to say what is missing to present. |
| `Campo_Stock_Produto` | `ViaturasEmStock__c` | Stock shown in the catalogue. |
| `Aviso_Nova_Proposta` | «As outras propostas deste negócio passam a Recusada.» | Sentence added to the preview of a new proposal: what Lobauto's automation does to the others. |
| `Pagina_Pdf_Proposta` | `Lobauto_Quote` | The Visualforce page the agent renders when asked for a PDF. |
| `Campos_Negocio_Escrita` | `DataPrevistaDeEntrega__c;ValorDoSinal__c;DataCPCV__c` | Deal fields the rep can set by words. Lobauto asks for the CPCV date before a deal can be Ganho. |
| `Campos_Perda` | `MotivoDePerda__c;MainCompetitors__c` | Asked for when a deal is closed as lost. |
| `Etapa_Ganha`, `Etapa_Perdida` | `Ganho`, `Perdido` | The stages «fecha como ganho» and «perdemos» write. |
| `Campo_Ativo_Linha` | `Viatura__c` | The lookup to the vehicle on a deal's line. |
| `Campo_Estado_Ativo` | `EstadoDeStock__c` | The vehicle's stock state, shown and used to find one in stock. |
| `Campos_Extra_Ativo` | `Matricula__c;VIN__c;CorExterior__c;LocalizacaoStand__c` | Vehicle fields shown, and searched when the rep names a vehicle. |
| `Previsao_Com_Ensaio` | `Sim` | A preview rehearses the save inside a savepoint and rolls it back, so Lobauto's rules answer before the rep says yes. |
| `Resumo_Em_Lista` | `Sim` | The actions return their summaries as a list, one line per item: the Agentforce panel joins plain lines into one block. |

`Campos_Extra_Oportunidade` also gained `EstadoDaProposta__c;ValorAceite__c` (the proposal's state and the accepted value, kept on the deal by Lobauto's automation).

`PrecisaDeAprovacao__c`, `FaltaParaApresentar__c`, `MotivoDaRecusa__c` and `PalavrasDoCliente__c` come from the improvements of 2026-11-24 (branch `melhorias/cotacao-e-fecho`); they are in the org, their source is in that branch.

`Tipo_Registo_Contacto_Cliente` has no record on purpose. In the code it only sets the record type of contacts that the tests and the demo loader create (the contact queries do not filter by it). Lobauto has no Contact record types (Person Accounts use the Person Account record type), and a blank is the same as the default.

## Permission sets

| Permission set | Content | Who gets it | When |
| --- | --- | --- | --- |
| `Agentes_LOBA` (Agentes LOBA) | Read and edit on `Event.Location`; read on `Opportunity.DescontoComercial__c` (Fábio's decision, 2026-11-24); the page `Lobauto_Quote` (2026-11-25: without it no PDF is generated when the rep presents a proposal, by the agent or by hand). | Every rep who uses the agents (Ricardo Fonseca; the group Comercial_B2B or the user). | With `agentes-loba.xml`. |
| `Agentes_LOBA_Testes` (Agentes LOBA (testes)) | API Enabled. | Only the test rep, so the conversation checks can run as him from the command line. | With `agentes-loba.xml`. |
| `LOBA_Gestor_Propostas` (product) | Apex classes of the nine write actions. | Reps and approvers. | With the product. |
| `Agentes_LOBA_Acesso` (Agentes LOBA (acesso aos agentes)) | Agent access to `Gestor_de_Propostas`, same element as `Vendas_Base` uses for `Assistente_Comercial`. | The same reps. | Only after the agent `Gestor_de_Propostas` is published. Not in the manifest. |
| `LOBA_AC_Campos` (product) | Access to the three neutral fields (`Activity.LOBA_Resultado__c`, `Activity.LOBA_Plano_Semana__c`, `Contact.LOBA_Canal_Preferido__c`). | Reps. | With the product. |
| `LOBA_Assistente_Comercial` (product) | Apex classes and the config type for the actions. | Reps. | With the product. |
| `LOBA_Assistente_Comercial_Equipa` (product) | Custom permission `LOBA_AC_Ver_Equipa` (team view). | Managers only. | With the product. |
| `LOBA_Leitura_Propostas` (product) | Apex classes `LOBA_PR_ConsultarPropostas` and `LOBA_PR_VerProposta` (list and read proposals). | Reps. | With the product. |

Ricardo's existing sets (profile Comercial B2B Lobauto, group Comercial_B2B) give no access to `Event.Location` (FieldPermissions checked): the week status query and every meeting the agent writes fail whole without it.

## Left empty on purpose

- `Opportunity.DescontoComercial__c` is in `Campos_Extra_Oportunidade`. Ricardo could not read it (only `Particulares_B2C` granted it), and the product drops any extra field the running user cannot read, so the agent said nothing about the commercial discount. Fábio decided on 2026-11-24 that the rep may see it: `Agentes_LOBA` now grants read. Remove that field permission to take it back.
- `Tipo_Registo_Contacto_Cliente`: see above.
- Decision-maker fact: no contact role has a Role, so the agent says there is no decision-maker on record ("sem dados").

## What config cannot fix in Lobauto (facts from the code)

- Decision-maker is always empty: the 6 contact roles have a blank Role, and the product only matches `Papel_Decisor`. Email priority never gets the decision-maker boost, and deal summaries and the calendar show no decision-maker.
- No holidays: Business Hours "Default" has no Holiday rows, so the week plan plans on Portuguese holidays as if they were working days.
- Person Account deals (Venda_B2C, 14 of 30 deals) have no contact roles and Account.Type is blank, so for them there is no decision-maker, no "existing client" signal and no sender-to-deal match through contact roles.
- Venda_B2C has no `Proposta / Cotação` stage and no quotes, so the proposal tagging and proposal-based answers apply to Frota_B2B only. Its test drive or CPCV steps are not stage roles the product knows.
- No incoming EmailMessage exists (all 10 are outgoing), so "emails por responder" is empty until incoming emails are saved.
- Quotes are not synced to their opportunity (IsSyncing false) and every quote ExpirationDate is in the past: any logic that follows the synced quote or the expiry date sees nothing or an expired proposal.
- There is no "Approved" quote status (Lobauto uses In Review, Rejected, Presented, Accepted, Denied) and approvals run through `Aprovacao_da_Cotacao`: code written for the Lobite statuses does not apply.
- Ricardo has 0 events, so the week status starts empty.
- `Etapa_Demo` cannot be disabled: it takes a stage that exists but plays no real demonstration role.
