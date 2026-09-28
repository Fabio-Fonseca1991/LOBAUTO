# B2B Audit — Stage 1: Lead Empresa B2B — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make everything a B2B salesperson touches on a fleet Lead correct and clean: rules, statuses, Path, record page, layout, list views, labels, report, and no leftovers.

**Architecture:** Metadata-only changes in `force-app/main/default` (plus one Apex test class), deployed to `LobautoOrg` one task at a time. Every change set in this plan was dry-run against the org on 2026-09-28 (25/25 components valid, 23/23 tests passing, nothing saved), except the deletions in Task 8, which are dry-run inside that task.

**Tech Stack:** Salesforce metadata API 67.0, `sf` CLI 2.x, Apex tests, Git Bash, Python 3 for small checks.

**Spec:** `docs/superpowers/specs/2026-09-28-b2b-sales-process-audit-design.md`

## Decisions needed before execution

The plan below assumes the recommended option for each. If you choose otherwise, the plan is revised before anything is deployed.

| #   | Decision                                                                               | Recommended                                                      | Why                                                                                                                                                                                                                                                                                            |
| --- | -------------------------------------------------------------------------------------- | ---------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| D1  | `InformacoesGeradIA__c` ("Informações Gerada IA", HTML field on Lead): delete or keep? | **Delete**                                                       | No flow, Apex class or prompt template writes to it; no permission set grants it, so salespeople never see it; the API name has a typo.                                                                                                                                                        |
| D2  | Take "Análise de Necessidades" and "Proposta Enviada" out of the B2B Lead statuses?    | **Yes** → Novo → Contactado → Qualificado → Convertido / Perdido | The needs analysis and the proposal now live on the Opportunity (stages _Needs Analysis_ and _Proposal/Price Quote_, where the Quote and its PDF are). No B2B lead has ever used either status. Today the Path would also show them out of order (Qualificado before Análise de Necessidades). |

## Findings

| #   | Finding                                                                                                                                                                                                                             | Evidence                                                            | Fix         |
| --- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------- | ----------- |
| F1  | A B2B lead can be saved without a company name outside the record page (import, API, flows). With Person Accounts on, such a lead converts into a **private customer**. The page and layout already require Company.                | `Company` has no data-level rule; 0 bad records today.              | Task 2      |
| F2  | B2B statuses include the proposal and needs analysis steps that now belong to the Opportunity, and they appear in the wrong order.                                                                                                  | `Leads_Frotas` business process; value set order.                   | Task 3 (D2) |
| F3  | There is **no Path** for B2B leads: the page shows the Path bar but no key fields and no guidance.                                                                                                                                  | Only `Lead_Particular_B2C_Path` exists.                             | Task 3      |
| F4  | The B2B record page is called `Lead_Record_Page1` / "Lead Record Page". It is missing **Title** (Cargo) and **Description**, and shows the orphan AI field.                                                                         | `flexipages/Lead_Record_Page1`.                                     | Task 4      |
| F5  | The B2B layout has **no related lists** (so the Related tab is empty, with no Files) and no curated actions, so it inherits Salesforce's generic set (New Case, Poll, Question…).                                                   | `layouts/Lead-Lead Empresa B2B`.                                    | Task 4      |
| F6  | The highlights panel shows Rating but not **Phone** or **Email**.                                                                                                                                                                   | Compact layout `Empresa_B2B`.                                       | Task 4      |
| F7  | List views are Salesforce leftovers: "View - Custom 1/2", "My Unread Leads", "Today's Leads", "All Open Leads" (English, default columns, including "State"). There's **no B2B view** at all.                                       | `objects/Lead/listViews`.                                           | Tasks 5, 8  |
| F8  | Picklists the B2B lead shows are in English: Lead Source (Phone Inquiry…), Rating (Hot/Warm/Cold), Industry (32 values), Salutation (Mr./Mrs./Mx.).                                                                                 | Standard value sets.                                                | Task 6      |
| F9  | Duplicate-rule messages: the standard one is in English ("Use one of these records?"), and the other is written without accents.                                                                                                    | `duplicateRules/Lead.*`.                                            | Task 6      |
| F10 | There's no report on B2B leads at all.                                                                                                                                                                                              | Only a PRM sample report exists.                                    | Task 7      |
| F11 | Developer Edition sample fields on Lead (`CurrentGenerators__c`, `NumberofLocations__c`, `Primary__c`, `ProductInterest__c`, `SICCode__c`), an inactive sample assignment rule ("Standard", US countries), and the orphan AI field. | 0 records use them. Deleting the 5 fields was dry-run successfully. | Task 8 (D1) |
| F12 | The org is ahead of the repo in two files this stage edits: the LOBAUTO app has a **Work Orders tab** and the B2B layout has the AI field. Deploying the repo versions would silently undo that.                                    | Order-insensitive org↔repo comparison.                              | Task 1      |
| F13 | The test helper creates B2B leads with `LeadSource = 'Web'`, the marker of the public B2C web form.                                                                                                                                 | `PercursoComercialB2BTest.converterUmaLead`.                        | Task 2      |

Checked and found clean: access (Lead create/read/edit and Convert through `Vendas_Base`, the B2B record type and fleet fields through `Gestao_de_Frotas_B2B`, nothing on the profile); the sharing rule (B2B leads → `Standard_B2B_User`, Edit); the assignment rule (B2B → Ricardo Fonseca, B2C → Flávia Barros, the rest → queue); the queue; `Marcar_Leads_da_Web_como_B2C` (only acts when the record type is empty); no flow or code compares the labels that are being translated.

## Parked findings (other stages or B2C)

- **B2C:** the B2C Lead layout also has no related lists. The B2C record type offers Mercedes-Benz Trucks/Vans in `InteresseComercial__c`, although B2C sells cars only. It still offers the "Mrs."/"Mx." salutations. Lead `ModalidadeDeFinanciamento__c` has an inactive, corrupted value `Cr�dito` in the org (delete it in Setup). The B2C page's API name is `Lead_Record_Page`.
- **Stage 2:** the Lead conversion field mapping can't be retrieved as metadata, so check it in the org. Developer Edition sample fields exist on Account (`Active__c`, `CustomerPriority__c`, `NumberofLocations__c`, `SLA*`, `UpsellOpportunity__c`) and Contact (`Languages__c`, `Level__c`). The repo's standard Account/Contact/Case layouts already drop them, but that change was never deployed.
- **Stages 3/5:** the repo is ahead of the org on the Opportunity: the Path uses `FaltaParaCPCV__c` (org: `Amount`), `Vendas_Base` has that field's permission, and the message of `CPCV_completo` changed. None of it is deployed.
- **Stages 4/6:** the LOBAUTO app has no Quotes or Contracts tab.
- **Stage 8:** users run Salesforce in English (`en_US`), so any standard text we don't relabel stays English; decide on Portuguese. Add the new Lead report to the dashboard. After D2, the two unused statuses stay in the master Lead Status list (no process offers them); they can be deleted in Setup.

