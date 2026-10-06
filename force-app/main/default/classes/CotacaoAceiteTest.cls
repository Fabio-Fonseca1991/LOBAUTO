@IsTest
private class CotacaoAceiteTest {
    private static Id tipoDeRegisto(SObjectType objecto, String nomeApi) {
        return objecto.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    /** Uma cotacao de 3 carrinhas com 5% de desconto e um plano de manutencao para as 3. */
    @TestSetup
    static void criarProposta() {
        Product2 carrinha = new Product2(Name = 'Teste Sprinter', Family = 'Mercedes-Benz Vans', IsActive = true);
        Product2 plano = new Product2(
            Name = 'Teste Plano',
            Family = 'Planos de Manutenção',
            IsActive = true,
            DuracaoDoPlanoMeses__c = 36
        );
        insert new List<Product2>{ carrinha, plano };

        Id catalogo = Test.getStandardPricebookId();
        PricebookEntry precoDaCarrinha = new PricebookEntry(
            Pricebook2Id = catalogo,
            Product2Id = carrinha.Id,
            UnitPrice = 40000,
            IsActive = true
        );
        PricebookEntry precoDoPlano = new PricebookEntry(
            Pricebook2Id = catalogo,
            Product2Id = plano.Id,
            UnitPrice = 5000,
            IsActive = true
        );
        insert new List<PricebookEntry>{ precoDaCarrinha, precoDoPlano };

        Account empresa = new Account(
            Name = 'Teste Cotacao Aceite - empresa',
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );
        insert empresa;
        // A conta que detem o stock: e la que ficam as viaturas que a aceitacao encomenda a fabrica.
        insert new Account(
            Name = 'Lobauto — Stock',
            Type = 'Other',
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );

        Opportunity negocio = new Opportunity(
            Name = 'Teste Cotacao Aceite - frota',
            AccountId = empresa.Id,
            RecordTypeId = tipoDeRegisto(Opportunity.SObjectType, 'Frota_B2B'),
            StageName = 'Proposta / Cotação',
            CloseDate = Date.today().addDays(30),
            Pricebook2Id = catalogo
        );
        insert negocio;

        Quote cotacao = new Quote(Name = 'Teste Cotacao Aceite', OpportunityId = negocio.Id, Pricebook2Id = catalogo);
        insert cotacao;
        insert new List<QuoteLineItem>{
            new QuoteLineItem(
                QuoteId = cotacao.Id,
                PricebookEntryId = precoDaCarrinha.Id,
                Quantity = 3,
                UnitPrice = 40000,
                Discount = 5
            ),
            new QuoteLineItem(QuoteId = cotacao.Id, PricebookEntryId = precoDoPlano.Id, Quantity = 3, UnitPrice = 5000)
        };
    }

    private static Quote aCotacao() {
        return [SELECT Id, OpportunityId, Discount FROM Quote LIMIT 1];
    }

    @IsTest
    static void cadaViaturaFicaNumaLinhaEOPlanoNumaSo() {
        Quote cotacao = aCotacao();

        CotacaoAceite.passarParaONegocio(new List<Id>{ cotacao.Id });

        List<OpportunityLineItem> linhas = [
            SELECT Quantity, UnitPrice, Discount, Product2.Family
            FROM OpportunityLineItem
            WHERE OpportunityId = :cotacao.OpportunityId
        ];
        Integer linhasDeCarrinha = 0;
        for (OpportunityLineItem linha : linhas) {
            if (linha.Product2.Family == 'Planos de Manutenção') {
                System.assertEquals(3, linha.Quantity, 'O plano fica numa so linha, com a quantidade da cotacao');
            } else {
                linhasDeCarrinha++;
                System.assertEquals(1, linha.Quantity, 'Cada viatura fica numa linha sua');
                System.assertEquals(40000, linha.UnitPrice, 'A linha leva o preco de catalogo');
                System.assertEquals(5, linha.Discount, 'A linha leva o desconto da cotacao');
            }
        }
        System.assertEquals(3, linhasDeCarrinha, 'Tres carrinhas na cotacao sao tres linhas no negocio');
        System.assertEquals(4, linhas.size(), 'Tres linhas de carrinha e uma de plano');
    }

    @IsTest
    static void semAContaDoStockAAceitacaoDizOQueFalta() {
        // Nao ha carrinhas em stock, por isso a aceitacao encomenda-as; ficavam na conta do stock.
        delete [SELECT Id FROM Account WHERE Name = 'Lobauto — Stock'];
        Quote cotacao = aCotacao();

        String mensagem = '';
        try {
            CotacaoAceite.passarParaONegocio(new List<Id>{ cotacao.Id });
        } catch (Exception erro) {
            mensagem = erro.getMessage();
        }

        System.assert(mensagem.contains('Lobauto — Stock'), 'O erro diz que conta falta: ' + mensagem);
    }

    @IsTest
    static void oNegocioGuardaOValorAceiteEODesconto() {
        Quote cotacao = aCotacao();

        CotacaoAceite.passarParaONegocio(new List<Id>{ cotacao.Id });

        Opportunity negocio = [
            SELECT Amount, ValorAceite__c, DescontoDeVolume__c
            FROM Opportunity
            WHERE Id = :cotacao.OpportunityId
        ];
        // 3 x 40 000 com 5% de desconto, mais 3 planos de 5 000.
        System.assertEquals(129000, negocio.Amount, 'O negocio passa a valer a proposta aceite');
        System.assertEquals(
            negocio.Amount,
            negocio.ValorAceite__c,
            'O valor aceite e o do negocio no momento em que se aceita'
        );
        System.assertEquals(
            cotacao.Discount.setScale(2),
            negocio.DescontoDeVolume__c.setScale(2),
            'O negocio fica com o desconto da proposta inteira, que o CPCV imprime'
        );
    }

    @IsTest
    static void asLinhasAntigasDoNegocioSaem() {
        Quote cotacao = aCotacao();
        PricebookEntry plano = [SELECT Id FROM PricebookEntry WHERE Product2.Name = 'Teste Plano' LIMIT 1];
        OpportunityLineItem antiga = new OpportunityLineItem(
            OpportunityId = cotacao.OpportunityId,
            PricebookEntryId = plano.Id,
            Quantity = 1,
            UnitPrice = 5000
        );
        insert antiga;

        CotacaoAceite.passarParaONegocio(new List<Id>{ cotacao.Id });

        System.assertEquals(
            0,
            [SELECT COUNT() FROM OpportunityLineItem WHERE Id = :antiga.Id],
            'A proposta aceite substitui as linhas que o negocio tinha'
        );
    }

    @IsTest
    static void umNegocioComSinalRecebeAsLinhasNovas() {
        Quote cotacao = aCotacao();
        PricebookEntry plano = [SELECT Id FROM PricebookEntry WHERE Product2.Name = 'Teste Plano' LIMIT 1];
        insert new OpportunityLineItem(
            OpportunityId = cotacao.OpportunityId,
            PricebookEntryId = plano.Id,
            Quantity = 1,
            UnitPrice = 5000
        );
        // O cliente ja deixou um sinal. Um negocio sem linhas vale 0, abaixo do sinal.
        update new Opportunity(Id = cotacao.OpportunityId, ValorDoSinal__c = 5000);

        CotacaoAceite.passarParaONegocio(new List<Id>{ cotacao.Id });

        System.assertEquals(
            129000,
            [SELECT Amount FROM Opportunity WHERE Id = :cotacao.OpportunityId].Amount,
            'Com sinal registado, o negocio tambem passa a valer a proposta aceite'
        );
    }
}
