# Catálogo — product grid Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a **Catálogo** tab to the LOBAUTO Lightning app that shows every active product as a tile grid, with filters on the left and a detail panel on the right.

**Architecture:** One cacheable Apex method loads all active Product2 records with their Standard Price Book price. A parent LWC (`lobautoProductExplorer`) holds the filter state, filters in the browser through a plain helper file (`productFilters.js`), and pages the result 12 tiles at a time. Three child LWCs do one job each: `lobautoProductFilter` (the filter card), `lobautoProductTile` (one tile), `lobautoProductDetail` (the right-hand panel). The children talk to the parent only through properties and events. An App Page and a custom tab put the parent in the app, and access comes from the Vendas Base permission set.

**Tech Stack:** Apex (API 67.0), Lightning Web Components, Lightning base components, SLDS 2 styling hooks, Jest via `@salesforce/sfdx-lwc-jest`, Salesforce CLI (`sf`).

**Spec:** `docs/superpowers/specs/2026-09-24-catalogo-produtos-grid-design.md`

## Global Constraints

- Org alias: `LobautoOrg`. Every new metadata file uses `apiVersion` **67.0**.
- Run `sf` from **PowerShell**, never Git Bash: in Git Bash it fails with `'C:\Program' is not recognized` because of the space in the install path. `node`/`npx` commands work in either shell.
- Any deploy that contains Apex must use `--test-level RunSpecifiedTests --tests LobautoProductExplorerControllerTest`. Deploys without Apex need no test flags.
- **Do not commit.** The user has about 200 staged files of their own, including `LOBAUTO.app-meta.xml` and `Vendas_Base.permissionset-meta.xml`. The pre-commit hook (lint-staged) runs Prettier over staged files, so any commit would touch their work. Leave every change uncommitted and list the changed files at the end.
- UI text is Portuguese (pt-PT) **with** accents ("Família", "Preço", "Sem preço"). Code comments are Portuguese **without** accents, as in `CpcvAutomatico.cls` and `lobautoWebToLead.js`. Identifiers are exactly the ones in this plan.
- **Design:** standard SLDS 2, never the Mercedes black/silver site branding.
    - Use Lightning base components first, then SLDS utility classes.
    - Custom CSS may only use `--slds-g-*` hooks, each with a fallback.
    - Custom classes use the `c-` prefix. Every hook and class in this plan has been checked against the SLDS 2 index.
- **Junior-explainable code:** explicit `if` branches and named helpers, no chained ternaries, no clever one-liners, one job per file.
- The Apex query runs `WITH USER_MODE` and selects **only** fields that Vendas Base can read. Never select `DisplayUrl` or `Description`. A spike on 2026-09-24 proved that, running as the B2C salesperson, either field makes the whole query fail with "No such column".
- Formatting: `.prettierrc` sets 4-space indent, single quotes, `printWidth` 120 and no trailing commas. Run `npx prettier --write` on the new files instead of formatting by hand.
- Do not touch the Experience Cloud catalogue (`lobautoVehicle*`, `lobautoCatalogPage`, `LobautoVehicleCatalogController`).

## Review Focus

1. **A product with no code, no family and no price** (for example one just created by hand): the tile must not show the words "undefined" or "null", must not show an empty badge, and must say "Sem preço". Covered in Task 3.
2. **An image URL that fails to load** (a typo in `ImagemURL__c`): the tile and the detail panel must fall back to the product icon, not the browser's broken-image icon. Covered in Tasks 3 and 5.
3. **A filter hides the product being shown in the detail panel:** the panel must keep showing it until another tile is clicked, and must not go blank. Covered in Task 6.
4. **Search text containing symbols** such as `(`, `%` or `*`: matched as plain text, with no error. Covered in Task 2.
5. **A minimum price higher than the maximum:** the grid shows "Nenhum produto corresponde aos filtros." with a Limpar filtros button, and nothing breaks. Covered in Tasks 2 and 6.

## File map

| File                                                                                                 | Responsibility                                                             |
| ---------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------- |
| `force-app/main/default/classes/LobautoProductExplorerController.cls` (+ `-meta.xml`)                | Loads active products with their standard price.                           |
| `force-app/main/default/classes/LobautoProductExplorerControllerTest.cls` (+ `-meta.xml`)            | Apex tests, including one that runs as the B2C salesperson.                |
| `force-app/main/default/lwc/lobautoProductExplorer/productFilters.js`                                | Filter rules and filter options: plain functions.                          |
| `force-app/main/default/lwc/lobautoProductExplorer/lobautoProductExplorer.{js,html,css,js-meta.xml}` | The page: loads data, holds state, lays out three columns, pages the grid. |
| `force-app/main/default/lwc/lobautoProductFilter/*`                                                  | The filter card.                                                           |
| `force-app/main/default/lwc/lobautoProductTile/*`                                                    | One product tile.                                                          |
| `force-app/main/default/lwc/lobautoProductDetail/*`                                                  | The right-hand detail panel.                                               |
| `force-app/main/default/lwc/*/__tests__/*.test.js`                                                   | Jest tests (already excluded from deploys by `.forceignore`).              |
| `force-app/main/default/flexipages/Lobauto_Catalogo.flexipage-meta.xml`                              | The App Page holding `lobautoProductExplorer`.                             |
| `force-app/main/default/tabs/Lobauto_Catalogo.tab-meta.xml`                                          | The **Catálogo** tab.                                                      |
| `force-app/main/default/applications/LOBAUTO.app-meta.xml`                                           | Modify: add the tab after Produtos.                                        |
| `force-app/main/default/permissionsets/Vendas_Base.permissionset-meta.xml`                           | Modify: tab visibility, class access, `Product2.Description` read.         |

---

### Task 1: Apex controller

**Files:**

- Create: `force-app/main/default/classes/LobautoProductExplorerControllerTest.cls` and `LobautoProductExplorerControllerTest.cls-meta.xml`
- Create: `force-app/main/default/classes/LobautoProductExplorerController.cls` and `LobautoProductExplorerController.cls-meta.xml`

**Interfaces:**

- Consumes: nothing.
- Produces:
    - `LobautoProductExplorerController.getProducts()`, which is `@AuraEnabled(cacheable=true)` and returns `List<ProductDTO>`. The LWC imports it as `@salesforce/apex/LobautoProductExplorerController.getProducts`.
    - Each `ProductDTO` has these fields, and LWC tasks use exactly these names:
        - `id: String`, `name: String`, `productCode: String`, `family: String`
        - `imageUrl: String`, `price: Decimal` (null when there is no standard price)
        - `isVehicle: Boolean`, `tipoDeViatura: String` (null for non-vehicles)
        - `serie: String`, `segmento: String`, `combustivel: String`, `transmissao: String`
        - `potenciaCv: Decimal`, `anoModelo: Integer`

- [ ] **Step 1: Write the failing test**

Create `force-app/main/default/classes/LobautoProductExplorerControllerTest.cls-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ApexClass xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>67.0</apiVersion>
    <status>Active</status>
</ApexClass>
```

Create `force-app/main/default/classes/LobautoProductExplorerControllerTest.cls`:

```apex
/**
 * Testa o que o separador Catalogo recebe do servidor.
 *
 * Usa produtos criados aqui, e nao os da org, para os numeros serem sempre os
 * mesmos. O ultimo teste corre como a comercial B2C: um administrador le todos
 * os campos e por isso nunca apanharia um campo que os comerciais nao podem ler
 * (com USER_MODE, um campo desses faz a consulta inteira falhar).
 */
@IsTest
private class LobautoProductExplorerControllerTest {
    private static Id tipoDeRegisto(String nomeApi) {
        return Product2.SObjectType.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    @TestSetup
    static void criarProdutos() {
        // Num teste o Standard Price Book existe mas esta inactivo. Activa-lo
        // deixa a consulta encontra-lo pelo campo IsStandard.
        Id standard = Test.getStandardPricebookId();
        update new Pricebook2(Id = standard, IsActive = true);

        Product2 carro = new Product2(
            Name = 'Teste GLC 300 e',
            ProductCode = 'TST-GLC',
            Family = 'Mercedes-Benz Cars',
            RecordTypeId = tipoDeRegisto('Ligeiro'),
            IsActive = true,
            SerieModeloMercedes__c = 'GLC',
            Segmento__c = 'SUV',
            Combustivel__c = 'Híbrido Plug-in',
            Transmissao__c = 'Automática',
            PotenciaCv__c = 313,
            AnoDoModelo__c = 2026
        );
        Product2 peca = new Product2(
            Name = 'Teste Kit de Travoes',
            ProductCode = 'SRV-TST-01',
            Family = 'Peças e Serviços',
            RecordTypeId = tipoDeRegisto('Ligeiro'),
            IsActive = true
        );
        Product2 planoSemPreco = new Product2(
            Name = 'Teste Plano sem preco',
            ProductCode = 'PLN-TST',
            Family = 'Planos de Manutenção',
            RecordTypeId = tipoDeRegisto('Ligeiro'),
            IsActive = true
        );
        Product2 inactivo = new Product2(
            Name = 'Teste Carrinha Inactiva',
            ProductCode = 'TST-OFF',
            Family = 'Mercedes-Benz Vans',
            RecordTypeId = tipoDeRegisto('Comercial_Ligeiro'),
            IsActive = false
        );
        insert new List<Product2>{ carro, peca, planoSemPreco, inactivo };

        insert new List<PricebookEntry>{
            new PricebookEntry(Pricebook2Id = standard, Product2Id = carro.Id, UnitPrice = 68500, IsActive = true),
            new PricebookEntry(Pricebook2Id = standard, Product2Id = peca.Id, UnitPrice = 45.5, IsActive = true),
            new PricebookEntry(Pricebook2Id = standard, Product2Id = inactivo.Id, UnitPrice = 40000, IsActive = true)
        };
    }

    /** Os produtos devolvidos, arrumados pelo codigo para os testes os encontrarem. */
    private static Map<String, LobautoProductExplorerController.ProductDTO> porCodigo(
        List<LobautoProductExplorerController.ProductDTO> produtos
    ) {
        Map<String, LobautoProductExplorerController.ProductDTO> mapa = new Map<String, LobautoProductExplorerController.ProductDTO>();
        for (LobautoProductExplorerController.ProductDTO produto : produtos) {
            mapa.put(produto.productCode, produto);
        }
        return mapa;
    }

    @IsTest
    static void devolveAViaturaComPrecoECaracteristicas() {
        Test.startTest();
        Map<String, LobautoProductExplorerController.ProductDTO> produtos = porCodigo(
            LobautoProductExplorerController.getProducts()
        );
        Test.stopTest();

        LobautoProductExplorerController.ProductDTO carro = produtos.get('TST-GLC');
        System.assertNotEquals(null, carro, 'O carro activo aparece no catalogo');
        System.assertEquals('Teste GLC 300 e', carro.name);
        System.assertEquals('Mercedes-Benz Cars', carro.family);
        System.assertEquals(68500, carro.price, 'O preco vem do Standard Price Book');
        System.assertEquals(true, carro.isVehicle, 'Uma familia Mercedes-Benz e uma viatura');
        System.assertEquals('Ligeiro', carro.tipoDeViatura, 'O tipo de viatura e o nome do tipo de registo');
        System.assertEquals('GLC', carro.serie);
        System.assertEquals('SUV', carro.segmento);
        System.assertEquals('Híbrido Plug-in', carro.combustivel);
        System.assertEquals('Automática', carro.transmissao);
        System.assertEquals(313, carro.potenciaCv);
        System.assertEquals(2026, carro.anoModelo);
        System.assertEquals(null, carro.imageUrl, 'Sem ImagemURL__c nao ha imagem');
    }

    @IsTest
    static void pecasNaoSaoViaturas() {
        Test.startTest();
        Map<String, LobautoProductExplorerController.ProductDTO> produtos = porCodigo(
            LobautoProductExplorerController.getProducts()
        );
        Test.stopTest();

        LobautoProductExplorerController.ProductDTO peca = produtos.get('SRV-TST-01');
        System.assertEquals(false, peca.isVehicle, 'Pecas e Servicos nao e uma familia de viaturas');
        System.assertEquals(null, peca.tipoDeViatura, 'A peca esta no tipo Ligeiro, mas isso nao faz dela um Ligeiro');
        System.assertEquals(45.5, peca.price);
    }

    @IsTest
    static void produtoSemPrecoVemComPrecoVazio() {
        Test.startTest();
        Map<String, LobautoProductExplorerController.ProductDTO> produtos = porCodigo(
            LobautoProductExplorerController.getProducts()
        );
        Test.stopTest();

        System.assertEquals(null, produtos.get('PLN-TST').price, 'Sem entrada no Standard Price Book, sem preco');
    }

    @IsTest
    static void produtosInactivosFicamDeFora() {
        Test.startTest();
        Map<String, LobautoProductExplorerController.ProductDTO> produtos = porCodigo(
            LobautoProductExplorerController.getProducts()
        );
        Test.stopTest();

        System.assertEquals(3, produtos.size(), 'So os tres produtos activos');
        System.assertEquals(false, produtos.containsKey('TST-OFF'), 'O produto inactivo nao aparece');
    }

    @IsTest
    static void aComercialB2CVeOsPrecosEAsCaracteristicas() {
        User comercial = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'Comercial B2C Lobauto' AND IsActive = TRUE
            LIMIT 1
        ];

        Map<String, LobautoProductExplorerController.ProductDTO> produtos;
        System.runAs(comercial) {
            Test.startTest();
            produtos = porCodigo(LobautoProductExplorerController.getProducts());
            Test.stopTest();
        }

        System.assertEquals(3, produtos.size(), 'A comercial ve os mesmos produtos activos');
        System.assertEquals(68500, produtos.get('TST-GLC').price, 'A comercial ve o preco do Standard Price Book');
        System.assertEquals('GLC', produtos.get('TST-GLC').serie, 'A comercial le as caracteristicas da viatura');
    }
}
```