## Global Constraints

- Org alias `LobautoOrg` (Developer Edition, API 67.0). All commands run from the repo root in Git Bash.
- Access is granted only through permission sets, never on profiles.
- Custom field API names are CamelCase with no underscores. This stage adds no fields.
- Code and metadata stay simple enough for a junior developer to explain. Run `npx prettier --check` on changed files; the pre-commit hook formats XML and Apex.
- User-facing text is European Portuguese with accents. Descriptions follow the repo convention (no accents).
- All files are UTF-8 with no `U+FFFD` replacement characters.
- Check the surroundings before and after every change, not just the change itself.
- Before editing a file the org has changed, bring the org's version into the repo first.
- `PercursoComercialB2CTest` must keep passing. B2C is out of scope except where a component is shared.
- Anything that deletes metadata needs the user's explicit go-ahead at that moment.
- One commit per task, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Accented text corrupted on the way into the org** (precedent: `Cr�dito`). Expect the labels to read exactly as written. Pinned by the UTF-8 scan and the `toLabel()` checks in Tasks 6 and 9.
2. **Deploying a whole file silently undoes an org-only change** (the Work Orders tab). Expect the app to keep every tab. Pinned by Task 1 (sync) and the round-trip check in Task 4.
3. **A shared component changes B2C behaviour** (value set labels, duplicate rules, generic list views, the B2C record type, page and layout). Expect B2C to work exactly as before. Pinned by `PercursoComercialB2CTest` in Tasks 2 and 9, plus the B2C status check in Task 3.
4. **The B2B salesperson doesn't see the new B2B list views** (they're shared with a role). Expect Ricardo to see both. Pinned by the role check in Task 5 and the Login As review in Task 9.
5. **A B2B lead imported without a company converts into a private customer.** Expect it to be refused. Pinned by `naoGravaLeadDeEmpresaSemEmpresa` in Task 2.

---

### Task 1: Bring the org's newer versions of the app and the B2B layout into the repo

**Files:**

- Modify (retrieved): `force-app/main/default/applications/LOBAUTO.app-meta.xml`
- Modify (retrieved): `force-app/main/default/layouts/Lead-Lead Empresa B2B.layout-meta.xml`

**Interfaces:**

- Produces: repo copies equal to the org, which Tasks 4 and 8 edit.

- [ ] **Step 1: Retrieve both files from the org**

```bash
sf project retrieve start -m "CustomApplication:LOBAUTO" -m "Layout:Lead-Lead Empresa B2B" -o LobautoOrg
```

- [ ] **Step 2: Check that only the expected differences came in**

```bash
git diff --stat
git diff -- force-app/main/default/applications/LOBAUTO.app-meta.xml "force-app/main/default/layouts/Lead-Lead Empresa B2B.layout-meta.xml"
```

Expected: the app gains `<tabs>standard-WorkOrder</tabs>`, and the layout gains a `layoutItems` entry for `InformacoesGeradIA__c` in the "Empresa" section. Formatting-only changes are fine. Anything else: stop and report it.

- [ ] **Step 3: Commit**

```bash
git add force-app/main/default/applications/LOBAUTO.app-meta.xml "force-app/main/default/layouts/Lead-Lead Empresa B2B.layout-meta.xml"
git commit -m "Sync the LOBAUTO app and the B2B lead layout from the org

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 2: A B2B lead must have a company name (F1, F13)

**Files:**

- Modify: `force-app/main/default/classes/PercursoComercialB2BTest.cls`
- Create: `force-app/main/default/objects/Lead/validationRules/Lead_de_frota_exige_empresa.validationRule-meta.xml`

**Interfaces:**

- Produces: error message starting `Indique o nome da empresa`. Test helper `tipoDeLeadDeEmpresa()` returns the Lead `Empresa_B2B` record type Id.

- [ ] **Step 1: Write the failing test**

In `PercursoComercialB2BTest.cls`:

1. Add the helper right after `comercialB2B()`:

```apex
    private static Id tipoDeLeadDeEmpresa() {
        return [SELECT Id FROM RecordType WHERE SobjectType = 'Lead' AND DeveloperName = 'Empresa_B2B' LIMIT 1].Id;
    }
```

2. Add the test right before the `/** A lead de empresa, convertida para uma conta que ja existe. */` comment:

```apex
    @IsTest
    static void naoGravaLeadDeEmpresaSemEmpresa() {
        System.runAs(comercialB2B()) {
            Lead semEmpresa = new Lead(
                RecordTypeId = tipoDeLeadDeEmpresa(),
                LastName = 'Teste',
                FirstName = 'Sem Empresa',
                LeadSource = 'Partner Referral'
            );
            // Sem isto, um aviso de duplicado podia recusar a lead e o teste
            // passava pela razao errada. Assim so a regra da empresa pode falhar.
            Database.DMLOptions semDuplicados = new Database.DMLOptions();
            semDuplicados.DuplicateRuleHeader.AllowSave = true;
            semDuplicados.OptAllOrNone = false;

            Database.SaveResult gravou = Database.insert(semEmpresa, semDuplicados);

            System.assert(!gravou.isSuccess(), 'Uma lead de empresa sem empresa converte-se num particular');
            System.assert(
                gravou.getErrors()[0].getMessage().startsWith('Indique o nome da empresa'),
                'Tem de ser a regra da empresa a recusar: ' + gravou.getErrors()
            );
        }
    }
```

3. In `converterUmaLead`, delete the `Id tipoEmpresa = [ ... ].Id;` query, use `RecordTypeId = tipoDeLeadDeEmpresa(),`, and change `LeadSource = 'Web'` to `LeadSource = 'Partner Referral'`. B2B leads never come from the public web form.

- [ ] **Step 2: Prove the test fails without the rule (dry run, nothing saved)**

```bash
sf project deploy start --source-dir force-app/main/default/classes/PercursoComercialB2BTest.cls --dry-run --test-level RunSpecifiedTests --tests PercursoComercialB2BTest -o LobautoOrg --wait 30
```

Expected: FAIL. `naoGravaLeadDeEmpresaSemEmpresa` fails with "Uma lead de empresa sem empresa converte-se num particular"; the other 4 B2B tests pass.

- [ ] **Step 3: Create the rule**

`force-app/main/default/objects/Lead/validationRules/Lead_de_frota_exige_empresa.validationRule-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ValidationRule xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Lead_de_frota_exige_empresa</fullName>
    <active>true</active>
    <description
    >Com contas pessoais activas a Empresa deixa de ser obrigatoria na lead, e uma lead sem empresa converte-se num cliente particular. A pagina ja pede a Empresa; esta regra cobre o resto (importacoes, API, fluxos).</description>
    <errorConditionFormula>AND(
  RecordType.DeveloperName = &quot;Empresa_B2B&quot;,
  ISBLANK(Company)
)</errorConditionFormula>
    <errorDisplayField>Company</errorDisplayField>
    <errorMessage
    >Indique o nome da empresa. Sem ele, a conversão cria um cliente particular em vez da conta da empresa.</errorMessage>
