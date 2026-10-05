/**
 * Testa o catalogo que o agente Consultor de Frota recebe: cada modelo do
 * catalogo de frota com o preco e as viaturas em stock, e os planos de
 * manutencao como extra.
 *
 * Usa dados criados aqui e corre como o comercial B2B, porque o agente corre
 * como o comercial que carrega no botao: tem de ser ele a ver o catalogo e o
 * stock.
 */
@IsTest
private class ConsultarCatalogoDeFrotaTest {
    private static User comercialB2B() {
        return [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'Comercial B2B Lobauto' AND IsActive = TRUE
            LIMIT 1
        ];
    }

    private static Asset viatura(Account dono, Product2 modelo, String matricula, String estado) {
        Asset nova = new Asset(
            Name = modelo.Name + ' - ' + matricula,
            AccountId = dono.Id,
            Product2Id = modelo.Id,
            Matricula__c = matricula,
            EstadoDeStock__c = estado,
            Condicao__c = 'Novo',
            Quilometragem__c = 10
        );
        if (estado == 'Vendido') {
            nova.PurchaseDate = Date.today();
        }
        return nova;
    }

    @TestSetup
    static void criarCatalogo() {
        Product2 carrinha = new Product2(Name = 'Teste Vito', Family = 'Mercedes-Benz Vans', IsActive = true);
        Product2 plano = new Product2(
            Name = 'Teste Manutencao 48 meses',
            Family = 'Planos de Manutenção',
            IsActive = true,
            DuracaoDoPlanoMeses__c = 48
        );
        Product2 foraDoCatalogo = new Product2(
            Name = 'Teste Fora do Catalogo',
            Family = 'Mercedes-Benz Cars',
            IsActive = true
        );
        insert new List<Product2>{ carrinha, plano, foraDoCatalogo };

        // Um produto so entra noutro price book depois de estar no standard.
        Id standard = Test.getStandardPricebookId();
        insert new List<PricebookEntry>{
            new PricebookEntry(Pricebook2Id = standard, Product2Id = carrinha.Id, UnitPrice = 36000, IsActive = true),
            new PricebookEntry(Pricebook2Id = standard, Product2Id = plano.Id, UnitPrice = 6000, IsActive = true),
            new PricebookEntry(
                Pricebook2Id = standard,
                Product2Id = foraDoCatalogo.Id,
                UnitPrice = 40000,
                IsActive = true
            )
        };

        Pricebook2 catalogo = new Pricebook2(Name = 'Pricebook B2B Grandes Frotas', IsActive = true);
        insert catalogo;
        insert new List<PricebookEntry>{
            new PricebookEntry(
                Pricebook2Id = catalogo.Id,
                Product2Id = carrinha.Id,
                UnitPrice = 35000,
                IsActive = true
            ),
            new PricebookEntry(Pricebook2Id = catalogo.Id, Product2Id = plano.Id, UnitPrice = 5800, IsActive = true)
        };

        // Num teste, as regras de partilha por criterio nao se aplicam aos
        // registos criados no teste. Por isso a conta do stock passa a ser do
        // comercial: assim ele ve as viaturas como veria as reais.
        Account stock = new Account(Name = 'Teste Stock Lobauto', Type = 'Other', OwnerId = comercialB2B().Id);
        insert stock;
        insert new List<Asset>{
            viatura(stock, carrinha, 'TF-00-01', 'Em Stock'),
            viatura(stock, carrinha, 'TF-00-02', 'Em Stock'),
            viatura(stock, carrinha, 'TF-00-03', 'Vendido'),
            viatura(stock, foraDoCatalogo, 'TF-00-04', 'Em Stock')
        };
    }

    /** O catalogo que o comercial recebe. Sem gama, vem o catalogo todo. */
    private static String catalogoVistoPeloComercial(String gama) {
        ConsultarCatalogoDeFrota.Pedido pedido = new ConsultarCatalogoDeFrota.Pedido();
        pedido.gama = gama;
        String catalogo;
        System.runAs(comercialB2B()) {
            catalogo = ConsultarCatalogoDeFrota.consultar(new List<ConsultarCatalogoDeFrota.Pedido>{ pedido })[0]
                .catalogo;
        }
        return catalogo;
    }

    private static String catalogoVistoPeloComercial() {
        return catalogoVistoPeloComercial(null);
    }

    @IsTest
    static void filtraPelaGamaPedidaMasMantemOsPlanos() {
        String catalogo = catalogoVistoPeloComercial('Mercedes-Benz Trucks');

        System.assert(
            !catalogo.contains('Teste Vito'),
            'Pediu-se so pesados: a carrinha fica de fora. Veio: ' + catalogo
        );
        System.assert(
            catalogo.contains('Teste Manutencao 48 meses'),
            'Os planos de manutencao servem qualquer gama, por isso vem sempre. Veio: ' + catalogo
        );
    }

    @IsTest
    static void contaSoAsViaturasEmStock() {
        String catalogo = catalogoVistoPeloComercial();

        System.assert(
            catalogo.contains('Mercedes-Benz Vans | Teste Vito | preço de frota 35000.00 EUR | em stock: 2'),
            'A carrinha tem duas viaturas em stock; a vendida nao conta. Veio: ' + catalogo
        );
    }

    @IsTest
    static void marcaOsPlanosDeManutencaoComoExtra() {
        String catalogo = catalogoVistoPeloComercial();

        System.assert(
            catalogo.contains(
                'Planos de Manutenção | Teste Manutencao 48 meses | 5800.00 EUR por viatura | extra opcional'
            ),
            'O plano de manutencao e um extra, sem stock. Veio: ' + catalogo
        );
    }

    @IsTest
    static void naoListaModelosForaDoCatalogo() {
        String catalogo = catalogoVistoPeloComercial();

        System.assert(
            !catalogo.contains('Teste Fora do Catalogo'),
            'So entram os modelos do catalogo de frota, mesmo que tenham stock. Veio: ' + catalogo
        );
    }

    @IsTest
    static void semCatalogoDizQueNaoOEncontrou() {
        Pricebook2 catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas'];
        update new Pricebook2(Id = catalogo.Id, Name = 'Outro catalogo');

        System.assertEquals(
            'Não foi encontrado o catálogo de frota "Pricebook B2B Grandes Frotas".',
            catalogoVistoPeloComercial(),
            'Sem catalogo o agente tem de saber porque, em vez de receber uma lista vazia'
        );
    }
}