- [ ] **Step 2: Add a stub controller so the test compiles**

Create `force-app/main/default/classes/LobautoProductExplorerController.cls-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<ApexClass xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>67.0</apiVersion>
    <status>Active</status>
</ApexClass>
```

Create `force-app/main/default/classes/LobautoProductExplorerController.cls` (stub, replaced in Step 4):

```apex
public with sharing class LobautoProductExplorerController {
    @AuraEnabled(cacheable=true)
    public static List<ProductDTO> getProducts() {
        return new List<ProductDTO>();
    }

    public class ProductDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String productCode;
        @AuraEnabled
        public String family;
        @AuraEnabled
        public String imageUrl;
        @AuraEnabled
        public Decimal price;
        @AuraEnabled
        public Boolean isVehicle;
        @AuraEnabled
        public String tipoDeViatura;
        @AuraEnabled
        public String serie;
        @AuraEnabled
        public String segmento;
        @AuraEnabled
        public String combustivel;
        @AuraEnabled
        public String transmissao;
        @AuraEnabled
        public Decimal potenciaCv;
        @AuraEnabled
        public Integer anoModelo;
    }
}
```

- [ ] **Step 3: Run the test to verify it fails (validate only, nothing is saved)**

Run in PowerShell:

```powershell
sf project deploy validate -o LobautoOrg --source-dir force-app/main/default/classes/LobautoProductExplorerController.cls --source-dir force-app/main/default/classes/LobautoProductExplorerControllerTest.cls --test-level RunSpecifiedTests --tests LobautoProductExplorerControllerTest --wait 15
```

Expected: FAIL. `devolveAViaturaComPrecoECaracteristicas`, `pecasNaoSaoViaturas`, `produtoSemPrecoVemComPrecoVazio`, `produtosInactivosFicamDeFora` and `aComercialB2CVeOsPrecosEAsCaracteristicas` fail with assertion errors or a null-pointer error (the stub returns an empty list). There must be **no** compile errors. If there is a compile error, fix the test before continuing.

- [ ] **Step 4: Write the real controller**

Replace the whole of `force-app/main/default/classes/LobautoProductExplorerController.cls` with:

```apex
/**
 * Da ao separador Catalogo (componente lobautoProductExplorer) a lista dos
 * produtos activos, cada um com o seu preco no Standard Price Book.
 *
 * So carrega os dados. Os filtros correm no browser, dentro do componente,
 * porque o catalogo e pequeno (47 produtos em Setembro de 2026).
 *
 * O preco e o do Standard Price Book porque e o unico que todos os produtos
 * tem: o PVP de fabrica so existe nas viaturas.
 *
 * A consulta corre WITH USER_MODE, com as permissoes de quem esta a ver. Por
 * isso so pede campos que o conjunto de permissoes Vendas Base deixa ler: um
 * campo que o comercial nao possa ler faz a consulta inteira falhar. O teste
 * que corre como a comercial B2C apanha isso antes do deploy.
 */
public with sharing class LobautoProductExplorerController {
    // As familias que sao viaturas. As pecas e os planos tambem estao no tipo
    // de registo Ligeiro, por isso e a familia que separa uma coisa da outra.
    private static final Set<String> FAMILIAS_DE_VIATURAS = new Set<String>{
        'Mercedes-Benz Cars',
        'Mercedes-Benz Vans',
        'Mercedes-Benz Trucks'
    };

    @AuraEnabled(cacheable=true)
    public static List<ProductDTO> getProducts() {
        List<Product2> produtos = [
            SELECT
                Id,
                Name,
                ProductCode,
                Family,
                ImagemURL__c,
                SerieModeloMercedes__c,
                Segmento__c,
                Combustivel__c,
                Transmissao__c,
                PotenciaCv__c,
                AnoDoModelo__c,
                RecordType.Name,
                (SELECT UnitPrice FROM PricebookEntries WHERE Pricebook2.IsStandard = TRUE AND IsActive = TRUE LIMIT 1)
            FROM Product2
            WHERE IsActive = TRUE
            WITH USER_MODE
            ORDER BY Family, Name
            LIMIT 2000
        ];

        List<ProductDTO> resultado = new List<ProductDTO>();
        for (Product2 produto : produtos) {
            resultado.add(new ProductDTO(produto));
        }
        return resultado;
    }

    /** O preco no Standard Price Book, ou null quando o produto nao o tem. */
    private static Decimal precoStandard(Product2 produto) {
        if (produto.PricebookEntries.isEmpty()) {
            return null;
        }
        return produto.PricebookEntries[0].UnitPrice;
    }

    /** Um produto, tal como o componente o recebe. */
    public class ProductDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String productCode;
        @AuraEnabled
        public String family;
        @AuraEnabled
        public String imageUrl;
        @AuraEnabled
        public Decimal price;
        @AuraEnabled
        public Boolean isVehicle;
        @AuraEnabled
        public String tipoDeViatura;
        @AuraEnabled
        public String serie;
        @AuraEnabled
        public String segmento;
        @AuraEnabled
        public String combustivel;
        @AuraEnabled
        public String transmissao;
        @AuraEnabled
        public Decimal potenciaCv;
        @AuraEnabled
        public Integer anoModelo;

        public ProductDTO(Product2 produto) {
            this.id = produto.Id;
            this.name = produto.Name;
            this.productCode = produto.ProductCode;
            this.family = produto.Family;
            this.imageUrl = produto.ImagemURL__c;
            this.price = precoStandard(produto);
            this.isVehicle = FAMILIAS_DE_VIATURAS.contains(produto.Family);

            // O tipo de registo so diz algo nas viaturas: as pecas e os planos
            // tambem estao no tipo Ligeiro.
            if (this.isVehicle && produto.RecordType != null) {
                this.tipoDeViatura = produto.RecordType.Name;
            }

            this.serie = produto.SerieModeloMercedes__c;
            this.segmento = produto.Segmento__c;
            this.combustivel = produto.Combustivel__c;
            this.transmissao = produto.Transmissao__c;
            this.potenciaCv = produto.PotenciaCv__c;
            if (produto.AnoDoModelo__c != null) {
                this.anoModelo = produto.AnoDoModelo__c.intValue();
            }
        }
    }
}
```

- [ ] **Step 5: Format both classes**

Run: `npx prettier --write force-app/main/default/classes/LobautoProductExplorerController.cls force-app/main/default/classes/LobautoProductExplorerControllerTest.cls`
Expected: both files listed, no errors.

- [ ] **Step 6: Deploy with the tests and verify they pass**

Run in PowerShell:

```powershell
sf project deploy start -o LobautoOrg --source-dir force-app/main/default/classes/LobautoProductExplorerController.cls --source-dir force-app/main/default/classes/LobautoProductExplorerControllerTest.cls --test-level RunSpecifiedTests --tests LobautoProductExplorerControllerTest --wait 15
```

Expected: `Status: Succeeded`, 5 tests passing, and coverage for `LobautoProductExplorerController` above 75%.

If only the price assertions fail (the price comes back `null`), the `Pricebook2.IsStandard` filter did not match in the test. The spike on 2026-09-24 showed that it does, so first check that Step 1's `update new Pricebook2(... IsActive = true)` is present. Do not change the query to work around it.

---

### Task 2: Filter rules (`productFilters.js`)

**Files:**

- Create: `force-app/main/default/lwc/lobautoProductExplorer/productFilters.js`
- Test: `force-app/main/default/lwc/lobautoProductExplorer/__tests__/productFilters.test.js`

**Interfaces:**

- Consumes: product objects shaped like `ProductDTO` from Task 1.
- Produces, as named exports:
    - `emptyFilters()` returns a new object: `{ searchTerm: '', families: [], priceMin: null, priceMax: null, tiposDeViatura: [], serie: '', segmentos: [], combustiveis: [], transmissoes: [], anos: [], potenciaMin: null, potenciaMax: null }`
    - `filterProducts(products, filters)` returns the array of products passing every filter.
    - `buildFilterOptions(products)` returns `{ families, tiposDeViatura, series, segmentos, combustiveis, transmissoes, anos }`. Each value is an array of `{ label, value }` with the distinct non-empty values as text, sorted.

- [ ] **Step 1: Write the failing test**

Create `force-app/main/default/lwc/lobautoProductExplorer/__tests__/productFilters.test.js`:

```js
import { emptyFilters, filterProducts, buildFilterOptions } from '../productFilters';

const CARRO = {
    id: '01t000000000001',
    name: 'GLC 300 e 4MATIC',
    productCode: 'GLC300E',
    family: 'Mercedes-Benz Cars',
    price: 68500,
    isVehicle: true,
    tipoDeViatura: 'Ligeiro',
    serie: 'GLC',
    segmento: 'SUV',
    combustivel: 'Híbrido Plug-in',
    transmissao: 'Automática',
    potenciaCv: 313,
    anoModelo: 2026
};

const CARRINHA = {
    id: '01t000000000002',
    name: 'Vito Tourer 116 CDI',
    productCode: 'VITO116',
    family: 'Mercedes-Benz Vans',
    price: 45900,
    isVehicle: true,
    tipoDeViatura: 'Comercial Ligeiro',
    serie: 'Vito',
    segmento: null,
    combustivel: 'Diesel',
    transmissao: 'Manual',
    potenciaCv: 136,
    anoModelo: 2025
};

const PECA = {
    id: '01t000000000003',
    name: 'Kit de Travões (dianteiro)',
    productCode: 'SRV-001',
    family: 'Peças e Serviços',
    price: 45.5,
    isVehicle: false,
    tipoDeViatura: null,
    serie: null,
    segmento: null,
    combustivel: null,
    transmissao: null,
    potenciaCv: null,
    anoModelo: null
};

const PLANO_SEM_PRECO = {
    id: '01t000000000004',
    name: 'Manutenção Integral 36 meses',
    productCode: 'PLN-036',
    family: 'Planos de Manutenção',
    price: null,
    isVehicle: false,
    tipoDeViatura: null,
    serie: null,
    segmento: null,
    combustivel: null,
    transmissao: null,
    potenciaCv: null,
    anoModelo: null
};

const TODOS = [CARRO, CARRINHA, PECA, PLANO_SEM_PRECO];

// Os filtros vazios com so as alteracoes que o teste quer.
function comFiltros(alteracoes) {
    return { ...emptyFilters(), ...alteracoes };
}

function nomes(produtos) {
    return produtos.map((produto) => produto.name);
}

describe('filterProducts', () => {
    it('sem filtros devolve todos os produtos', () => {
        expect(filterProducts(TODOS, emptyFilters())).toEqual(TODOS);
    });

    it('pesquisa no nome sem ligar a maiusculas', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'glc' })))).toEqual([CARRO.name]);
    });

    it('pesquisa no codigo do produto', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'srv-' })))).toEqual([PECA.name]);
    });

    it('ignora os espacos a volta da pesquisa', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: '  vito  ' })))).toEqual([CARRINHA.name]);
    });

    it('procura simbolos como texto normal', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: '(dianteiro' })))).toEqual([PECA.name]);
        expect(filterProducts(TODOS, comFiltros({ searchTerm: '%' }))).toEqual([]);
        expect(filterProducts(TODOS, comFiltros({ searchTerm: '*' }))).toEqual([]);
    });

    it('varias opcoes do mesmo grupo combinam com OU', () => {
        const filtros = comFiltros({ families: ['Mercedes-Benz Cars', 'Peças e Serviços'] });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRO.name, PECA.name]);
    });

    it('grupos diferentes combinam com E', () => {
        const filtros = comFiltros({
            families: ['Mercedes-Benz Cars', 'Mercedes-Benz Vans'],
            combustiveis: ['Diesel']
        });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRINHA.name]);
    });

    it('os limites de preco incluem as pontas', () => {
        const filtros = comFiltros({ priceMin: 45.5, priceMax: 45900 });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRINHA.name, PECA.name]);
    });

    it('com um limite de preco, o produto sem preco fica de fora', () => {
        const filtros = comFiltros({ priceMax: 100000 });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRO.name, CARRINHA.name, PECA.name]);
    });

    it('um minimo maior que o maximo nao devolve nada', () => {
        expect(filterProducts(TODOS, comFiltros({ priceMin: 1000, priceMax: 10 }))).toEqual([]);
    });

    it('a Serie vazia quer dizer Todas', () => {
        expect(filterProducts(TODOS, comFiltros({ serie: '' }))).toEqual(TODOS);
        expect(nomes(filterProducts(TODOS, comFiltros({ serie: 'Vito' })))).toEqual([CARRINHA.name]);
    });

    it('qualquer filtro de viatura tira as pecas e os planos', () => {
        const filtros = comFiltros({ combustiveis: ['Diesel', 'Híbrido Plug-in'] });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRO.name, CARRINHA.name]);
    });

    it('o tipo de viatura filtra pelo tipo de registo das viaturas', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ tiposDeViatura: ['Ligeiro'] })))).toEqual([CARRO.name]);
    });

    it('o ano compara com o texto das caixas de escolha', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ anos: ['2026'] })))).toEqual([CARRO.name]);
    });

    it('a potencia usa minimo e maximo', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ potenciaMin: 200 })))).toEqual([CARRO.name]);
        expect(nomes(filterProducts(TODOS, comFiltros({ potenciaMax: 136 })))).toEqual([CARRINHA.name]);
    });
});

describe('buildFilterOptions', () => {
    it('tira os valores distintos, ordenados e sem vazios', () => {
        const opcoes = buildFilterOptions(TODOS);

        expect(opcoes.families).toEqual([
            { label: 'Mercedes-Benz Cars', value: 'Mercedes-Benz Cars' },
            { label: 'Mercedes-Benz Vans', value: 'Mercedes-Benz Vans' },
            { label: 'Peças e Serviços', value: 'Peças e Serviços' },
            { label: 'Planos de Manutenção', value: 'Planos de Manutenção' }
        ]);
        expect(opcoes.segmentos).toEqual([{ label: 'SUV', value: 'SUV' }]);
        expect(opcoes.anos).toEqual([
            { label: '2025', value: '2025' },
            { label: '2026', value: '2026' }
        ]);
        expect(opcoes.series).toEqual([
            { label: 'GLC', value: 'GLC' },
            { label: 'Vito', value: 'Vito' }
        ]);
    });

    it('sem produtos devolve listas vazias', () => {
        const opcoes = buildFilterOptions([]);
        expect(opcoes.families).toEqual([]);
        expect(opcoes.series).toEqual([]);
        expect(opcoes.anos).toEqual([]);
    });
});

describe('emptyFilters', () => {
    it('devolve um objecto novo de cada vez', () => {
        const primeiro = emptyFilters();
        const segundo = emptyFilters();
        expect(primeiro).toEqual(segundo);
        expect(primeiro).not.toBe(segundo);
        expect(primeiro.families).not.toBe(segundo.families);
    });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx sfdx-lwc-jest -- productFilters`
Expected: FAIL with `Cannot find module '../productFilters'`.

- [ ] **Step 3: Write the implementation**

Create `force-app/main/default/lwc/lobautoProductExplorer/productFilters.js`:

```js
// Regras dos filtros do Catalogo. Sao funcoes simples, sem nada do LWC, para
// se poderem ler e testar sozinhas.

// O estado dos filtros quando nada esta escolhido. E uma funcao, e nao uma
// constante, para cada chamada dar listas novas que ninguem partilha.
export function emptyFilters() {
    return {
        searchTerm: '',
        families: [],
        priceMin: null,
        priceMax: null,
        tiposDeViatura: [],
        serie: '',
        segmentos: [],
        combustiveis: [],
        transmissoes: [],
        anos: [],
        potenciaMin: null,
        potenciaMax: null
    };
}

// Devolve so os produtos que passam em todos os filtros.
export function filterProducts(products, filters) {
    return products.filter((product) => matchesAllFilters(product, filters));
}

// As opcoes de cada filtro, tiradas dos produtos carregados. Assim o filtro
// nunca oferece um valor que nao tem nenhum produto.
export function buildFilterOptions(products) {
    return {
        families: distinctOptions(products, 'family'),
        tiposDeViatura: distinctOptions(products, 'tipoDeViatura'),
        series: distinctOptions(products, 'serie'),
        segmentos: distinctOptions(products, 'segmento'),
        combustiveis: distinctOptions(products, 'combustivel'),
        transmissoes: distinctOptions(products, 'transmissao'),
        anos: distinctOptions(products, 'anoModelo')
    };
}

// Dentro de um grupo basta um valor coincidir (OU). Entre grupos, todos tem
// de coincidir (E).
function matchesAllFilters(product, filters) {
    return (
        matchesSearch(product, filters.searchTerm) &&
        matchesOneOf(product.family, filters.families) &&
        isInRange(product.price, filters.priceMin, filters.priceMax) &&
        matchesOneOf(product.tipoDeViatura, filters.tiposDeViatura) &&
        matchesSerie(product.serie, filters.serie) &&
        matchesOneOf(product.segmento, filters.segmentos) &&
        matchesOneOf(product.combustivel, filters.combustiveis) &&
        matchesOneOf(product.transmissao, filters.transmissoes) &&
        matchesOneOf(asText(product.anoModelo), filters.anos) &&
        isInRange(product.potenciaCv, filters.potenciaMin, filters.potenciaMax)
    );
}

// O texto procura-se no nome e no codigo, sem ligar a maiusculas. Usa
// "includes", por isso simbolos como % ou ( contam como texto normal.
function matchesSearch(product, searchTerm) {
    const term = asText(searchTerm).trim().toLowerCase();
    if (term === '') {
        return true;
    }
    const name = asText(product.name).toLowerCase();
    const code = asText(product.productCode).toLowerCase();
    return name.includes(term) || code.includes(term);
}

// Um grupo sem nada escolhido nao filtra nada.
function matchesOneOf(value, selectedValues) {
    if (selectedValues.length === 0) {
        return true;
    }
    return selectedValues.includes(value);
}

// "Todas" guarda-se como texto vazio.
function matchesSerie(value, selectedSerie) {
    if (isEmpty(selectedSerie)) {
        return true;
    }
    return value === selectedSerie;
}

// Os limites contam (maior ou igual, menor ou igual). Sem limites passa tudo;
// com um limite, um produto sem valor fica de fora.
function isInRange(value, min, max) {
    if (isEmpty(min) && isEmpty(max)) {
        return true;
    }
    if (isEmpty(value)) {
        return false;
    }
    if (!isEmpty(min) && value < min) {
        return false;
    }
    if (!isEmpty(max) && value > max) {
        return false;
    }
    return true;
}

// Os valores diferentes de um campo, em texto e por ordem alfabetica, no
// formato { label, value } que as caixas de escolha e a lista pedem.
function distinctOptions(products, fieldName) {
    const values = new Set();
    products.forEach((product) => {
        const value = asText(product[fieldName]);
        if (value !== '') {
            values.add(value);
        }
    });
    return Array.from(values)
        .sort((a, b) => a.localeCompare(b, 'pt'))
        .map((value) => ({ label: value, value: value }));
}

// Os anos chegam como numeros, mas as caixas de escolha trabalham com texto.
function asText(value) {
    if (isEmpty(value)) {
        return '';
    }
    return String(value);
}

function isEmpty(value) {
    return value === null || value === undefined || value === '';
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `npx sfdx-lwc-jest -- productFilters`
Expected: PASS, 18 tests.

- [ ] **Step 5: Format and lint**

Run: `npx prettier --write force-app/main/default/lwc/lobautoProductExplorer && npx eslint force-app/main/default/lwc/lobautoProductExplorer`
Expected: no ESLint errors.

---

### Task 3: Product tile (`lobautoProductTile`)

**Files:**

- Create: `force-app/main/default/lwc/lobautoProductTile/lobautoProductTile.js`, `.html`, `.css` and `.js-meta.xml`
- Test: `force-app/main/default/lwc/lobautoProductTile/__tests__/lobautoProductTile.test.js`

**Interfaces:**

- Consumes: one `ProductDTO`-shaped object (Task 1). It reads `id`, `name`, `productCode`, `family`, `price` and `imageUrl`.
- Produces: the element `<c-lobauto-product-tile product={…} selected={…}>`.
    - `@api product`: the product object.
    - `@api selected`: Boolean, false by default.
    - Event `productselect`: `detail` is the product `id` (String), and the event does not bubble.

- [ ] **Step 1: Write the failing test**

Create `force-app/main/default/lwc/lobautoProductTile/__tests__/lobautoProductTile.test.js`:

```js
import { createElement } from 'lwc';
import LobautoProductTile from 'c/lobautoProductTile';

const CARRO = {
    id: '01t000000000001',
    name: 'GLC 300 e 4MATIC',
    productCode: 'GLC300E',
    family: 'Mercedes-Benz Cars',
    price: 68500,
    imageUrl: null
};

// Um produto acabado de criar a mao: sem codigo, sem familia e sem preco.
const PRODUTO_INCOMPLETO = {
    id: '01t000000000009',
    name: 'Produto novo',
    productCode: null,
    family: null,
    price: null,
    imageUrl: undefined
};

function criarCartao(produto, selecionado) {
    const elemento = createElement('c-lobauto-product-tile', { is: LobautoProductTile });
    elemento.product = produto;
    elemento.selected = selecionado;
    document.body.appendChild(elemento);
    return elemento;
}