</ValidationRule>
```

- [ ] **Step 4: Check the surroundings before deploying**

```bash
sf data query -q "SELECT COUNT() FROM Lead WHERE RecordType.DeveloperName = 'Empresa_B2B' AND Company = null" -o LobautoOrg
```

Expected: 0. If it's not 0, stop: those leads would be blocked on their next edit.

- [ ] **Step 5: Deploy the rule and the test, running both end-to-end tests**

```bash
sf project deploy start --source-dir force-app/main/default/classes/PercursoComercialB2BTest.cls --source-dir force-app/main/default/objects/Lead/validationRules/Lead_de_frota_exige_empresa.validationRule-meta.xml --test-level RunSpecifiedTests --tests PercursoComercialB2BTest --tests PercursoComercialB2CTest -o LobautoOrg --wait 30
```

Expected: PASS, 23 tests (5 B2B + 18 B2C), 0 failures.

- [ ] **Step 6: Commit**

```bash
git add force-app/main/default/classes/PercursoComercialB2BTest.cls force-app/main/default/objects/Lead/validationRules/Lead_de_frota_exige_empresa.validationRule-meta.xml
git commit -m "Refuse a fleet lead without a company name

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 3: B2B lead statuses and a Path for B2B leads (F2, F3; D2)

**Files:**

- Modify: `force-app/main/default/objects/Lead/businessProcesses/Leads_Frotas.businessProcess-meta.xml`
- Create: `force-app/main/default/pathAssistants/Lead_Empresa_B2B_Path.pathAssistant-meta.xml`

**Interfaces:**

- Consumes: the `Company` rule from Task 2 (Company is a key field of the first step, per the rule that a step shows what the next stage requires).

- [ ] **Step 1: Replace the business process**

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<BusinessProcess xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Leads_Frotas</fullName>
    <description
    >A lead de empresa so qualifica: confirmar a empresa, perceber a frota e decidir se vale um negocio. A analise de necessidades e a proposta fazem-se no negocio, onde vivem as viaturas, a cotacao e o PDF.</description>
    <isActive>true</isActive>
    <values>
        <fullName>Contactado</fullName>
        <default>false</default>
    </values>
    <values>
        <fullName>Convertido</fullName>
        <default>false</default>
    </values>
    <values>
        <fullName>Novo</fullName>
        <default>true</default>
    </values>
    <values>
        <fullName>Perdido</fullName>
        <default>false</default>
    </values>
    <values>
        <fullName>Qualificado</fullName>
        <default>false</default>
    </values>
</BusinessProcess>
```

(The description must stay at most 255 characters; this one is 202.)

- [ ] **Step 2: Create the Path**

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<PathAssistant xmlns="http://soap.sforce.com/2006/04/metadata">
    <active>true</active>
    <entityName>Lead</entityName>
    <fieldName>Status</fieldName>
    <masterLabel>Lead Empresa B2B</masterLabel>
    <pathAssistantSteps>
        <fieldNames>Company</fieldNames>
        <fieldNames>Title</fieldNames>
        <fieldNames>Phone</fieldNames>
        <fieldNames>Email</fieldNames>
        <fieldNames>LeadSource</fieldNames>
        <info
        >&lt;p&gt;Lead de empresa acabada de chegar. Confirmar o nome da empresa e quem fala por ela (cargo, telefone e e-mail) e fazer o primeiro contacto nas 24 horas seguintes.&lt;/p&gt;</info>
        <picklistValueName>Open - Not Contacted</picklistValueName>
    </pathAssistantSteps>
    <pathAssistantSteps>
        <fieldNames>TipoDeFrotaPretendido__c</fieldNames>
        <fieldNames>DimensaoDaFrota__c</fieldNames>
        <fieldNames>PrazoPretendidoMeses__c</fieldNames>
        <fieldNames>InteresseComercial__c</fieldNames>
        <fieldNames>OperadorActual__c</fieldNames>
        <info
        >&lt;p&gt;Primeiro contacto feito. Perceber a frota de que a empresa precisa: que viaturas, quantas, por quanto tempo e com quem trabalha hoje.&lt;/p&gt;</info>
        <picklistValueName>Working - Contacted</picklistValueName>
    </pathAssistantSteps>
    <pathAssistantSteps>
        <fieldNames>OrcamentoEstimado__c</fieldNames>
        <fieldNames>PrazoDeDecisao__c</fieldNames>
        <fieldNames>CentroLogistico__c</fieldNames>
        <fieldNames>Rating</fieldNames>
        <info
        >&lt;p&gt;Há uma necessidade real de frota, com orçamento e prazo de decisão. Converter a lead: a conta da empresa, o contacto e o negócio nascem na conversão. A análise de necessidades, a proposta e o financiamento tratam-se já no negócio.&lt;/p&gt;</info>
        <picklistValueName>Qualificado</picklistValueName>
    </pathAssistantSteps>
    <pathAssistantSteps>
        <fieldNames>Description</fieldNames>
        <info
        >&lt;p&gt;Registar porque se perdeu: preço, prazo, concorrência ou falta do modelo pretendido.&lt;/p&gt;</info>
        <picklistValueName>Closed - Not Converted</picklistValueName>
    </pathAssistantSteps>
    <recordTypeName>Empresa_B2B</recordTypeName>
</PathAssistant>
```

- [ ] **Step 3: Deploy**

```bash
sf project deploy start --source-dir force-app/main/default/objects/Lead/businessProcesses/Leads_Frotas.businessProcess-meta.xml --source-dir force-app/main/default/pathAssistants/Lead_Empresa_B2B_Path.pathAssistant-meta.xml --test-level NoTestRun -o LobautoOrg --wait 30
```

Expected: Succeeded, 2 components.

- [ ] **Step 4: Verify the statuses each record type now offers**

```bash
for rt in Empresa_B2B Particular_B2C; do
  id=$(sf data query -q "SELECT Id FROM RecordType WHERE SobjectType = 'Lead' AND DeveloperName = '$rt'" -o LobautoOrg --json | python -c "import json,sys; print(json.load(sys.stdin)['result']['records'][0]['Id'])")
  echo "$rt:"; sf api request rest "/services/data/v67.0/ui-api/object-info/Lead/picklist-values/$id/Status" -o LobautoOrg | python -c "import json,sys; print([v['label'] for v in json.load(sys.stdin)['values']])"
done
```

