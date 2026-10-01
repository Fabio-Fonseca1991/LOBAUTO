@IsTest
private class StockDoModeloTest {
    private static Id tipoDeRegisto(SObjectType objecto, String nomeApi) {
        return objecto.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    /** Um modelo de carrinha com duas viaturas novas em stock. */
    @TestSetup
    static void criarModeloEmStock() {
        Product2 modelo = new Product2(Name = 'Teste Stock Sprinter', Family = 'Mercedes-Benz Vans', IsActive = true);
        insert modelo;
        Account stand = new Account(
            Name = 'Teste Stock - stand',
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );
        insert stand;
        insert new List<Asset>{
            new Asset(
                Name = 'Teste Stock 1',
                AccountId = stand.Id,
                Product2Id = modelo.Id,
                EstadoDeStock__c = 'Em Stock',
                Condicao__c = 'Novo'
            ),
            new Asset(
                Name = 'Teste Stock 2',
                AccountId = stand.Id,
                Product2Id = modelo.Id,
                EstadoDeStock__c = 'Em Stock',
                Condicao__c = 'Novo'
            )
        };
    }

    private static Product2 oModelo() {
        return [SELECT Id, ViaturasEmStock__c FROM Product2 WHERE Name = 'Teste Stock Sprinter'];
    }

    @IsTest
    static void contaAsViaturasQueEntramEmStock() {
        System.assertEquals(2, oModelo().ViaturasEmStock__c, 'O modelo sabe que tem duas viaturas em stock');
    }

    @IsTest
    static void umaViaturaReservadaSaiDoStock() {
        Asset viatura = [SELECT Id FROM Asset WHERE Name = 'Teste Stock 1'];

        update new Asset(Id = viatura.Id, EstadoDeStock__c = 'Reservado');

        System.assertEquals(1, oModelo().ViaturasEmStock__c, 'Uma viatura reservada ja nao esta disponivel');
    }

    @IsTest
    static void aLinhaDaCotacaoMostraOStockEOQueFaltaEncomendar() {
        Product2 modelo = oModelo();
        Id catalogo = Test.getStandardPricebookId();
        PricebookEntry preco = new PricebookEntry(
            Pricebook2Id = catalogo,
            Product2Id = modelo.Id,
            UnitPrice = 40000,
            IsActive = true
        );
        insert preco;
        Id stand = [SELECT Id FROM Account WHERE Name = 'Teste Stock - stand'].Id;
        Opportunity negocio = new Opportunity(
            Name = 'Teste Stock - frota',
            AccountId = stand,
            RecordTypeId = tipoDeRegisto(Opportunity.SObjectType, 'Frota_B2B'),
            StageName = 'Proposta / Cotação',
            CloseDate = Date.today().addDays(30),
            Pricebook2Id = catalogo
        );
        insert negocio;
        Quote cotacao = new Quote(Name = 'Teste Stock', OpportunityId = negocio.Id, Pricebook2Id = catalogo);
        insert cotacao;
        QuoteLineItem linha = new QuoteLineItem(
            QuoteId = cotacao.Id,
            PricebookEntryId = preco.Id,
            Quantity = 3,
            UnitPrice = 40000
        );
        insert linha;

        linha = [SELECT EmStock__c, AEncomendar__c FROM QuoteLineItem WHERE Id = :linha.Id];
        System.assertEquals(2, linha.EmStock__c, 'A linha mostra as duas viaturas em stock');
        System.assertEquals(1, linha.AEncomendar__c, 'Tres pedidas e duas em stock: falta encomendar uma');
    }
}