describe('c-lobauto-product-tile', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('mostra o nome, o codigo e a familia', () => {
        const elemento = criarCartao(CARRO, false);

        const texto = elemento.shadowRoot.textContent;
        expect(texto).toContain('GLC 300 e 4MATIC');
        expect(texto).toContain('GLC300E');
        expect(elemento.shadowRoot.querySelector('lightning-badge').label).toBe('Mercedes-Benz Cars');
    });

    it('mostra o preco em euros', () => {
        const elemento = criarCartao(CARRO, false);

        const preco = elemento.shadowRoot.querySelector('lightning-formatted-number');
        expect(preco.value).toBe(68500);
        expect(preco.formatStyle).toBe('currency');
        expect(preco.currencyCode).toBe('EUR');
    });

    it('um produto incompleto nao mostra "undefined", "null" nem um distintivo vazio', () => {
        const elemento = criarCartao(PRODUTO_INCOMPLETO, false);

        const texto = elemento.shadowRoot.textContent;
        expect(texto).toContain('Sem preço');
        expect(texto).not.toContain('undefined');
        expect(texto).not.toContain('null');
        expect(elemento.shadowRoot.querySelector('lightning-badge')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-formatted-number')).toBeNull();
    });

    it('sem imagem mostra o icone de produto', () => {
        const elemento = criarCartao(CARRO, false);

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon').iconName).toBe('standard:product');
    });

    it('com imagem mostra a imagem', () => {
        const elemento = criarCartao({ ...CARRO, imageUrl: 'https://example.com/glc.jpg' }, false);

        const imagem = elemento.shadowRoot.querySelector('img');
        expect(imagem.getAttribute('src')).toBe('https://example.com/glc.jpg');
        expect(imagem.getAttribute('alt')).toBe('GLC 300 e 4MATIC');
    });

    it('se a imagem falhar volta ao icone', async () => {
        const elemento = criarCartao({ ...CARRO, imageUrl: 'https://example.com/nao-existe.jpg' }, false);

        elemento.shadowRoot.querySelector('img').dispatchEvent(new CustomEvent('error'));
        await Promise.resolve();

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon')).not.toBeNull();
    });

    it('avisa o pai com o id quando se clica', () => {
        const elemento = criarCartao(CARRO, false);
        const aoEscolher = jest.fn();
        elemento.addEventListener('productselect', aoEscolher);

        elemento.shadowRoot.querySelector('button').click();

        expect(aoEscolher).toHaveBeenCalledTimes(1);
        expect(aoEscolher.mock.calls[0][0].detail).toBe('01t000000000001');
    });

    it('marca o cartao escolhido', () => {
        const elemento = criarCartao(CARRO, true);

        const botao = elemento.shadowRoot.querySelector('button');
        expect(botao.getAttribute('aria-pressed')).toBe('true');
        expect(botao.classList).toContain('c-tile_selected');
    });

    it('um cartao nao escolhido nao esta marcado', () => {
        const elemento = criarCartao(CARRO, false);

        const botao = elemento.shadowRoot.querySelector('button');
        expect(botao.getAttribute('aria-pressed')).toBe('false');
        expect(botao.classList).not.toContain('c-tile_selected');
    });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx sfdx-lwc-jest -- lobautoProductTile`
Expected: FAIL with `Cannot find module 'c/lobautoProductTile'`.

- [ ] **Step 3: Write the component**

Create `force-app/main/default/lwc/lobautoProductTile/lobautoProductTile.js-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>67.0</apiVersion>
    <isExposed>false</isExposed>
    <description>Um cartao da grelha do separador Catalogo.</description>
</LightningComponentBundle>
```

Create `force-app/main/default/lwc/lobautoProductTile/lobautoProductTile.js`:

```js
import { LightningElement, api } from 'lwc';

// Um cartao do Catalogo: imagem, nome, codigo, familia e preco.
// Ao clicar avisa o pai com o evento "productselect" e o id do produto.
export default class LobautoProductTile extends LightningElement {
    @api product;
    @api selected = false;

    // O endereco de uma imagem que ja falhou, para nao a tentar mostrar outra vez.
    failedImageUrl = null;

    get tileClass() {
        if (this.selected) {
            return 'c-tile c-tile_selected';
        }
        return 'c-tile';
    }

    // "true" ou "false" em texto, que e o que o atributo aria-pressed espera.
    get pressedState() {
        if (this.selected) {
            return 'true';
        }
        return 'false';
    }

    get showImage() {
        return Boolean(this.product.imageUrl) && this.product.imageUrl !== this.failedImageUrl;
    }

    get hasPrice() {
        return this.product.price !== null && this.product.price !== undefined;
    }

    // Se o endereco da imagem falhar, mostra-se o icone em vez de uma imagem partida.
    handleImageError() {
        this.failedImageUrl = this.product.imageUrl;
    }

    handleClick() {
        this.dispatchEvent(new CustomEvent('productselect', { detail: this.product.id }));
    }
}
```

Create `force-app/main/default/lwc/lobautoProductTile/lobautoProductTile.html`:

```html
<template>
    <button type="button" class="{tileClass}" aria-pressed="{pressedState}" onclick="{handleClick}">
        <span class="c-tile-media">
            <template lwc:if="{showImage}">
                <img class="c-tile-image" src="{product.imageUrl}" alt="{product.name}" onerror="{handleImageError}" />
            </template>
            <template lwc:else>
                <lightning-icon
                    icon-name="standard:product"
                    size="medium"
                    alternative-text="Produto sem imagem"
                ></lightning-icon>
            </template>
        </span>
        <span class="c-tile-body">
            <span class="c-tile-name slds-line-clamp_small" title="{product.name}">{product.name}</span>
            <span class="slds-text-body_small slds-text-color_weak">{product.productCode}</span>
            <template lwc:if="{product.family}">
                <span><lightning-badge label="{product.family}"></lightning-badge></span>
            </template>
            <span class="c-tile-price">
                <template lwc:if="{hasPrice}">
                    <lightning-formatted-number
                        value="{product.price}"
                        format-style="currency"
                        currency-code="EUR"
                    ></lightning-formatted-number>
                </template>
                <template lwc:else>Sem preço</template>
            </span>
        </span>
    </button>
</template>
```

Create `force-app/main/default/lwc/lobautoProductTile/lobautoProductTile.css`:

```css
/* O elemento do componente enche a celula da grelha, para os cartoes da mesma
   linha ficarem com a mesma altura. */
:host {
    display: block;
    height: 100%;
}

/* O cartao inteiro e um botao, para funcionar tambem com o teclado. */
.c-tile {
    display: flex;
    flex-direction: column;
    width: 100%;
    height: 100%;
    padding: 0;
    overflow: hidden;
    text-align: start;
    cursor: pointer;
    color: var(--slds-g-color-on-surface-2, #2e2e2e);
    background: var(--slds-g-color-surface-container-1, #fff);
    border: var(--slds-g-sizing-border-1, 1px) solid var(--slds-g-color-border-1, #c9c9c9);
    border-radius: var(--slds-g-radius-border-2, 0.5rem);
}

.c-tile:hover {
    box-shadow: var(--slds-g-shadow-2, 0 2px 4px rgba(0, 0, 0, 0.16));
}

.c-tile:focus-visible {
    outline: var(--slds-g-sizing-border-2, 2px) solid var(--slds-g-color-border-accent-1, #066afe);
    outline-offset: var(--slds-g-sizing-border-2, 2px);
}

/* O escolhido ganha uma borda de destaque mais grossa, para nao depender so da cor. */
.c-tile_selected {
    border-color: var(--slds-g-color-border-accent-1, #066afe);
    outline: var(--slds-g-sizing-border-1, 1px) solid var(--slds-g-color-border-accent-1, #066afe);
}

.c-tile-media {
    display: flex;
    align-items: center;
    justify-content: center;
    aspect-ratio: 16 / 9;
    background: var(--slds-g-color-surface-container-2, #f3f3f3);
}

.c-tile-image {
    width: 100%;
    height: 100%;
    object-fit: cover;
}

.c-tile-body {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: var(--slds-g-spacing-1, 0.25rem);
    padding: var(--slds-g-spacing-3, 0.75rem);
}

.c-tile-name {
    font-weight: var(--slds-g-font-weight-bold, bold);
    color: var(--slds-g-color-on-surface-3, #03234d);
}

.c-tile-price {
    font-size: var(--slds-g-font-scale-2, 1rem);
    font-weight: var(--slds-g-font-weight-bold, bold);
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `npx sfdx-lwc-jest -- lobautoProductTile`
Expected: PASS, 9 tests.

- [ ] **Step 5: Format and lint**

Run: `npx prettier --write force-app/main/default/lwc/lobautoProductTile && npx eslint force-app/main/default/lwc/lobautoProductTile`
Expected: no ESLint errors. Then rerun `npx sfdx-lwc-jest -- lobautoProductTile` and confirm it still passes after formatting.

---

### Task 4: Filter card (`lobautoProductFilter`)

**Files:**

- Create: `force-app/main/default/lwc/lobautoProductFilter/lobautoProductFilter.js`, `.html` and `.js-meta.xml`
- Test: `force-app/main/default/lwc/lobautoProductFilter/__tests__/lobautoProductFilter.test.js`

**Interfaces:**

- Consumes: the `options` object produced by `buildFilterOptions` (Task 2) and the `value` object shaped like `emptyFilters()` (Task 2).
- Produces: the element `<c-lobauto-product-filter options={…} value={…}>`.
    - Event `filterchange`: `detail` is the **complete** new filter object (the same keys as `emptyFilters()`), with number fields as a `Number` or `null`.
    - Event `clear`: no detail. The parent resets the filters.
    - Each input's `data-name` attribute equals its filter key.

- [ ] **Step 1: Write the failing test**

Create `force-app/main/default/lwc/lobautoProductFilter/__tests__/lobautoProductFilter.test.js`:

```js
import { createElement } from 'lwc';
import LobautoProductFilter from 'c/lobautoProductFilter';

const OPCOES = {
    families: [{ label: 'Mercedes-Benz Cars', value: 'Mercedes-Benz Cars' }],
    tiposDeViatura: [{ label: 'Ligeiro', value: 'Ligeiro' }],
    series: [{ label: 'GLC', value: 'GLC' }],
    segmentos: [{ label: 'SUV', value: 'SUV' }],
    combustiveis: [{ label: 'Diesel', value: 'Diesel' }],
    transmissoes: [{ label: 'Automática', value: 'Automática' }],
    anos: [{ label: '2026', value: '2026' }]
};

// O mesmo formato que emptyFilters() no componente pai.
const SEM_FILTROS = {
    searchTerm: '',
    families: [],
    priceMin: null,
    priceMax: null,
    tiposDeViatura: [],
    serie: '',
    segmentos: [],
    combustiveis: [],
    transmissoes: [],
    anos: [],
    potenciaMin: null,
    potenciaMax: null
};

function criarFiltros() {
    const elemento = createElement('c-lobauto-product-filter', { is: LobautoProductFilter });
    elemento.options = OPCOES;
    elemento.value = SEM_FILTROS;
    document.body.appendChild(elemento);
    return elemento;
}

// O campo do filtro com este nome (o atributo data-name).
function campo(elemento, nome) {
    return elemento.shadowRoot.querySelector(`[data-name="${nome}"]`);
}

function mudar(elementoDoCampo, valor) {
    elementoDoCampo.dispatchEvent(new CustomEvent('change', { detail: { value: valor } }));
}

describe('c-lobauto-product-filter', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('envia o estado completo quando se escolhe uma familia', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'families'), ['Mercedes-Benz Cars']);

        expect(aoMudar).toHaveBeenCalledTimes(1);
        expect(aoMudar.mock.calls[0][0].detail).toEqual({ ...SEM_FILTROS, families: ['Mercedes-Benz Cars'] });
    });

    it('envia o texto da pesquisa', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'searchTerm'), 'glc');

        expect(aoMudar.mock.calls[0][0].detail.searchTerm).toBe('glc');
    });

    it('envia a Serie escolhida', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'serie'), 'GLC');

        expect(aoMudar.mock.calls[0][0].detail.serie).toBe('GLC');
    });

    it('transforma o preco em numero e o campo vazio em null', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'priceMin'), '1000');
        mudar(campo(elemento, 'priceMin'), '');

        expect(aoMudar.mock.calls[0][0].detail.priceMin).toBe(1000);
        expect(aoMudar.mock.calls[1][0].detail.priceMin).toBeNull();
    });

    it('transforma a potencia em numero', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'potenciaMax'), '300');

        expect(aoMudar.mock.calls[0][0].detail.potenciaMax).toBe(300);
    });

    it('a Serie tem a opcao Todas primeiro', () => {
        const elemento = criarFiltros();

        const opcoes = campo(elemento, 'serie').options;
        expect(opcoes[0]).toEqual({ label: 'Todas', value: '' });
        expect(opcoes[1]).toEqual({ label: 'GLC', value: 'GLC' });
    });

    it('mostra todos os grupos de filtros', () => {
        const elemento = criarFiltros();

        const nomes = ['searchTerm', 'families', 'priceMin', 'priceMax', 'tiposDeViatura', 'serie', 'segmentos'];
        const maisNomes = ['combustiveis', 'transmissoes', 'anos', 'potenciaMin', 'potenciaMax'];
        [...nomes, ...maisNomes].forEach((nome) => {
            expect(campo(elemento, nome)).not.toBeNull();
        });
    });

    it('o botao Limpar envia o evento clear', () => {
        const elemento = criarFiltros();
        const aoLimpar = jest.fn();
        elemento.addEventListener('clear', aoLimpar);

        elemento.shadowRoot.querySelector('lightning-button').click();

        expect(aoLimpar).toHaveBeenCalledTimes(1);
    });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx sfdx-lwc-jest -- lobautoProductFilter`
Expected: FAIL with `Cannot find module 'c/lobautoProductFilter'`.

- [ ] **Step 3: Write the component**

Create `force-app/main/default/lwc/lobautoProductFilter/lobautoProductFilter.js-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>67.0</apiVersion>
    <isExposed>false</isExposed>
    <description>A coluna de filtros do separador Catalogo.</description>
</LightningComponentBundle>
```

Create `force-app/main/default/lwc/lobautoProductFilter/lobautoProductFilter.js`:

```js
import { LightningElement, api } from 'lwc';

// A coluna de filtros do Catalogo. Nao guarda dados: recebe do pai as opcoes
// ("options") e o estado actual ("value"). A cada mudanca envia o estado
// completo no evento "filterchange"; o botao Limpar envia o evento "clear".
export default class LobautoProductFilter extends LightningElement {
    @api options;
    @api value;

    // "Todas" e a primeira opcao da Serie e guarda-se como texto vazio.
    get serieOptions() {
        return [{ label: 'Todas', value: '' }, ...this.options.series];
    }

    // Serve a pesquisa, as caixas de escolha e a Serie. O nome do filtro vem
    // do atributo data-name do campo que mudou.
    handleValueChange(event) {
        const filterName = event.target.dataset.name;
        this.sendFilters({ ...this.value, [filterName]: event.detail.value });
    }

    // Os campos de numero dao texto. Um campo vazio quer dizer "sem limite".
    handleNumberChange(event) {
        const filterName = event.target.dataset.name;
        const text = event.detail.value;
        let number = null;
        if (text !== '' && text !== null && text !== undefined) {
            number = Number(text);
        }
        this.sendFilters({ ...this.value, [filterName]: number });
    }

    handleClear() {
        this.dispatchEvent(new CustomEvent('clear'));
    }

    sendFilters(filters) {
        this.dispatchEvent(new CustomEvent('filterchange', { detail: filters }));
    }
}
```

Create `force-app/main/default/lwc/lobautoProductFilter/lobautoProductFilter.html`:

```html
<template>
    <lightning-card title="Filtros" icon-name="utility:filterList">
        <lightning-button slot="actions" label="Limpar" onclick="{handleClear}"></lightning-button>
        <div class="slds-var-p-horizontal_small">
            <lightning-input
                type="search"
                label="Pesquisar"
                placeholder="Nome ou código"
                data-name="searchTerm"
                value="{value.searchTerm}"
                onchange="{handleValueChange}"
            ></lightning-input>

            <lightning-checkbox-group
                class="slds-var-m-top_medium"
                label="Família"
                data-name="families"
                options="{options.families}"
                value="{value.families}"
                onchange="{handleValueChange}"
            ></lightning-checkbox-group>

            <div class="slds-grid slds-gutters_x-small slds-var-m-top_medium">
                <div class="slds-col">
                    <lightning-input
                        type="number"
                        label="Preço mín. (€)"
                        data-name="priceMin"
                        min="0"
                        step="0.01"
                        value="{value.priceMin}"
                        onchange="{handleNumberChange}"
                    ></lightning-input>
                </div>
                <div class="slds-col">
                    <lightning-input
                        type="number"
                        label="Preço máx. (€)"
                        data-name="priceMax"
                        min="0"
                        step="0.01"
                        value="{value.priceMax}"
                        onchange="{handleNumberChange}"
                    ></lightning-input>
                </div>
            </div>

            <h3 class="slds-text-title_caps slds-var-m-top_large slds-var-m-bottom_x-small">
                Características da viatura
            </h3>

            <lightning-checkbox-group
                label="Tipo de viatura"
                data-name="tiposDeViatura"
                options="{options.tiposDeViatura}"
                value="{value.tiposDeViatura}"
                onchange="{handleValueChange}"
            ></lightning-checkbox-group>

            <lightning-combobox
                class="slds-var-m-top_medium"
                label="Série / Modelo"
                placeholder="Todas"
                data-name="serie"
                options="{serieOptions}"
                value="{value.serie}"
                onchange="{handleValueChange}"
            ></lightning-combobox>

            <lightning-checkbox-group
                class="slds-var-m-top_medium"
                label="Segmento"
                data-name="segmentos"
                options="{options.segmentos}"
                value="{value.segmentos}"
                onchange="{handleValueChange}"
            ></lightning-checkbox-group>

            <lightning-checkbox-group
                class="slds-var-m-top_medium"
                label="Combustível"
                data-name="combustiveis"
                options="{options.combustiveis}"
                value="{value.combustiveis}"
                onchange="{handleValueChange}"
            ></lightning-checkbox-group>

            <lightning-checkbox-group
                class="slds-var-m-top_medium"
                label="Transmissão"
                data-name="transmissoes"
                options="{options.transmissoes}"
                value="{value.transmissoes}"
                onchange="{handleValueChange}"
            ></lightning-checkbox-group>

            <lightning-checkbox-group
                class="slds-var-m-top_medium"
                label="Ano"
                data-name="anos"
                options="{options.anos}"
                value="{value.anos}"
                onchange="{handleValueChange}"
            ></lightning-checkbox-group>

            <div class="slds-grid slds-gutters_x-small slds-var-m-top_medium slds-var-m-bottom_small">
                <div class="slds-col">
                    <lightning-input
                        type="number"
                        label="Potência mín. (cv)"
                        data-name="potenciaMin"
                        min="0"
                        step="1"
                        value="{value.potenciaMin}"
                        onchange="{handleNumberChange}"
                    ></lightning-input>
                </div>
                <div class="slds-col">
                    <lightning-input
                        type="number"
                        label="Potência máx. (cv)"
                        data-name="potenciaMax"
                        min="0"
                        step="1"
                        value="{value.potenciaMax}"
                        onchange="{handleNumberChange}"
                    ></lightning-input>
                </div>
            </div>
        </div>
    </lightning-card>
</template>
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `npx sfdx-lwc-jest -- lobautoProductFilter`
Expected: PASS, 8 tests.

If only the "Limpar" test fails because `lightning-button` is `null`, the Jest stub for `lightning-card` does not render the `actions` slot. In that case move the button out of the slot: put `<lightning-button label="Limpar" onclick={handleClear}></lightning-button>` as the last element inside the `slds-var-p-horizontal_small` div, and rerun.

- [ ] **Step 5: Format and lint**

Run: `npx prettier --write force-app/main/default/lwc/lobautoProductFilter && npx eslint force-app/main/default/lwc/lobautoProductFilter`
Expected: no ESLint errors. Rerun `npx sfdx-lwc-jest -- lobautoProductFilter` and confirm it passes.

---

### Task 5: Detail panel (`lobautoProductDetail`)

**Files:**

- Create: `force-app/main/default/lwc/lobautoProductDetail/lobautoProductDetail.js`, `.html`, `.css` and `.js-meta.xml`
- Test: `force-app/main/default/lwc/lobautoProductDetail/__tests__/lobautoProductDetail.test.js`

**Interfaces:**

- Consumes: one `ProductDTO`-shaped object (Task 1), or `undefined` when nothing is selected. It reads `id`, `name`, `price`, `imageUrl` and `isVehicle`.
- Produces: the element `<c-lobauto-product-detail product={…}>`. It has no events, and its "Abrir registo" button navigates to the record page by itself.

- [ ] **Step 1: Write the failing test**

Create `force-app/main/default/lwc/lobautoProductDetail/__tests__/lobautoProductDetail.test.js`:

```js
import { createElement } from 'lwc';
import LobautoProductDetail from 'c/lobautoProductDetail';

const CARRO = {
    id: '01t000000000001',
    name: 'GLC 300 e 4MATIC',
    price: 68500,
    imageUrl: null,
    isVehicle: true
};

const PECA_SEM_PRECO = {
    id: '01t000000000003',
    name: 'Kit de Travões',
    price: null,
    imageUrl: null,
    isVehicle: false
};

function criarDetalhe(produto) {
    const elemento = createElement('c-lobauto-product-detail', { is: LobautoProductDetail });
    elemento.product = produto;
    document.body.appendChild(elemento);
    return elemento;
}

function camposMostrados(elemento) {
    return Array.from(elemento.shadowRoot.querySelectorAll('lightning-output-field')).map((campo) => campo.fieldName);
}

describe('c-lobauto-product-detail', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('sem produto pede para escolher um', () => {
        const elemento = criarDetalhe(undefined);

        expect(elemento.shadowRoot.textContent).toContain('Seleciona um produto para ver os detalhes.');
        expect(elemento.shadowRoot.querySelector('lightning-record-view-form')).toBeNull();
    });

    it('numa viatura mostra as caracteristicas tecnicas', () => {
        const elemento = criarDetalhe(CARRO);

        const formulario = elemento.shadowRoot.querySelector('lightning-record-view-form');
        expect(formulario.recordId).toBe('01t000000000001');
        expect(formulario.objectApiName).toBe('Product2');
        expect(camposMostrados(elemento)).toEqual([
            'Family',
            'ProductCode',
            'SerieModeloMercedes__c',
            'Segmento__c',
            'TipoDeCarrocaria__c',
            'Combustivel__c',
            'Transmissao__c',
            'Tracao__c',
            'PotenciaCv__c',
            'AnoDoModelo__c',
            'NumeroDeLugares__c',
            'NumeroDePortas__c',
            'ConsumoCombinadoL100km__c',
            'EmissoesCO2GKm__c',
            'GarantiaMeses__c'
        ]);
    });

    it('numa peca ou plano mostra codigo, descricao e duracao', () => {
        const elemento = criarDetalhe(PECA_SEM_PRECO);

        expect(camposMostrados(elemento)).toEqual(['Family', 'ProductCode', 'Description', 'DuracaoDoPlanoMeses__c']);
    });

    it('mostra o nome e o preco em euros', () => {
        const elemento = criarDetalhe(CARRO);

        expect(elemento.shadowRoot.querySelector('h2').textContent).toBe('GLC 300 e 4MATIC');
        const preco = elemento.shadowRoot.querySelector('lightning-formatted-number');
        expect(preco.value).toBe(68500);
        expect(preco.currencyCode).toBe('EUR');
    });

    it('sem preco diz "Sem preço"', () => {
        const elemento = criarDetalhe(PECA_SEM_PRECO);

        expect(elemento.shadowRoot.textContent).toContain('Sem preço');
        expect(elemento.shadowRoot.querySelector('lightning-formatted-number')).toBeNull();
    });

    it('tem o botao para abrir o registo', () => {
        const elemento = criarDetalhe(CARRO);

        const botao = elemento.shadowRoot.querySelector('lightning-button');
        expect(botao.label).toBe('Abrir registo');
    });

    it('se a imagem falhar volta ao icone', async () => {
        const elemento = criarDetalhe({ ...CARRO, imageUrl: 'https://example.com/nao-existe.jpg' });

        elemento.shadowRoot.querySelector('img').dispatchEvent(new CustomEvent('error'));
        await Promise.resolve();

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon').iconName).toBe('standard:product');
    });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx sfdx-lwc-jest -- lobautoProductDetail`
Expected: FAIL with `Cannot find module 'c/lobautoProductDetail'`.

- [ ] **Step 3: Write the component**

Create `force-app/main/default/lwc/lobautoProductDetail/lobautoProductDetail.js-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>67.0</apiVersion>
    <isExposed>false</isExposed>
    <description>O painel de detalhe do separador Catalogo.</description>
</LightningComponentBundle>
```

Create `force-app/main/default/lwc/lobautoProductDetail/lobautoProductDetail.js`:

```js
import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

// Os campos que o detalhe mostra. As viaturas tem caracteristicas tecnicas;
// as pecas e os planos tem descricao e duracao do plano.
const VEHICLE_FIELDS = [
    'Family',
    'ProductCode',
    'SerieModeloMercedes__c',
    'Segmento__c',
    'TipoDeCarrocaria__c',
    'Combustivel__c',
    'Transmissao__c',
    'Tracao__c',
    'PotenciaCv__c',
    'AnoDoModelo__c',
    'NumeroDeLugares__c',
    'NumeroDePortas__c',
    'ConsumoCombinadoL100km__c',
    'EmissoesCO2GKm__c',
    'GarantiaMeses__c'
];
const OTHER_FIELDS = ['Family', 'ProductCode', 'Description', 'DuracaoDoPlanoMeses__c'];

// O painel da direita do Catalogo: mostra o produto escolhido. Os campos vem
// pelo lightning-record-view-form, que respeita as permissoes de campo sem
// precisar de Apex.
export default class LobautoProductDetail extends NavigationMixin(LightningElement) {
    @api product;

    // O endereco de uma imagem que ja falhou, para nao a tentar mostrar outra vez.
    failedImageUrl = null;

    get fieldNames() {
        if (this.product.isVehicle) {
            return VEHICLE_FIELDS;
        }
        return OTHER_FIELDS;
    }

    get showImage() {
        return Boolean(this.product.imageUrl) && this.product.imageUrl !== this.failedImageUrl;
    }

    get hasPrice() {
        return this.product.price !== null && this.product.price !== undefined;
    }

    // Se o endereco da imagem falhar, mostra-se o icone em vez de uma imagem partida.
    handleImageError() {
        this.failedImageUrl = this.product.imageUrl;
    }

    handleOpenRecord() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.product.id,
                objectApiName: 'Product2',
                actionName: 'view'
            }
        });
    }
}
```

Create `force-app/main/default/lwc/lobautoProductDetail/lobautoProductDetail.html`:

```html
<template>
    <lightning-card title="Detalhe" icon-name="standard:product">
        <div class="slds-var-p-horizontal_small">
            <template lwc:if="{product}">
                <template lwc:if="{showImage}">
                    <img
                        class="c-detail-image"
                        src="{product.imageUrl}"
                        alt="{product.name}"
                        onerror="{handleImageError}"
                    />
                </template>
                <template lwc:else>
                    <div class="c-detail-placeholder">
                        <lightning-icon
                            icon-name="standard:product"
                            size="large"
                            alternative-text="Produto sem imagem"
                        ></lightning-icon>
                    </div>
                </template>

                <h2 class="slds-text-heading_medium slds-var-m-top_small">{product.name}</h2>
                <p class="slds-text-heading_small slds-var-m-bottom_small">
                    <template lwc:if="{hasPrice}">
                        <lightning-formatted-number
                            value="{product.price}"
                            format-style="currency"
                            currency-code="EUR"
                        ></lightning-formatted-number>
                    </template>
                    <template lwc:else>Sem preço</template>
                </p>

                <lightning-button
                    label="Abrir registo"
                    icon-name="utility:open"
                    onclick="{handleOpenRecord}"
                ></lightning-button>

                <div class="slds-var-m-top_medium">
                    <lightning-record-view-form record-id="{product.id}" object-api-name="Product2">
                        <template for:each="{fieldNames}" for:item="fieldName">
                            <lightning-output-field key="{fieldName}" field-name="{fieldName}"></lightning-output-field>
                        </template>
                    </lightning-record-view-form>
                </div>
            </template>
            <template lwc:else>
                <p class="slds-text-color_weak">Seleciona um produto para ver os detalhes.</p>
            </template>
        </div>
    </lightning-card>
</template>
```

Create `force-app/main/default/lwc/lobautoProductDetail/lobautoProductDetail.css`:

```css
.c-detail-image,
.c-detail-placeholder {
    width: 100%;
    aspect-ratio: 16 / 9;
    border-radius: var(--slds-g-radius-border-2, 0.5rem);
}

.c-detail-image {
    object-fit: cover;
}

.c-detail-placeholder {
    display: flex;
    align-items: center;
    justify-content: center;
    background: var(--slds-g-color-surface-container-2, #f3f3f3);
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `npx sfdx-lwc-jest -- lobautoProductDetail`
Expected: PASS, 7 tests.

(The navigation of "Abrir registo" is not tested in Jest: the default `lightning/navigation` stub gives no way to read the call. It is checked on the live page in Task 8.)

- [ ] **Step 5: Format and lint**

Run: `npx prettier --write force-app/main/default/lwc/lobautoProductDetail && npx eslint force-app/main/default/lwc/lobautoProductDetail`
Expected: no ESLint errors. Rerun `npx sfdx-lwc-jest -- lobautoProductDetail` and confirm it passes.

---

### Task 6: The page component (`lobautoProductExplorer`)

**Files:**

- Create: `force-app/main/default/lwc/lobautoProductExplorer/lobautoProductExplorer.js`, `.html`, `.css` and `.js-meta.xml`
- Test: `force-app/main/default/lwc/lobautoProductExplorer/__tests__/lobautoProductExplorer.test.js`

**Interfaces:**

- Consumes:
    - `getProducts` from Task 1.
    - `emptyFilters`, `filterProducts` and `buildFilterOptions` from Task 2.
    - `c-lobauto-product-tile` (Task 3), which takes `product` and `selected` and fires `productselect` with the id.
    - `c-lobauto-product-filter` (Task 4), which takes `options` and `value` and fires `filterchange` (full state) and `clear`.
    - `c-lobauto-product-detail` (Task 5), which takes `product`.
- Produces: the LWC `lobautoProductExplorer`, exposed on `lightning__AppPage`. Task 7 places it on the App Page.

- [ ] **Step 1: Write the failing test**

Create `force-app/main/default/lwc/lobautoProductExplorer/__tests__/lobautoProductExplorer.test.js`:

```js
import { createElement } from 'lwc';
import LobautoProductExplorer from 'c/lobautoProductExplorer';
import getProducts from '@salesforce/apex/LobautoProductExplorerController.getProducts';
import { emptyFilters } from '../productFilters';

jest.mock(
    '@salesforce/apex/LobautoProductExplorerController.getProducts',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

// Uma lista de produtos de teste: o primeiro e uma peca, os outros sao carros.
// 14 produtos chegam para duas paginas de 12.
function produtos(quantidade) {
    const lista = [];
    for (let numero = 1; numero <= quantidade; numero++) {
        let familia = 'Mercedes-Benz Cars';
        if (numero === 1) {
            familia = 'Peças e Serviços';
        }
        lista.push({
            id: `01t00000000000${numero}`,
            name: `Produto ${numero}`,
            productCode: `P${numero}`,
            family: familia,
            price: 1000 * numero,
            imageUrl: null,
            isVehicle: numero !== 1
        });
    }
    return lista;
}

function criarCatalogo() {
    const elemento = createElement('c-lobauto-product-explorer', { is: LobautoProductExplorer });
    document.body.appendChild(elemento);
    return elemento;
}

// Deixa o LWC voltar a desenhar depois de uma mudanca.
async function esperarDesenho() {
    await Promise.resolve();
    await Promise.resolve();
}

function cartoes(elemento) {
    return elemento.shadowRoot.querySelectorAll('c-lobauto-product-tile');
}

function botao(elemento, texto) {
    return Array.from(elemento.shadowRoot.querySelectorAll('lightning-button')).find(
        (encontrado) => encontrado.label === texto
    );
}

function filtrar(elemento, alteracoes) {
    const filtros = elemento.shadowRoot.querySelector('c-lobauto-product-filter');
    filtros.dispatchEvent(new CustomEvent('filterchange', { detail: { ...emptyFilters(), ...alteracoes } }));
}

describe('c-lobauto-product-explorer', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('mostra um spinner enquanto carrega', () => {
        const elemento = criarCatalogo();

        expect(elemento.shadowRoot.querySelector('lightning-spinner')).not.toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-card').title).toBe('Produtos');
    });

    it('mostra 12 cartoes na primeira pagina e o total no titulo', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        expect(cartoes(elemento).length).toBe(12);
        expect(elemento.shadowRoot.querySelector('lightning-card').title).toBe('14 produtos');
        expect(elemento.shadowRoot.textContent).toContain('Página 1 de 2');
        expect(botao(elemento, 'Anterior').disabled).toBe(true);
    });

    it('passa para a pagina seguinte e volta', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        botao(elemento, 'Seguinte').click();
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(2);
        expect(elemento.shadowRoot.textContent).toContain('Página 2 de 2');
        expect(botao(elemento, 'Seguinte').disabled).toBe(true);

        botao(elemento, 'Anterior').click();
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(12);
    });

    it('um filtro volta a pagina 1 e reduz a lista', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        botao(elemento, 'Seguinte').click();
        await esperarDesenho();

        filtrar(elemento, { families: ['Mercedes-Benz Cars'] });
        await esperarDesenho();

        expect(elemento.shadowRoot.querySelector('lightning-card').title).toBe('13 produtos');
        expect(elemento.shadowRoot.textContent).toContain('Página 1 de 2');
        expect(cartoes(elemento).length).toBe(12);
    });

    it('passa as opcoes dos filtros tiradas dos produtos', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(3));
        await esperarDesenho();

        const filtros = elemento.shadowRoot.querySelector('c-lobauto-product-filter');
        expect(filtros.options.families).toEqual([
            { label: 'Mercedes-Benz Cars', value: 'Mercedes-Benz Cars' },
            { label: 'Peças e Serviços', value: 'Peças e Serviços' }
        ]);
    });

    it('sem resultados mostra a mensagem, e Limpar filtros repoe tudo', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        filtrar(elemento, { priceMin: 1000, priceMax: 10 });
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(0);
        expect(elemento.shadowRoot.textContent).toContain('Nenhum produto corresponde aos filtros.');

        botao(elemento, 'Limpar filtros').click();
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(12);
    });

    it('o evento clear dos filtros repoe tudo', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        filtrar(elemento, { searchTerm: 'nada disto' });
        await esperarDesenho();

        elemento.shadowRoot.querySelector('c-lobauto-product-filter').dispatchEvent(new CustomEvent('clear'));
        await esperarDesenho();

        expect(cartoes(elemento).length).toBe(12);
        expect(elemento.shadowRoot.querySelector('c-lobauto-product-filter').value).toEqual(emptyFilters());
    });

    it('mostra o erro do servidor', async () => {
        const elemento = criarCatalogo();
        getProducts.error({ message: 'Sem acesso ao catálogo' });
        await esperarDesenho();

        expect(elemento.shadowRoot.querySelector('lightning-spinner')).toBeNull();
        expect(elemento.shadowRoot.querySelector('.slds-text-color_error').textContent).toBe('Sem acesso ao catálogo');
    });

    it('clicar num cartao mostra o produto no detalhe e marca o cartao', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        cartoes(elemento)[1].dispatchEvent(new CustomEvent('productselect', { detail: '01t000000000002' }));
        await esperarDesenho();

        const detalhe = elemento.shadowRoot.querySelector('c-lobauto-product-detail');
        expect(detalhe.product.id).toBe('01t000000000002');
        expect(cartoes(elemento)[1].selected).toBe(true);
        expect(cartoes(elemento)[0].selected).toBe(false);
    });

    it('o produto escolhido fica no detalhe mesmo que um filtro o esconda', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        cartoes(elemento)[1].dispatchEvent(new CustomEvent('productselect', { detail: '01t000000000002' }));
        await esperarDesenho();

        filtrar(elemento, { families: ['Peças e Serviços'] });
        await esperarDesenho();

        expect(cartoes(elemento).length).toBe(1);
        const detalhe = elemento.shadowRoot.querySelector('c-lobauto-product-detail');
        expect(detalhe.product.id).toBe('01t000000000002');
    });
});
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `npx sfdx-lwc-jest -- lobautoProductExplorer.test`
Expected: FAIL with `Cannot find module 'c/lobautoProductExplorer'`.

- [ ] **Step 3: Write the component**

Create `force-app/main/default/lwc/lobautoProductExplorer/lobautoProductExplorer.js-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>67.0</apiVersion>
    <isExposed>true</isExposed>
    <masterLabel>Lobauto Catálogo de Produtos</masterLabel>
    <description>Grelha de produtos com filtros e detalhe, para o separador Catalogo.</description>
    <targets>
        <target>lightning__AppPage</target>
    </targets>
</LightningComponentBundle>
```

Create `force-app/main/default/lwc/lobautoProductExplorer/lobautoProductExplorer.js`:

```js
import { LightningElement, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getProducts from '@salesforce/apex/LobautoProductExplorerController.getProducts';
import { emptyFilters, filterProducts, buildFilterOptions } from './productFilters';

// Quantos cartoes cabem numa pagina da grelha.
const PAGE_SIZE = 12;

// O separador Catalogo. Carrega os produtos uma vez e junta as tres colunas:
// filtros, grelha e detalhe. Guarda os filtros, a pagina e o produto escolhido.
export default class LobautoProductExplorer extends NavigationMixin(LightningElement) {
    products = [];
    filterOptions = buildFilterOptions([]);
    filters = emptyFilters();
    pageNumber = 1;
    selectedProductId = null;
    isLoading = true;
    errorMessage = '';

    @wire(getProducts)
    receiveProducts({ data, error }) {
        if (data) {
            this.products = data;
            this.filterOptions = buildFilterOptions(data);
            this.errorMessage = '';
            this.isLoading = false;
        } else if (error) {
            this.products = [];
            this.errorMessage = readErrorMessage(error);
            this.isLoading = false;
        }
    }

    get filteredProducts() {
        return filterProducts(this.products, this.filters);
    }

    get resultLabel() {
        if (this.isLoading) {
            return 'Produtos';
        }
        const count = this.filteredProducts.length;
        if (count === 1) {
            return '1 produto';
        }
        return `${count} produtos`;
    }

    get hasResults() {
        return this.filteredProducts.length > 0;
    }

    get totalPages() {
        return Math.max(1, Math.ceil(this.filteredProducts.length / PAGE_SIZE));
    }

    get pageLabel() {
        return `Página ${this.pageNumber} de ${this.totalPages}`;
    }

    get isFirstPage() {
        return this.pageNumber === 1;
    }

    get isLastPage() {
        return this.pageNumber >= this.totalPages;
    }

    // Os cartoes da pagina actual, cada um a saber se e o escolhido.
    get pageTiles() {
        const start = (this.pageNumber - 1) * PAGE_SIZE;
        const pageProducts = this.filteredProducts.slice(start, start + PAGE_SIZE);
        return pageProducts.map((product) => ({
            id: product.id,
            product: product,
            isSelected: product.id === this.selectedProductId
        }));
    }

    // Procura na lista completa, e nao so na filtrada: o produto escolhido
    // continua no detalhe mesmo que um filtro esconda o cartao.
    get selectedProduct() {
        return this.products.find((product) => product.id === this.selectedProductId);
    }

    handleFilterChange(event) {
        this.filters = event.detail;
        this.pageNumber = 1;
    }

    handleClearFilters() {
        this.filters = emptyFilters();
        this.pageNumber = 1;
    }

    handleProductSelect(event) {
        this.selectedProductId = event.detail;
    }

    handlePreviousPage() {
        this.pageNumber = this.pageNumber - 1;
    }

    handleNextPage() {
        this.pageNumber = this.pageNumber + 1;
    }

    // Abre a lista normal de Produtos, para quem precisar das vistas de lista.
    handleViewList() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Product2',
                actionName: 'list'
            },
            state: {
                filterName: 'AllProducts'
            }
        });
    }
}

// A mensagem de erro que vem do Apex, ou uma mensagem generica.
function readErrorMessage(error) {
    if (error && error.body && error.body.message) {
        return error.body.message;
    }
    return 'Não foi possível carregar os produtos.';
}
```

Create `force-app/main/default/lwc/lobautoProductExplorer/lobautoProductExplorer.html`:

```html
<template>
    <lightning-layout multiple-rows>
        <lightning-layout-item size="12" medium-device-size="4" large-device-size="3" padding="around-small">
            <c-lobauto-product-filter
                options="{filterOptions}"
                value="{filters}"
                onfilterchange="{handleFilterChange}"
                onclear="{handleClearFilters}"
            ></c-lobauto-product-filter>
        </lightning-layout-item>

        <lightning-layout-item size="12" medium-device-size="8" large-device-size="6" padding="around-small">
            <lightning-card title="{resultLabel}" icon-name="standard:product">
                <lightning-button
                    slot="actions"
                    label="Ver lista"
                    icon-name="utility:list"
                    onclick="{handleViewList}"
                ></lightning-button>
                <div class="slds-var-p-horizontal_small">
                    <template lwc:if="{isLoading}">
                        <div class="c-loading slds-is-relative">
                            <lightning-spinner alternative-text="A carregar produtos" size="medium"></lightning-spinner>
                        </div>
                    </template>
                    <template lwc:elseif="{errorMessage}">
                        <p class="slds-text-color_error">{errorMessage}</p>
                    </template>
                    <template lwc:elseif="{hasResults}">
                        <div class="slds-grid slds-wrap slds-gutters_x-small">
                            <template for:each="{pageTiles}" for:item="tile">
                                <div
                                    key="{tile.id}"
                                    class="slds-col slds-size_1-of-1 slds-small-size_1-of-2 slds-large-size_1-of-3 slds-var-p-bottom_small"
                                >
                                    <c-lobauto-product-tile
                                        product="{tile.product}"
                                        selected="{tile.isSelected}"
                                        onproductselect="{handleProductSelect}"
                                    ></c-lobauto-product-tile>
                                </div>
                            </template>
                        </div>
                        <div
                            class="slds-grid slds-grid_align-spread slds-grid_vertical-align-center slds-var-p-top_small"
                        >
                            <lightning-button
                                label="Anterior"
                                icon-name="utility:chevronleft"
                                disabled="{isFirstPage}"
                                onclick="{handlePreviousPage}"
                            ></lightning-button>
                            <span class="slds-text-body_small">{pageLabel}</span>
                            <lightning-button
                                label="Seguinte"
                                icon-name="utility:chevronright"
                                icon-position="right"
                                disabled="{isLastPage}"
                                onclick="{handleNextPage}"
                            ></lightning-button>
                        </div>
                    </template>
                    <template lwc:else>
                        <div class="slds-text-align_center slds-var-p-around_medium">
                            <p class="slds-var-m-bottom_small">Nenhum produto corresponde aos filtros.</p>
                            <lightning-button label="Limpar filtros" onclick="{handleClearFilters}"></lightning-button>
                        </div>
                    </template>
                </div>
            </lightning-card>
        </lightning-layout-item>

        <lightning-layout-item size="12" large-device-size="3" padding="around-small">
            <c-lobauto-product-detail product="{selectedProduct}"></c-lobauto-product-detail>
        </lightning-layout-item>
    </lightning-layout>
</template>
```

Create `force-app/main/default/lwc/lobautoProductExplorer/lobautoProductExplorer.css`:

```css
/* Espaco para o spinner aparecer enquanto os produtos carregam. Nao existe
   hook SLDS para alturas, por isso o valor e escrito de proposito. */
.c-loading {
    min-height: 10rem;
}
```

- [ ] **Step 4: Run the test to verify it passes**

Run: `npx sfdx-lwc-jest -- lobautoProductExplorer`
Expected: PASS for both test files in that folder, 28 tests in total (18 from `productFilters` and 10 from `lobautoProductExplorer`).

(The "Ver lista" navigation is not tested in Jest, for the same reason as "Abrir registo" in Task 5. It is checked on the live page in Task 8.)

- [ ] **Step 5: Format, lint and run every Jest test**

Run: `npx prettier --write force-app/main/default/lwc/lobautoProductExplorer && npx eslint force-app/main/default/lwc/lobautoProductExplorer && npx sfdx-lwc-jest`
Expected: no ESLint errors. All suites pass, including the existing `lobautoLandingPage` and `lobautoWebToLead` tests.

- [ ] **Step 6: Deploy the four components**

Run in PowerShell:

```powershell
sf project deploy start -o LobautoOrg --source-dir force-app/main/default/lwc/lobautoProductTile --source-dir force-app/main/default/lwc/lobautoProductFilter --source-dir force-app/main/default/lwc/lobautoProductDetail --source-dir force-app/main/default/lwc/lobautoProductExplorer --wait 15
```

Expected: `Status: Succeeded`, 4 components. Nothing is visible to users yet, because no page holds the component.

---

### Task 7: Page, tab, app navigation and access

**Files:**

- Create: `force-app/main/default/flexipages/Lobauto_Catalogo.flexipage-meta.xml`
- Create: `force-app/main/default/tabs/Lobauto_Catalogo.tab-meta.xml`
- Modify: `force-app/main/default/applications/LOBAUTO.app-meta.xml:238` (after `<tabs>standard-Product2</tabs>`)
- Modify: `force-app/main/default/permissionsets/Vendas_Base.permissionset-meta.xml` (lines 7-10, around 688-691, and before 938)

**Interfaces:**

- Consumes: the LWC `lobautoProductExplorer` (Task 6) and the Apex class `LobautoProductExplorerController` (Task 1), both already deployed.
- Produces: the tab `Lobauto_Catalogo` at URL `/lightning/n/Lobauto_Catalogo`, which Task 8 checks.

- [ ] **Step 1: Check the org still matches the local files before editing them**

Run in PowerShell. It retrieves into the Windows temp folder, outside the project, so no project file is touched:

```powershell
$copia = "$env:TEMP\lobauto-orgcopy"
Remove-Item -Recurse -Force $copia -ErrorAction SilentlyContinue
sf project retrieve start -o LobautoOrg -m "CustomApplication:LOBAUTO" -m "PermissionSet:Vendas_Base" --output-dir $copia
$appDoOrg = (Get-ChildItem -Recurse $copia -Filter "LOBAUTO.app-meta.xml" | Select-Object -First 1).FullName
$permDoOrg = (Get-ChildItem -Recurse $copia -Filter "Vendas_Base.permissionset-meta.xml" | Select-Object -First 1).FullName
git diff --no-index --ignore-cr-at-eol --stat $appDoOrg force-app/main/default/applications/LOBAUTO.app-meta.xml
git diff --no-index --ignore-cr-at-eol --stat $permDoOrg force-app/main/default/permissionsets/Vendas_Base.permissionset-meta.xml
```

Expected: both `git diff` commands print nothing, which means the org and the local files are the same. If either one prints a change, **stop and show that diff to the user** (rerun without `--stat`). Deploying the local file would overwrite whatever changed in the org.

- [ ] **Step 2: Create the App Page**

Create `force-app/main/default/flexipages/Lobauto_Catalogo.flexipage-meta.xml`:

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<FlexiPage xmlns="http://soap.sforce.com/2006/04/metadata">
    <description>Separador Catalogo: grelha de produtos com filtros (componente lobautoProductExplorer).</description>
    <flexiPageRegions>
        <itemInstances>
            <componentInstance>
                <componentName>lobautoProductExplorer</componentName>
                <identifier>c_lobautoProductExplorer</identifier>
            </componentInstance>
        </itemInstances>
        <name>main</name>
        <type>Region</type>
    </flexiPageRegions>
    <masterLabel>Catálogo</masterLabel>
    <template>
        <name>flexipage:defaultAppHomeTemplate</name>
    </template>
    <type>AppPage</type>
</FlexiPage>
```

- [ ] **Step 3: Create the tab**

Create `force-app/main/default/tabs/Lobauto_Catalogo.tab-meta.xml` (`Custom31: Car` is the SLDS car icon):

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<CustomTab xmlns="http://soap.sforce.com/2006/04/metadata">
    <description>Grelha de produtos com filtros e detalhe.</description>
    <flexiPage>Lobauto_Catalogo</flexiPage>
    <label>Catálogo</label>
    <motif>Custom31: Car</motif>
</CustomTab>
```

- [ ] **Step 4: Put the tab in the LOBAUTO app, right after Produtos**

In `force-app/main/default/applications/LOBAUTO.app-meta.xml`, replace:

```xml
    <tabs>standard-Product2</tabs>
    <tabs>standard-Asset</tabs>
```

with:

```xml
    <tabs>standard-Product2</tabs>
    <tabs>Lobauto_Catalogo</tabs>
    <tabs>standard-Asset</tabs>
```

- [ ] **Step 5: Give Vendas Base the class, the Description field and the tab**

In `force-app/main/default/permissionsets/Vendas_Base.permissionset-meta.xml`, make these three edits.

Replace:

```xml
<classAccesses>
        <apexClass>CpcvAutomatico</apexClass>
        <enabled>true</enabled>
    </classAccesses>
```

with:

```xml
    <classAccesses>
        <apexClass>CpcvAutomatico</apexClass>
        <enabled>true</enabled>
    </classAccesses>
    <classAccesses>
        <apexClass>LobautoProductExplorerController</apexClass>
        <enabled>true</enabled>
    </classAccesses>
```

Replace:

```xml
        <field>Product2.ConsumoCombinadoL100km__c</field>
        <readable>true</readable>
    </fieldPermissions>
```

with:

```xml
        <field>Product2.ConsumoCombinadoL100km__c</field>
        <readable>true</readable>
    </fieldPermissions>
    <fieldPermissions>
        <editable>false</editable>
        <field>Product2.Description</field>
        <readable>true</readable>
    </fieldPermissions>
```

Replace:

```xml
<tabSettings>
        <tab>standard-Account</tab>
        <visibility>Visible</visibility>
    </tabSettings>
```

with:

```xml
    <tabSettings>
        <tab>Lobauto_Catalogo</tab>
        <visibility>Visible</visibility>
    </tabSettings>
    <tabSettings>
        <tab>standard-Account</tab>
        <visibility>Visible</visibility>
    </tabSettings>
```

- [ ] **Step 6: Format the new and changed XML**

Run: `npx prettier --write force-app/main/default/flexipages/Lobauto_Catalogo.flexipage-meta.xml force-app/main/default/tabs/Lobauto_Catalogo.tab-meta.xml`
Do **not** run Prettier on `LOBAUTO.app-meta.xml` or `Vendas_Base.permissionset-meta.xml`: they hold the user's staged work, and the diff must stay limited to the lines added above. Check that with `git diff force-app/main/default/applications/LOBAUTO.app-meta.xml force-app/main/default/permissionsets/Vendas_Base.permissionset-meta.xml`. Expected: only the added lines from Steps 4 and 5.

- [ ] **Step 7: Dry-run the deploy**

Run in PowerShell:

```powershell
sf project deploy start --dry-run -o LobautoOrg --source-dir force-app/main/default/flexipages/Lobauto_Catalogo.flexipage-meta.xml --source-dir force-app/main/default/tabs/Lobauto_Catalogo.tab-meta.xml --source-dir force-app/main/default/applications/LOBAUTO.app-meta.xml --source-dir force-app/main/default/permissionsets/Vendas_Base.permissionset-meta.xml --wait 15
```

Expected: `Status: Succeeded` for all four components. Two known fixes:

- If the error names the FlexiPage component (for example "component lobautoProductExplorer not found"), change `<componentName>` to `c:lobautoProductExplorer` and dry-run again.
- If the error names the motif, change it to `Custom13: Box` and dry-run again.

- [ ] **Step 8: Deploy for real**

Run the same command without `--dry-run`.
Expected: `Status: Succeeded`.

- [ ] **Step 9: Check the access landed in the org**

Run in PowerShell:

```powershell
sf data query -o LobautoOrg -q "SELECT Name, Visibility FROM PermissionSetTabSetting WHERE Parent.Name = 'Vendas_Base' AND Name = 'Lobauto_Catalogo'"
sf data query -o LobautoOrg -q "SELECT PermissionsRead FROM FieldPermissions WHERE Parent.Name = 'Vendas_Base' AND Field = 'Product2.Description'"
sf data query -o LobautoOrg -q "SELECT Id FROM ApexClass WHERE Name = 'LobautoProductExplorerController'"
sf data query -o LobautoOrg -q "SELECT SetupEntityId FROM SetupEntityAccess WHERE Parent.Name = 'Vendas_Base' AND SetupEntityType = 'ApexClass'"
```

Expected:

- One tab row for `Lobauto_Catalogo`, visible (the API reports "Visible" as `DefaultOn`).
- One `FieldPermissions` row with `PermissionsRead = true`.
- The Id from the `ApexClass` query appears in the `SetupEntityId` list, next to the one for `CpcvAutomatico`.

---

### Task 8: Check the finished tab on the live org

**Files:** none are created. This task only checks the result and fixes it if needed.

**Interfaces:**

- Consumes: everything from Tasks 1–7, deployed.
- Produces: a verified tab, and the list of changed files for the user.

- [ ] **Step 1: Run the SLDS linter on the four components**

Run: `npx @salesforce-ux/slds-linter@latest lint force-app/main/default/lwc/lobautoProductExplorer force-app/main/default/lwc/lobautoProductFilter force-app/main/default/lwc/lobautoProductTile force-app/main/default/lwc/lobautoProductDetail`
Expected: 0 violations. Fix any violation in the named file, using only hooks checked with the `design-systems-slds-apply` search scripts. Rerun Jest for that component, then redeploy it with the Task 6 Step 6 command.

- [ ] **Step 2: Check the whole change set is formatted and lint-clean**

Run:

```bash
npx prettier --check force-app/main/default/classes/LobautoProductExplorerController*.cls "force-app/main/default/lwc/lobautoProduct*/**" force-app/main/default/flexipages/Lobauto_Catalogo.flexipage-meta.xml force-app/main/default/tabs/Lobauto_Catalogo.tab-meta.xml
npx eslint force-app/main/default/lwc/lobautoProductExplorer force-app/main/default/lwc/lobautoProductFilter force-app/main/default/lwc/lobautoProductTile force-app/main/default/lwc/lobautoProductDetail
npx sfdx-lwc-jest
```

Expected: Prettier reports "All matched files use Prettier code style!", ESLint reports nothing, and every Jest suite passes.

- [ ] **Step 3: Screenshot the live tab**

Run in PowerShell. The URL contains a session id, so do not paste it anywhere:

```powershell
$url = (sf org open -o LobautoOrg --path "/lightning/n/Lobauto_Catalogo" --url-only --json | ConvertFrom-Json).result.url
$png = "$env:TEMP\lobauto-catalogo.png"
& "C:\Program Files\Google\Chrome\Application\chrome.exe" --headless --disable-gpu --hide-scrollbars --window-size=1600,1200 --virtual-time-budget=30000 --screenshot="$png" $url
```

Then open `$env:TEMP\lobauto-catalogo.png` with the Read tool and **look at it**. Expected:

- The Catálogo tab sits right after Produtos in the nav bar.
- Filters are on the left, the grid in the middle titled "47 produtos" with 12 tiles, and "Detalhe" on the right with the empty message.
- Tiles show the product icon, name, code, family badge and a € price.
- There are no error messages.

If the screenshot shows the login page or a half-loaded page, rerun with `--virtual-time-budget=60000`.

- [ ] **Step 4: Confirm the tab works as the salesperson, not only as admin**

The Apex test `aComercialB2CVeOsPrecosEAsCaracteristicas` already proves the B2C salesperson gets the data. Task 7 Step 9 proves she gets the tab and the class. Confirm she holds Vendas Base through her group:

```powershell
sf data query -o LobautoOrg -q "SELECT Assignee.Name, PermissionSetGroup.DeveloperName FROM PermissionSetAssignment WHERE PermissionSetGroup.DeveloperName IN ('Comercial_B2C','Comercial_B2B') AND Assignee.IsActive = true"
```

Expected: Flávia Barros → `Comercial_B2C` and Ricardo Fonseca → `Comercial_B2B`. Both groups contain Vendas Base.

- [ ] **Step 5: Confirm nothing around the change moved**

Run in PowerShell:

```powershell
sf data query -o LobautoOrg -q "SELECT COUNT(Id) total FROM Product2 WHERE IsActive = TRUE"
```

Expected: `47`. The grid only reads data, so the count must be unchanged.

Then run `git status --short` and check the only **new** untracked or modified paths are the ones in this plan's file map. Everything else must be exactly as the user left it: their staged files keep their `M `/`A ` state.

- [ ] **Step 6: Hand over to the user**

Report:

- The Catálogo tab is live, with the screenshot's findings.
- The Apex tests (5) and Jest suites that passed.
- What still needs one click by a person, because it can't be automated here: "Abrir registo" opens the product record, and "Ver lista" opens the Produtos list view.
- The uncommitted files, grouped as new versus modified, and a reminder that `LOBAUTO.app-meta.xml` and `Vendas_Base.permissionset-meta.xml` now mix their staged changes with the new lines.
- Side note, out of scope: `LobautoVehicleCatalogController` (the site catalogue) selects `DisplayUrl`. The spike showed that field is unreadable to the B2C salesperson. It may also be unreadable to the site's guest user, which would make that catalogue fail, so it is worth a check.