Expected: `Empresa_B2B` includes Novo, Contactado, Qualificado and Perdido, and does **not** include "Análise de Necessidades" or "Proposta Enviada". `Particular_B2C` is unchanged and still includes "Test Drive Agendado".

- [ ] **Step 5: Commit**

```bash
git add force-app/main/default/objects/Lead/businessProcesses/Leads_Frotas.businessProcess-meta.xml force-app/main/default/pathAssistants/Lead_Empresa_B2B_Path.pathAssistant-meta.xml
git commit -m "Give fleet leads a qualifying-only status list and a guided Path

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 4: B2B record page, layout actions and Files, highlights panel (F4, F5, F6)

**Files:**

- Create: `force-app/main/default/flexipages/Lead_Empresa_B2B.flexipage-meta.xml` (copy of `Lead_Record_Page1`, then edited)
- Modify: `force-app/main/default/applications/LOBAUTO.app-meta.xml`
- Modify: `force-app/main/default/layouts/Lead-Lead Empresa B2B.layout-meta.xml`
- Modify: `force-app/main/default/objects/Lead/compactLayouts/Empresa_B2B.compactLayout-meta.xml`

**Interfaces:**

- Consumes: the synced app and layout from Task 1.
- Produces: the page `Lead_Empresa_B2B`. After this task nothing is assigned to `Lead_Record_Page1`; Task 8 deletes it.

- [ ] **Step 1: Create the new page from the old one**

```bash
cp force-app/main/default/flexipages/Lead_Record_Page1.flexipage-meta.xml force-app/main/default/flexipages/Lead_Empresa_B2B.flexipage-meta.xml
```

Apply exactly these edits to `Lead_Empresa_B2B.flexipage-meta.xml`:

```diff
 <FlexiPage xmlns="http://soap.sforce.com/2006/04/metadata">
+    <description>Pagina das leads de empresa (frota B2B), usada pelo comercial B2B e pelo administrador na app LOBAUTO.</description>
     <flexiPageRegions>
```

Right after the `Record.Name` item (`<identifier>RecordNameField</identifier>` … `</itemInstances>`), insert:

```xml
<itemInstances>
            <fieldInstance>
                <fieldInstanceProperties>
                    <name>uiBehavior</name>
                    <value>none</value>
                </fieldInstanceProperties>
                <fieldItem>Record.Title</fieldItem>
                <identifier>RecordTitleField</identifier>
            </fieldInstance>
        </itemInstances>
```

```diff
-                <fieldItem>Record.InformacoesGeradIA__c</fieldItem>
-                <identifier>RecordInformacoesGeradIA__cField</identifier>
+                <fieldItem>Record.Description</fieldItem>
+                <identifier>RecordDescriptionField</identifier>
```

```diff
-                    <value>Morada e Origem</value>
+                    <value>Morada, Origem e Notas</value>
```

```diff
-    <masterLabel>Lead Record Page</masterLabel>
+    <masterLabel>Lead Empresa B2B</masterLabel>
```

- [ ] **Step 2: Point the LOBAUTO app at the new page**

In `LOBAUTO.app-meta.xml`, replace all 4 occurrences of `<content>Lead_Record_Page1</content>` with `<content>Lead_Empresa_B2B</content>`. They are the Small and Large overrides for the "Comercial B2B Lobauto" and "Admin" profiles.

```bash
grep -c "<content>Lead_Record_Page1</content>" force-app/main/default/applications/LOBAUTO.app-meta.xml   # expect 0
grep -c "<content>Lead_Empresa_B2B</content>" force-app/main/default/applications/LOBAUTO.app-meta.xml    # expect 4
grep -c "standard-WorkOrder" force-app/main/default/applications/LOBAUTO.app-meta.xml                     # expect 1
```

- [ ] **Step 3: B2B layout: curated actions and the Files related list**

In `Lead-Lead Empresa B2B.layout-meta.xml`, delete the `InformacoesGeradIA__c` `layoutItems` block that Task 1 brought in:

```diff
-            <layoutItems>
-                <behavior>Edit</behavior>
-                <field>InformacoesGeradIA__c</field>
-            </layoutItems>
```

Insert, immediately before `<runAssignmentRulesDefault>`:

```xml
    <platformActionList>
        <actionListContext>Record</actionListContext>
        <platformActionListItems>
            <actionName>Edit</actionName>
            <actionType>StandardButton</actionType>
            <sortOrder>0</sortOrder>
        </platformActionListItems>
        <platformActionListItems>
            <actionName>Convert</actionName>
            <actionType>StandardButton</actionType>
            <sortOrder>1</sortOrder>
        </platformActionListItems>
        <platformActionListItems>
            <actionName>LogACall</actionName>
            <actionType>QuickAction</actionType>
            <sortOrder>2</sortOrder>
        </platformActionListItems>
        <platformActionListItems>
            <actionName>NewTask</actionName>
            <actionType>QuickAction</actionType>
            <sortOrder>3</sortOrder>
        </platformActionListItems>
        <platformActionListItems>
            <actionName>NewEvent</actionName>
            <actionType>QuickAction</actionType>
            <sortOrder>4</sortOrder>
        </platformActionListItems>
        <platformActionListItems>
            <actionName>SendEmail</actionName>
            <actionType>QuickAction</actionType>
            <sortOrder>5</sortOrder>
        </platformActionListItems>
        <platformActionListItems>
            <actionName>ChangeOwnerOne</actionName>
            <actionType>StandardButton</actionType>
            <sortOrder>6</sortOrder>
        </platformActionListItems>
    </platformActionList>
    <relatedLists>
        <relatedList>RelatedFileList</relatedList>
    </relatedLists>
```

This is the same set the B2C layout uses, minus "Marcar Test Drive" (B2C only) and "Delete" (the B2B salesperson has no delete permission on Lead).

- [ ] **Step 4: Highlights panel**

Replace `Empresa_B2B.compactLayout-meta.xml` with:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<CompactLayout xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Empresa_B2B</fullName>
    <fields>Name</fields>
    <fields>Company</fields>
    <fields>Status</fields>
    <fields>Phone</fields>
    <fields>Email</fields>
    <fields>DimensaoDaFrota__c</fields>
    <fields>TipoDeFrotaPretendido__c</fields>
    <label>Empresa B2B</label>
</CompactLayout>
```

- [ ] **Step 5: Deploy**

```bash
sf project deploy start --source-dir force-app/main/default/flexipages/Lead_Empresa_B2B.flexipage-meta.xml --source-dir force-app/main/default/applications/LOBAUTO.app-meta.xml --source-dir "force-app/main/default/layouts/Lead-Lead Empresa B2B.layout-meta.xml" --source-dir force-app/main/default/objects/Lead/compactLayouts/Empresa_B2B.compactLayout-meta.xml --test-level NoTestRun -o LobautoOrg --wait 30
```

