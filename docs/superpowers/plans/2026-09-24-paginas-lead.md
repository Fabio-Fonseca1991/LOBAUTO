# Lead pages — a useful right column: implementation plan

> **For agentic workers:** executed inline (superpowers:executing-plans, Native),
> as chosen by the user. Steps use checkbox (`- [ ]`) syntax.

**Goal:** fill the right column of both Lead record pages with duplicates, the
model and its stock (B2C) or company and fleet (B2B), the conditional deal
cards and the activity timeline; add a "Marcar test drive" button and Rating in
the highlights.

**Architecture:** the pages are rebuilt from the live org FlexiPages by a small
generator that keeps every existing field instance (with its required /
read-only behaviour) and places it according to a per-page layout spec. One new
LWC + Apex class shows the model and its stock. A screen flow behind a quick
action books the test drive. Access only through permission sets (plus the
admin's field access on the Admin profile, like every other field).

**Tech stack:** Salesforce metadata (API 67.0), LWC + Jest, Apex, Flow.

**Spec:** `docs/superpowers/specs/2026-09-24-paginas-lead-design.md`

## Global Constraints

- Every changed metadata file starts from the **org version**; the org is newer
  than the repo for both Lead pages, the B2C layout and the Lead record types.
- Permission sets hold changes the org lacks: deploy them from the org copy
  plus this plan's lines only (as for the Catálogo); in the repo, add only this
  plan's lines.
- Access through permission sets; no profile changes except the admin's field
  access to the new field (the Admin profile already lists every Lead field).
- The user's staged work is never lost: commits are made with the index
  backed up and restored, and only these files change in it.
- New field API names are CamelCase with no underscores; labels in Portuguese.
- Code clean enough for a junior developer to explain; SLDS 2 hooks with
  fallbacks and the SLDS linter at zero on the new component.
- Queries `WITH USER_MODE` select only fields the B2C salesperson can read.
- No commit without the user's OK.

## Proven before planning (dry run and rolled-back spike, 2026-09-24)

- Flow with `isAdditionalPermissionRequiredToRun`, permission-set
  `flowAccesses`, Flow quick action (without `actionSubtype`), formula checkbox,
  and visibility rules on a section, a component and a single field all pass a
  dry-run deploy. Layout actions need unique `sortOrder` values.
- **Date fields are not allowed in visibility rules**: the Test drive card is
  conditioned on a formula checkbox `TestDriveMarcado__c`.
- Converting a lead that has a timed "Test Drive" event leaves exactly one
  event (moved to the person contact and the opportunity, time kept); the
  Opportunity flow creates no second one.

## Review Focus

1. A salesperson who cannot read a field the Apex selects: the whole query
   fails → Apex test as the B2C user.
2. A lead whose model changes after the page loads: the card must follow →
   Jest test on a new `getRecord` value.
3. The Test drive card when the salesperson (or admin) lacks read on the
   formula checkbox → FLS granted to Particulares B2C and Admin; checked by
   SOQL.
4. Rescheduling twice → one event (flow looks up the existing one).
5. The user's staged copies of the B2B page and compact layouts must not undo
   the deployed version → index handled at commit.

---

### Task 1: Branch and the org versions into the repo

**Files:** `flexipages/Lead_Record_Page*.flexipage-meta.xml`,
`layouts/Lead-Lead Particular B2C.layout-meta.xml`,
`objects/Lead/compactLayouts/*.compactLayout-meta.xml`,
`objects/Lead/recordTypes/*.recordType-meta.xml`,
`objects/Lead/fields/InformacoesGeradIA__c.field-meta.xml` (new).

- [ ] `git switch -c paginas-lead` (from `catalogo-produtos`; the index is
      carried over untouched).
- [ ] `sf project retrieve start --metadata` for the eight components above.
      Expected: files updated; `git diff` shows only org-vs-repo differences
      (Dynamic Forms on B2C, the AI field, record-type picklists).

### Task 2: The formula checkbox

**Files:** `objects/Lead/fields/TestDriveMarcado__c.field-meta.xml` (new).

- [ ] Checkbox formula `NOT(ISBLANK(DataTestDrive__c))`, label "Test Drive
      Marcado", description saying why it exists (visibility rules do not
      accept dates).
