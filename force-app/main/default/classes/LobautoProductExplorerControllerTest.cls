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
            IsActive = true,
            DuracaoDoPlanoMeses__c = 36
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