Expected: Succeeded, 4 components.

- [ ] **Step 6: Round-trip check on the app (nothing else changed)**

```bash
git add -A force-app/main/default/flexipages/Lead_Empresa_B2B.flexipage-meta.xml force-app/main/default/applications/LOBAUTO.app-meta.xml "force-app/main/default/layouts/Lead-Lead Empresa B2B.layout-meta.xml" force-app/main/default/objects/Lead/compactLayouts/Empresa_B2B.compactLayout-meta.xml
sf project retrieve start -m "CustomApplication:LOBAUTO" -o LobautoOrg
npx prettier --write force-app/main/default/applications/LOBAUTO.app-meta.xml
git diff --exit-code -- force-app/main/default/applications/LOBAUTO.app-meta.xml && echo "APP MATCHES ORG"
sf data query --use-tooling-api -q "SELECT DeveloperName, MasterLabel FROM FlexiPage WHERE EntityDefinitionId = 'Lead'" -o LobautoOrg
```

Expected: "APP MATCHES ORG", and the tooling query lists `Lead_Empresa_B2B | Lead Empresa B2B`. If the diff shows only element ordering, discard it with `git checkout -- <file>`. If it shows a real difference, stop and report.

- [ ] **Step 7: Commit**

```bash
git commit -m "Give the fleet lead page a clear name, the missing fields, Files and its own actions

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 5: List views (F7, part 1)

**Files:**

- Modify: `force-app/main/default/objects/Lead/listViews/AllOpenLeads.listView-meta.xml`
- Modify: `force-app/main/default/objects/Lead/listViews/Leads_Sem_Atribuicao_Lead.listView-meta.xml`
- Create: `force-app/main/default/objects/Lead/listViews/As_Minhas_Leads_Abertas.listView-meta.xml`
- Create: `force-app/main/default/objects/Lead/listViews/Leads_de_Frota_Abertas.listView-meta.xml`
- Create: `force-app/main/default/objects/Lead/listViews/Leads_de_Frota_por_Contactar.listView-meta.xml`

List view filters compare the stored values (API names), not the labels. That's verified: today's "All Open Leads" runs `NOT Status like '%closed%'`.

- [ ] **Step 1: Write the five files**

`AllOpenLeads.listView-meta.xml` (label to Portuguese, useful columns, explicit filter):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ListView xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>AllOpenLeads</fullName>
    <columns>FULL_NAME</columns>
    <columns>LEAD.COMPANY</columns>
    <columns>LEAD.RECORDTYPE</columns>
    <columns>LEAD.STATUS</columns>
    <columns>LEAD.PHONE</columns>
    <columns>LEAD.EMAIL</columns>
    <columns>LEAD.LEAD_SOURCE</columns>
    <columns>CORE.USERS.ALIAS</columns>
    <columns>LEAD.CREATED_DATE</columns>
    <filterScope>Everything</filterScope>
    <filters>
        <field>LEAD.STATUS</field>
        <operation>notEqual</operation>
        <value>Closed - Not Converted</value>
    </filters>
    <label>Todas as Leads Abertas</label>
</ListView>
```

`As_Minhas_Leads_Abertas.listView-meta.xml` (for every salesperson; replaces "My Unread Leads" and "Today's Leads"):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ListView xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>As_Minhas_Leads_Abertas</fullName>
    <columns>FULL_NAME</columns>
    <columns>LEAD.COMPANY</columns>
    <columns>LEAD.RECORDTYPE</columns>
    <columns>LEAD.STATUS</columns>
    <columns>LEAD.PHONE</columns>
    <columns>LEAD.EMAIL</columns>
    <columns>LEAD.LEAD_SOURCE</columns>
    <columns>LEAD.CREATED_DATE</columns>
    <filterScope>Mine</filterScope>
    <filters>
        <field>LEAD.STATUS</field>
        <operation>notEqual</operation>
        <value>Closed - Not Converted</value>
    </filters>
    <label>As Minhas Leads Abertas</label>
</ListView>
```

`Leads_de_Frota_Abertas.listView-meta.xml` (only the B2B role sees it):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ListView xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Leads_de_Frota_Abertas</fullName>
    <columns>LEAD.COMPANY</columns>
    <columns>FULL_NAME</columns>
    <columns>LEAD.STATUS</columns>
    <columns>LEAD.PHONE</columns>
    <columns>LEAD.EMAIL</columns>
    <columns>TipoDeFrotaPretendido__c</columns>
    <columns>DimensaoDaFrota__c</columns>
    <columns>PrazoDeDecisao__c</columns>
    <columns>LEAD.LEAD_SOURCE</columns>
    <columns>CORE.USERS.ALIAS</columns>
    <filterScope>Everything</filterScope>
    <filters>
        <field>LEAD.RECORDTYPE</field>
        <operation>equals</operation>
        <value>Lead.Empresa_B2B</value>
    </filters>
    <filters>
        <field>LEAD.STATUS</field>
        <operation>notEqual</operation>
        <value>Closed - Not Converted</value>
    </filters>
    <label>Leads de Frota Abertas</label>
    <sharedTo>
        <role>Standard_B2B_User</role>
    </sharedTo>
</ListView>
```

`Leads_de_Frota_por_Contactar.listView-meta.xml` (the first-contact queue for the 24-hour rule in the Path):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ListView xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Leads_de_Frota_por_Contactar</fullName>
    <columns>LEAD.COMPANY</columns>
    <columns>FULL_NAME</columns>
    <columns>LEAD.PHONE</columns>
    <columns>LEAD.EMAIL</columns>
    <columns>LEAD.LEAD_SOURCE</columns>
    <columns>CORE.USERS.ALIAS</columns>
    <columns>LEAD.CREATED_DATE</columns>
    <filterScope>Everything</filterScope>
    <filters>
        <field>LEAD.RECORDTYPE</field>
        <operation>equals</operation>
        <value>Lead.Empresa_B2B</value>
    </filters>
    <filters>
        <field>LEAD.STATUS</field>
        <operation>equals</operation>
        <value>Open - Not Contacted</value>
    </filters>
    <label>Leads de Frota por Contactar</label>
    <sharedTo>
        <role>Standard_B2B_User</role>
    </sharedTo>
</ListView>
```

`Leads_Sem_Atribuicao_Lead.listView-meta.xml` (same queue view, now with columns):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ListView xmlns="http://soap.sforce.com/2006/04/metadata">
    <fullName>Leads_Sem_Atribuicao_Lead</fullName>
    <columns>FULL_NAME</columns>
    <columns>LEAD.COMPANY</columns>
    <columns>LEAD.RECORDTYPE</columns>
    <columns>LEAD.PHONE</columns>
    <columns>LEAD.EMAIL</columns>
    <columns>LEAD.LEAD_SOURCE</columns>
    <columns>LEAD.CREATED_DATE</columns>
    <filterScope>Queue</filterScope>
    <label>Leads sem Atribuição</label>
    <queue>Leads_Sem_Atribuicao</queue>
    <sharedTo>
        <allInternalUsers />
    </sharedTo>
</ListView>
```

