/**
 * Testa o que o cartao "Modelo de interesse" da lead recebe do servidor: o
 * modelo e as viaturas desse modelo que estao em stock.
 *
 * Usa dados criados aqui. O ultimo teste corre como a comercial B2C: com
 * USER_MODE um campo que ela nao pode ler faz a consulta inteira falhar, e as
 * viaturas so lhe chegam pela regra de partilha da conta do stock.
 */
@IsTest
private class LobautoModelStockControllerTest {
    private static Id tipoDeRegisto(String nomeApi) {
        return Product2.SObjectType.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    private static Asset viatura(Account dono, Product2 modelo, String matricula, String estado, String condicao) {
        return new Asset(
            Name = modelo.Name + ' - ' + matricula,
            AccountId = dono.Id,
            Product2Id = modelo.Id,
            Matricula__c = matricula,
            EstadoDeStock__c = estado,
            Condicao__c = condicao,
            CorExterior__c = 'Branco Polar',
            Quilometragem__c = condicao == 'Novo' ? 20 : 45000,
            LocalizacaoStand__c = 'Stand Lobauto Porto',
            Price = condicao == 'Novo' ? 68200 : 51000
        );
    }

    @TestSetup
    static void criarStock() {
        Product2 glc = new Product2(
            Name = 'Teste GLC 300 e',
            ProductCode = 'TST-GLC',
            Family = 'Mercedes-Benz Cars',
            RecordTypeId = tipoDeRegisto('Ligeiro'),
            IsActive = true,
            SerieModeloMercedes__c = 'GLC',
            Combustivel__c = 'Híbrido Plug-in',
            PotenciaCv__c = 313,
            ImagemURL__c = 'https://images.unsplash.com/photo-teste'
        );
        Product2 classeA = new Product2(
            Name = 'Teste Classe A',
            ProductCode = 'TST-A',
            Family = 'Mercedes-Benz Cars',
            RecordTypeId = tipoDeRegisto('Ligeiro'),
            IsActive = true,
            SerieModeloMercedes__c = 'Classe A'
        );
        Product2 semStock = new Product2(
            Name = 'Teste Classe B sem stock',
            ProductCode = 'TST-B',
            Family = 'Mercedes-Benz Cars',
            RecordTypeId = tipoDeRegisto('Ligeiro'),
            IsActive = true,
            SerieModeloMercedes__c = 'Classe B'
        );
        insert new List<Product2>{ glc, classeA, semStock };

        // O stock da Lobauto e a conta do tipo Other: e essa que a regra de
        // partilha "Stock da Lobauto visivel aos dois" mostra aos comerciais.
        Account stock = new Account(Name = 'Teste Stock Lobauto', Type = 'Other');
        insert stock;

        Asset vendida = viatura(stock, glc, 'TS-00-04', 'Vendido', 'Novo');
        vendida.PurchaseDate = Date.today();
        insert new List<Asset>{
            viatura(stock, glc, 'TS-00-01', 'Em Stock', 'Usado'),
            viatura(stock, glc, 'TS-00-02', 'Em Stock', 'Novo'),
            viatura(stock, glc, 'TS-00-03', 'Reservado', 'Novo'),
            vendida,
            viatura(stock, classeA, 'TS-00-05', 'Em Stock', 'Novo')
        };
    }

    private static Id modelo(String codigo) {
        return [SELECT Id FROM Product2 WHERE ProductCode = :codigo].Id;
    }

    private static List<String> matriculas(LobautoModelStockController.ModelStock resultado) {
        List<String> lista = new List<String>();
        for (LobautoModelStockController.StockCar carro : resultado.cars) {
            lista.add(carro.matricula);
        }
        return lista;
    }

    @IsTest
    static void devolveSoAsViaturasEmStockDoModelo() {
        Test.startTest();
        LobautoModelStockController.ModelStock resultado = LobautoModelStockController.getModelStock(modelo('TST-GLC'));
        Test.stopTest();

        // Reservada, vendida e a viatura de outro modelo ficam de fora.
        // Os novos vem antes dos usados.
        System.assertEquals(new List<String>{ 'TS-00-02', 'TS-00-01' }, matriculas(resultado));
    }

    @IsTest
    static void devolveOsDadosDoModeloEDasViaturas() {
        Test.startTest();
        LobautoModelStockController.ModelStock resultado = LobautoModelStockController.getModelStock(modelo('TST-GLC'));
        Test.stopTest();

        System.assertEquals('Teste GLC 300 e', resultado.name);
        System.assertEquals('https://images.unsplash.com/photo-teste', resultado.imageUrl);
        System.assertEquals('GLC', resultado.serie);
        System.assertEquals('Híbrido Plug-in', resultado.combustivel);
        System.assertEquals(313, resultado.potenciaCv);

        LobautoModelStockController.StockCar novo = resultado.cars[0];
        System.assertEquals('Teste GLC 300 e - TS-00-02', novo.name);
        System.assertEquals('Novo', novo.condicao);
        System.assertEquals('Branco Polar', novo.corExterior);
        System.assertEquals(20, novo.quilometragem);
        System.assertEquals('Stand Lobauto Porto', novo.localizacao);
        System.assertEquals(68200, novo.price);
    }

    @IsTest
    static void semStockDevolveOModeloComListaVazia() {
        Test.startTest();
        LobautoModelStockController.ModelStock resultado = LobautoModelStockController.getModelStock(modelo('TST-B'));
        Test.stopTest();

        System.assertEquals('Teste Classe B sem stock', resultado.name, 'O modelo aparece mesmo sem stock');
        System.assertEquals(0, resultado.cars.size(), 'Sem viaturas em stock, a lista vem vazia');
    }

    @IsTest
    static void semModeloNaoDevolveNada() {
        System.assertEquals(null, LobautoModelStockController.getModelStock(null));
    }

    @IsTest
    static void umModeloQueJaNaoExisteNaoDevolveNada() {
        Product2 apagado = new Product2(Name = 'Teste apagado', IsActive = true);
        insert apagado;
        delete apagado;

        System.assertEquals(null, LobautoModelStockController.getModelStock(apagado.Id));
    }

    @IsTest
    static void aComercialB2CVeOStock() {
        User comercial = [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'Comercial B2C Lobauto' AND IsActive = TRUE
            LIMIT 1
        ];
        // Num teste, as regras de partilha por criterio nao se aplicam aos
        // registos criados no teste. Por isso a conta do stock passa a ser dela:
        // este teste prova que ela le todos os campos do cartao. A regra de
        // partilha do stock e testada com os dados reais em PercursoComercialB2CTest.
        Account stock = [SELECT Id FROM Account WHERE Name = 'Teste Stock Lobauto'];
        update new Account(Id = stock.Id, OwnerId = comercial.Id);

        LobautoModelStockController.ModelStock resultado;
        System.runAs(comercial) {
            resultado = LobautoModelStockController.getModelStock(modelo('TST-GLC'));
        }

        System.assertEquals(2, resultado.cars.size(), 'A comercial B2C ve as viaturas em stock do modelo');
        System.assertEquals('Stand Lobauto Porto', resultado.cars[0].localizacao, 'E le todos os campos do cartao');
        System.assertEquals(68200, resultado.cars[0].price);
    }
}