- [ ] Read access: Particulares B2C (repo + deploy) and Admin profile (one
      `fieldPermissions` entry; deployed alone).

### Task 3: `LobautoModelStockController` (TDD)

**Files:** `classes/LobautoModelStockController.cls` (+meta),
`classes/LobautoModelStockControllerTest.cls` (+meta).

**Produces:** `getModelStock(Id modelId)` → `ModelStock { id, name, imageUrl,
serie, combustivel, potenciaCv, List<StockCar> cars }`, `StockCar { id, name,
matricula, condicao, corExterior, quilometragem, localizacao, price }`.

- [ ] Tests first (own data: a stock Account of Type Other, a model, cars in
      stock / reserved / sold and a car of another model):
      `devolveSoAsViaturasEmStockDoModelo`, `devolveOsDadosDoModelo`,
      `semStockDevolveListaVazia`, `aComercialB2CVeOStock` (runs as the
      Comercial B2C user: field access and the stock sharing rule).
- [ ] Deploy with the test (`RunSpecifiedTests`); expected: fail before the
      class exists, 4/4 after.

### Task 4: `lobautoLeadModelStock` LWC (TDD)

**Files:** `lwc/lobautoLeadModelStock/*` (js, html, css, meta, Jest test).

**Consumes:** `getModelStock`. `getRecord(recordId, [Lead.ModeloDeInteresse__c])`.

- [ ] Jest first: no model → message and no Apex call; model with 7 cars →
      5 rows + "Mostrar todas (7)"; clicking shows 7; no stock → message;
      broken photo → icon; Apex error → message; row click → navigates to the
      Asset; model change → new model shown.
- [ ] Component; `npx sfdx-lwc-jest`, ESLint, Prettier, SLDS linter at 0.

### Task 5: "Marcar test drive"

**Files:** `flows/Marcar_Test_Drive.flow-meta.xml`,
`quickActions/Lead.Marcar_Test_Drive.quickAction-meta.xml`, the B2C layout,
`classes/PercursoComercialB2CTest.cls`.

- [ ] Flow and quick action as proven in the dry run; the action right after
      Editar, the other actions renumbered.
- [ ] Test `converteLeadComTestDriveMarcado` in `PercursoComercialB2CTest`
      (lead + timed "Test Drive" event → convert → exactly one event, on the
      opportunity, not all-day).

### Task 6: The two FlexiPages

**Files:** both `Lead_Record_Page*.flexipage-meta.xml`.

- [ ] Generator (scratchpad, not project code) that keeps every field
      instance and component from the org page and rebuilds regions and facets
      from a per-page spec that mirrors the spec document.
- [ ] Check with `flexi-outline.js`: every field appears exactly once, field
      behaviour unchanged, cards in the stated order, rules on MatriculaRetoma
      (Retoma = true) and on the Test drive section (TestDriveMarcado = true).

### Task 7: Highlights

**Files:** both compact layouts and both Lead record types.

- [ ] Rating added after Status (B2C) / after Status (B2B); each record type
      gets `compactLayoutAssignment` for its layout.

### Task 8: Access, deploy and org tests

- [ ] Particulares B2C: class access, flow access, read on
      `TestDriveMarcado__c` (repo: only these lines; deploy: org copy + lines).
- [ ] Dry run of everything, then deploy with
      `RunSpecifiedTests` = the three test classes; expected all pass.
- [ ] SOQL checks: field access for Particulares B2C and Admin, class and flow
      access, page and compact layout assignment.

### Task 9: Verification and hand-off

- [ ] Full Jest suite; Prettier / ESLint on changed files.
- [ ] Live check of both pages (browser if allowed; otherwise a click-through
      list for the user).
- [ ] Commit only after the user's OK, with the index handling described in
      the spec.