- [ ] **Step 2: Check the B2B salesperson is still in the role the views are shared with**

```bash
sf data query -q "SELECT Name, UserRole.DeveloperName FROM User WHERE Profile.Name = 'Comercial B2B Lobauto' AND IsActive = true" -o LobautoOrg
```

Expected: Ricardo Fonseca, `Standard_B2B_User`.

- [ ] **Step 3: Deploy**

```bash
sf project deploy start --source-dir force-app/main/default/objects/Lead/listViews --test-level NoTestRun -o LobautoOrg --wait 30
```

Expected: Succeeded. (The four old views are still in the repo and the org at this point; Task 8 deletes them.)

- [ ] **Step 4: Verify what each new view really queries**

```bash
sf data query -q "SELECT Id, DeveloperName FROM ListView WHERE SobjectType = 'Lead' AND DeveloperName IN ('AllOpenLeads','As_Minhas_Leads_Abertas','Leads_de_Frota_Abertas','Leads_de_Frota_por_Contactar')" -o LobautoOrg --json | python -c "import json,sys; [print(r['Id'], r['DeveloperName']) for r in json.load(sys.stdin)['result']['records']]" | while read id name; do echo "== $name"; sf api request rest "/services/data/v67.0/sobjects/Lead/listviews/$id/describe" -o LobautoOrg | python -c "import json,sys; print(json.load(sys.stdin)['query'])"; done
```

Expected: both "Leads de Frota" queries filter on the `Empresa_B2B` record type Id. "Abertas" excludes `Closed - Not Converted`, and "por Contactar" keeps only `Open - Not Contacted`.

- [ ] **Step 5: Commit**

```bash
git add force-app/main/default/objects/Lead/listViews
git commit -m "Add fleet lead list views and translate the generic ones

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 6: Portuguese labels and duplicate-rule messages (F8, F9)

**Files:**

- Modify: `force-app/main/default/standardValueSets/LeadSource.standardValueSet-meta.xml`
- Modify: `force-app/main/default/standardValueSets/AccountRating.standardValueSet-meta.xml`
- Modify: `force-app/main/default/standardValueSets/Salutation.standardValueSet-meta.xml`
- Modify: `force-app/main/default/standardValueSets/Industry.standardValueSet-meta.xml`
- Modify: `force-app/main/default/objects/Lead/recordTypes/Empresa_B2B.recordType-meta.xml`
- Modify: `force-app/main/default/duplicateRules/Lead.Standard_Lead_Duplicate_Rule.duplicateRule-meta.xml`
- Modify: `force-app/main/default/duplicateRules/Lead.Lead_Visitante_Repetido.duplicateRule-meta.xml`

Only `<label>` changes. Every `<fullName>` (the stored value that flows, tests and the web form use) stays as it is. These value sets are shared with Account, Contact and B2C, and a label-only change doesn't break them.

- [ ] **Step 1: Relabel**

For each value below, change only its `<label>`:

| Value set                               | fullName → label                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| --------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| LeadSource                              | Phone Inquiry → Telefone · Partner Referral → Recomendação de parceiro · Purchased List → Lista comprada · Other → Outra · (Web stays "Web": the web form and the B2C flow use it)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| AccountRating (Lead and Account Rating) | Hot → Quente · Warm → Morna · Cold → Fria                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| Salutation                              | Mr. → Sr. · Ms. → Sra. · Dr. → Dr. · Prof. → Prof. (Mrs. and Mx. unchanged, see Step 2)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| Industry                                | Agriculture → Agricultura · Apparel → Vestuário · Banking → Banca · Biotechnology → Biotecnologia · Chemicals → Química · Communications → Comunicações · Construction → Construção · Consulting → Consultoria · Education → Educação · Electronics → Eletrónica · Energy → Energia · Engineering → Engenharia · Entertainment → Entretenimento · Environmental → Ambiente · Finance → Finanças · Food &amp; Beverage → Alimentação e bebidas · Government → Administração pública · Healthcare → Saúde · Hospitality → Hotelaria e restauração · Insurance → Seguros · Machinery → Maquinaria · Manufacturing → Indústria · Media → Media · Not For Profit → Sem fins lucrativos · Other → Outra · Recreation → Lazer · Retail → Comércio a retalho · Shipping → Logística · Technology → Tecnologia · Telecommunications → Telecomunicações · Transportation → Transportes · Utilities → Serviços públicos |

In `Industry`, also change `<sorted>false</sorted>` to `<sorted>true</sorted>` so the list is alphabetical in Portuguese.

- [ ] **Step 2: B2B salutations**

In `Empresa_B2B.recordType-meta.xml`, inside `<picklistValues><picklist>Name</picklist>`, delete the two `<values>` blocks whose `<fullName>` is `Mrs%2E` and `Mx%2E`. Keep `Dr%2E`, `Mr%2E`, `Ms%2E` and `Prof%2E`.

- [ ] **Step 3: Duplicate-rule messages**

```diff
-    <alertText>Use one of these records?</alertText>
+    <alertText>Já existe uma lead ou um contacto com estes dados. Quer usar um deles?</alertText>
```

```diff
-    <alertText>Ja existe uma lead com este telefone e apelido. Confirme se e a mesma pessoa antes de criar outra.</alertText>
+    <alertText>Já existe uma lead com este telefone e apelido. Confirme se é a mesma pessoa antes de criar outra.</alertText>
```

- [ ] **Step 4: UTF-8 check before deploying**

```bash
python -c "
import sys
bad = 0
for p in sys.argv[1:]:
    t = open(p, 'rb').read().decode('utf-8')
    if '�' in t: print('REPLACEMENT CHAR:', p); bad += 1
print('problems:', bad)
" force-app/main/default/standardValueSets/*.xml force-app/main/default/duplicateRules/Lead.*.xml force-app/main/default/objects/Lead/recordTypes/Empresa_B2B.recordType-meta.xml
```

Expected: `problems: 0` (a decode error also counts as a failure).

- [ ] **Step 5: Deploy**

```bash
sf project deploy start --source-dir force-app/main/default/standardValueSets/LeadSource.standardValueSet-meta.xml --source-dir force-app/main/default/standardValueSets/AccountRating.standardValueSet-meta.xml --source-dir force-app/main/default/standardValueSets/Salutation.standardValueSet-meta.xml --source-dir force-app/main/default/standardValueSets/Industry.standardValueSet-meta.xml --source-dir force-app/main/default/objects/Lead/recordTypes/Empresa_B2B.recordType-meta.xml --source-dir force-app/main/default/duplicateRules/Lead.Standard_Lead_Duplicate_Rule.duplicateRule-meta.xml --source-dir force-app/main/default/duplicateRules/Lead.Lead_Visitante_Repetido.duplicateRule-meta.xml --test-level NoTestRun -o LobautoOrg --wait 30
```

- [ ] **Step 6: Verify the labels arrived intact**

```bash
sf data query -q "SELECT toLabel(LeadSource) origem, toLabel(Rating) classificacao FROM Lead WHERE LeadSource = 'Partner Referral' AND Rating != null LIMIT 3" -o LobautoOrg
```

Expected: "Recomendação de parceiro" and Quente/Morna/Fria, spelled correctly, with no `�`.

- [ ] **Step 7: Commit**

```bash
git add force-app/main/default/standardValueSets force-app/main/default/objects/Lead/recordTypes/Empresa_B2B.recordType-meta.xml force-app/main/default/duplicateRules
git commit -m "Show lead picklists and duplicate warnings in Portuguese

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 7: Report "Leads de Frota por Estado" (F10)

**Files:**

- Create: `force-app/main/default/reports/Lobauto/Leads_de_Frota_por_Estado.report-meta.xml`

- [ ] **Step 1: Create the report** (column names verified against the org's `LeadList` report type)

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<Report xmlns="http://soap.sforce.com/2006/04/metadata">
    <columns>
        <field>COMPANY</field>
    </columns>
    <columns>
        <field>FIRST_NAME</field>
    </columns>
    <columns>
        <field>LAST_NAME</field>
    </columns>
    <columns>
        <field>Lead.TipoDeFrotaPretendido__c</field>
    </columns>
    <columns>
        <field>Lead.DimensaoDaFrota__c</field>
    </columns>
    <columns>
        <field>LEAD_SOURCE</field>
    </columns>
    <columns>
        <field>OWNER</field>
    </columns>
    <columns>
        <field>CREATED_DATE</field>
    </columns>
    <description
    >Todas as leads de empresa, agrupadas pelo estado: quantas estao por contactar, em contacto, qualificadas, convertidas e perdidas.</description>
    <filter>
        <criteriaItems>
            <column>RECORDTYPE</column>
            <isUnlocked>false</isUnlocked>
            <operator>equals</operator>
            <value>Lead.Empresa_B2B</value>
        </criteriaItems>
    </filter>
    <format>Summary</format>
    <groupingsDown>
        <dateGranularity>Day</dateGranularity>
        <field>STATUS</field>
        <sortOrder>Asc</sortOrder>
    </groupingsDown>
    <name>Leads de Frota por Estado</name>
    <reportType>LeadList</reportType>
    <scope>org</scope>
    <showDetails>true</showDetails>
    <showGrandTotal>true</showGrandTotal>
    <showSubTotals>true</showSubTotals>
    <timeFrameFilter>
        <dateColumn>CREATED_DATE</dateColumn>
        <interval>INTERVAL_CUSTOM</interval>
    </timeFrameFilter>
</Report>
```

- [ ] **Step 2: Deploy**

```bash
sf project deploy start --source-dir force-app/main/default/reports/Lobauto/Leads_de_Frota_por_Estado.report-meta.xml --test-level NoTestRun -o LobautoOrg --wait 30
```

- [ ] **Step 3: Run it and compare with the data**

```bash
id=$(sf data query -q "SELECT Id FROM Report WHERE DeveloperName = 'Leads_de_Frota_por_Estado'" -o LobautoOrg --json | python -c "import json,sys; print(json.load(sys.stdin)['result']['records'][0]['Id'])")
sf api request rest "/services/data/v67.0/analytics/reports/$id" -o LobautoOrg | python -c "import json,sys; r=json.load(sys.stdin); print('report total:', r['factMap']['T!T']['aggregates'][0]['value']); [print(g['label'], r['factMap'][g['key']+'!T']['aggregates'][0]['value']) for g in r['groupingsDown']['groupings']]"
sf data query -q "SELECT Status, COUNT(Id) n FROM Lead WHERE RecordType.DeveloperName = 'Empresa_B2B' GROUP BY Status" -o LobautoOrg
```

Expected: the report's per-status counts equal the query's (on 2026-09-28: 4 Convertido, 1 Contactado). If converted leads are missing from the report, stop and report it; don't add filters to paper over it.

- [ ] **Step 4: Commit**

```bash
git add force-app/main/default/reports/Lobauto/Leads_de_Frota_por_Estado.report-meta.xml
git commit -m "Add a report of fleet leads by status

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 8: Remove the leftovers (F7 part 2, F11; D1). Needs the user's explicit go-ahead

**Files:**

- Modify: `force-app/main/default/flexipages/Lead_Record_Page.flexipage-meta.xml` (B2C page: drop the AI field)
- Modify: `force-app/main/default/layouts/Lead-Lead Particular B2C.layout-meta.xml` (drop the AI field)
- Modify: `force-app/main/default/objects/Lead/recordTypes/Empresa_B2B.recordType-meta.xml` and `Particular_B2C.recordType-meta.xml` (drop the sample picklists)
- Delete: `force-app/main/default/objects/Lead/fields/{CurrentGenerators__c,NumberofLocations__c,Primary__c,ProductInterest__c,SICCode__c,InformacoesGeradIA__c}.field-meta.xml`
- Delete: `force-app/main/default/objects/Lead/listViews/{ViewCustom1,ViewCustom2,TodaysLeads,MyUnreadLeads}.listView-meta.xml`
- Delete: `force-app/main/default/flexipages/Lead_Record_Page1.flexipage-meta.xml`

- [ ] **Step 1: Remove the references first**

In `Lead_Record_Page.flexipage-meta.xml`, delete this whole item (in facet `Facet-67ddd0eb-…`):

```xml
<itemInstances>
            <fieldInstance>
                <fieldInstanceProperties>
                    <name>uiBehavior</name>
                    <value>none</value>
                </fieldInstanceProperties>
                <fieldItem>Record.InformacoesGeradIA__c</fieldItem>
                <identifier>RecordInformacoesGeradIA_cField</identifier>
            </fieldInstance>
        </itemInstances>
```

In `Lead-Lead Particular B2C.layout-meta.xml`, delete:

```xml
<layoutItems>
                <behavior>Edit</behavior>
                <field>InformacoesGeradIA__c</field>
            </layoutItems>
```

In both Lead record type files, delete the whole `<picklistValues>` block for `<picklist>Primary__c</picklist>` and the one for `<picklist>ProductInterest__c</picklist>`.

Then delete the repo files listed under **Delete** above:

```bash
cd force-app/main/default
git rm objects/Lead/fields/CurrentGenerators__c.field-meta.xml objects/Lead/fields/NumberofLocations__c.field-meta.xml objects/Lead/fields/Primary__c.field-meta.xml objects/Lead/fields/ProductInterest__c.field-meta.xml objects/Lead/fields/SICCode__c.field-meta.xml objects/Lead/fields/InformacoesGeradIA__c.field-meta.xml
git rm objects/Lead/listViews/ViewCustom1.listView-meta.xml objects/Lead/listViews/ViewCustom2.listView-meta.xml objects/Lead/listViews/TodaysLeads.listView-meta.xml objects/Lead/listViews/MyUnreadLeads.listView-meta.xml
git rm flexipages/Lead_Record_Page1.flexipage-meta.xml
cd -
grep -rl "InformacoesGeradIA\|CurrentGenerators__c\|Lead_Record_Page1\|ProductInterest__c\|SICCode__c" force-app/main/default | grep -v "objects/Account\|objects/Opportunity"   # expect nothing
```

- [ ] **Step 2: Write the deletion manifest (outside the repo)**

Shell variables don't survive between separate commands, so run Steps 2 and 3 in **one** Git Bash session, starting with:

```bash
SCRATCH=$(mktemp -d); echo "$SCRATCH"
```

Write `"$SCRATCH/destructiveChangesPost.xml"`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<Package xmlns="http://soap.sforce.com/2006/04/metadata">
    <types>
        <members>Lead.CurrentGenerators__c</members>
        <members>Lead.InformacoesGeradIA__c</members>
        <members>Lead.NumberofLocations__c</members>
        <members>Lead.Primary__c</members>
        <members>Lead.ProductInterest__c</members>
        <members>Lead.SICCode__c</members>
        <name>CustomField</name>
    </types>
    <types>
        <members>Lead_Record_Page1</members>
        <name>FlexiPage</name>
    </types>
    <types>
        <members>Lead.MyUnreadLeads</members>
        <members>Lead.TodaysLeads</members>
        <members>Lead.ViewCustom1</members>
        <members>Lead.ViewCustom2</members>
        <name>ListView</name>
    </types>
    <types>
        <members>Lead.Standard</members>
        <name>AssignmentRule</name>
    </types>
    <version>67.0</version>
</Package>
```

Also generate a manifest for the files that change:

```bash
sf project generate manifest --source-dir force-app/main/default/flexipages/Lead_Record_Page.flexipage-meta.xml --source-dir "force-app/main/default/layouts/Lead-Lead Particular B2C.layout-meta.xml" --source-dir force-app/main/default/objects/Lead/recordTypes --output-dir "$SCRATCH" --name package
```

- [ ] **Step 3: Dry run**

```bash
sf project deploy start --manifest "$SCRATCH/package.xml" --post-destructive-changes "$SCRATCH/destructiveChangesPost.xml" --dry-run --test-level RunSpecifiedTests --tests PercursoComercialB2BTest --tests PercursoComercialB2CTest -o LobautoOrg --wait 30
```

Expected: Succeeded, 23 tests passing. If the only error is about deleting `AssignmentRule Lead.Standard`, remove that `<types>` block, re-run, and report that the inactive rule has to be deleted in Setup.

- [ ] **Step 4: Ask the user for the go-ahead, then deploy for real**

Same command without `--dry-run`.

- [ ] **Step 5: Verify everything is gone and nothing else moved**

```bash
sf sobject describe -s Lead -o LobautoOrg --json | python -c "import json,sys; f={x['name'] for x in json.load(sys.stdin)['result']['fields']}; print([n for n in ['CurrentGenerators__c','NumberofLocations__c','Primary__c','ProductInterest__c','SICCode__c','InformacoesGeradIA__c'] if n in f])"
sf data query -q "SELECT DeveloperName FROM ListView WHERE SobjectType = 'Lead' ORDER BY DeveloperName" -o LobautoOrg
sf data query --use-tooling-api -q "SELECT DeveloperName FROM FlexiPage WHERE EntityDefinitionId = 'Lead'" -o LobautoOrg
sf data query -q "SELECT Name, Active FROM AssignmentRule WHERE SobjectType = 'Lead'" -o LobautoOrg
```

Expected: `[]`; list views exactly `AllOpenLeads, As_Minhas_Leads_Abertas, Leads_Sem_Atribuicao_Lead, Leads_de_Frota_Abertas, Leads_de_Frota_por_Contactar`; pages `Lead_Empresa_B2B, Lead_Record_Page`; assignment rules only `Encaminhamento_de_Leads` (active).

- [ ] **Step 6: Commit**

```bash
git add -A force-app/main/default/objects/Lead force-app/main/default/flexipages "force-app/main/default/layouts/Lead-Lead Particular B2C.layout-meta.xml"
git commit -m "Remove sample fields, the unused AI field and leftover lead views and page

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

---

### Task 9: Final checks for Stage 1

- [ ] **Step 1: Encoding and formatting of everything this stage touched**

```bash
git diff --name-only --diff-filter=d ef798c4..HEAD -- force-app | tr '\n' '\0' | xargs -0 python -c "
import sys
bad=[p for p in sys.argv[1:] if '�' in open(p,'rb').read().decode('utf-8')]
print('replacement chars:', bad)"
git diff --name-only --diff-filter=d ef798c4..HEAD -- force-app | tr '\n' '\0' | xargs -0 npx prettier --check
```

Expected: `replacement chars: []`, and prettier reports all files formatted.

- [ ] **Step 2: Both end-to-end tests against the final state**

```bash
sf apex run test --class-names PercursoComercialB2BTest --class-names PercursoComercialB2CTest --result-format human --wait 30 -o LobautoOrg
```

Expected: 23 passed, 0 failed.

- [ ] **Step 3: The user looks at it as the salesperson**

Ask the user to use **Login As** on Ricardo Fonseca and check a fleet lead. It should show:

- the Path with guidance on each step
- the statuses Novo → Contactado → Qualificado → Converter
- Cargo and Descrição on the page
- a Related tab with Files
- the actions Edit, Convert, Log a Call, New Task, New Event, Email and Change Owner (with no New Case, Poll or Question)
- the list views "Leads de Frota Abertas" and "Leads de Frota por Contactar"
- the report "Leads de Frota por Estado"

Because users run in English, standard buttons show in English. That's a parked Stage 8 decision.

- [ ] **Step 4: Record the stage as done**

Add to the spec, under a new section "Progress": `Stage 1 (Lead Empresa B2B) — done <date>, commits <first>..<last>`. Commit:

```bash
git add docs/superpowers/specs/2026-09-28-b2b-sales-process-audit-design.md
git commit -m "Mark stage 1 of the B2B audit as done

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
