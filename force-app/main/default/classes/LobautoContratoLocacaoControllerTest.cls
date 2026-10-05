@IsTest
private class LobautoContratoLocacaoControllerTest {
    private static Id tipoDeRegisto(SObjectType objecto, String nomeApi) {
        return objecto.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    /**
     * Um leasing de duas carrinhas a 40 000 EUR, com um plano de manutencao para
     * as duas, 48 meses, residual de 30%, mensalidade de 1 500 EUR e entrega a
     * 1 de Novembro de 2026.
     */
    private static Opportunity leasing(String modalidade) {
        Product2 carrinha = new Product2(Name = 'Teste Sprinter', Family = 'Mercedes-Benz Vans', IsActive = true);
        Product2 plano = new Product2(
            Name = 'Teste Plano',
            Family = 'Planos de Manutenção',
            IsActive = true,
            DuracaoDoPlanoMeses__c = 48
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
            Name = 'Teste Contrato de Locacao - empresa',
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );
        insert empresa;
        Opportunity negocio = new Opportunity(
            Name = 'Teste Contrato de Locacao - frota',
            AccountId = empresa.Id,
            RecordTypeId = tipoDeRegisto(Opportunity.SObjectType, 'Frota_B2B'),
            StageName = 'Prospeção',
            CloseDate = Date.today().addDays(30),
            Pricebook2Id = catalogo,
            ModalidadeDeFinanciamento__c = modalidade,
            PrazoContratoMeses__c = 48,
            ValorResidual__c = 30,
            Mensalidade__c = 1500,
            DataPrevistaDeEntrega__c = Date.newInstance(2026, 11, 1)
        );
        insert negocio;
        insert new List<OpportunityLineItem>{
            new OpportunityLineItem(
                OpportunityId = negocio.Id,
                PricebookEntryId = precoDaCarrinha.Id,
                Quantity = 1,
                UnitPrice = 40000
            ),
            new OpportunityLineItem(
                OpportunityId = negocio.Id,
                PricebookEntryId = precoDaCarrinha.Id,
                Quantity = 1,
                UnitPrice = 40000
            ),
            new OpportunityLineItem(
                OpportunityId = negocio.Id,
                PricebookEntryId = precoDoPlano.Id,
                Quantity = 2,
                UnitPrice = 5000
            )
        };
        return negocio;
    }

    private static LobautoContratoLocacaoController controllerPara(Id negocioId) {
        return new LobautoContratoLocacaoController(new ApexPages.StandardController(new Opportunity(Id = negocioId)));
    }

    @IsTest
    static void asContasDoContratoDeLeasing() {
        LobautoContratoLocacaoController contrato = controllerPara(leasing('Leasing').Id);

        System.assertEquals('Contrato de Leasing', contrato.getTitulo(), 'O documento de um leasing');
        System.assertEquals(2, contrato.viaturas.size(), 'As duas carrinhas sao as viaturas do contrato');
        System.assertEquals(1, contrato.planos.size(), 'O plano aparece a parte');
        System.assertEquals(80000, contrato.valorDasViaturas, 'O valor das viaturas nao conta o plano');
        System.assertEquals(24000, contrato.valorResidual, '30% de 80 000');
        System.assertEquals(72000, contrato.totalDasMensalidades, '48 mensalidades de 1 500');
        System.assertEquals(Date.newInstance(2026, 11, 1), contrato.inicioDoContrato, 'Comeca na entrega');
        System.assertEquals(
            Date.newInstance(2030, 10, 31),
            contrato.fimDoContrato,
            'Acaba na vespera de fazer 48 meses'
        );
    }

    @IsTest
    static void osValoresSaemComoEurosPortugueses() {
        LobautoContratoLocacaoController contrato = controllerPara(leasing('Leasing').Id);

        // Como os campos de moeda do PDF: espaco nos milhares, virgula nas casas decimais.
        System.assertEquals('80 000,00 €', contrato.getValorDasViaturasEmEuros(), 'O valor das viaturas');
        System.assertEquals('24 000,00 €', contrato.getValorResidualEmEuros(), 'O residual');
        System.assertEquals('72 000,00 €', contrato.getTotalDasMensalidadesEmEuros(), 'As mensalidades');
    }

    @IsTest
    static void umRentingTemManutencaoIncluida() {
        LobautoContratoLocacaoController contrato = controllerPara(leasing('Renting').Id);

        System.assertEquals('Contrato de Renting', contrato.getTitulo(), 'O documento de um renting');
        System.assert(contrato.getRenting(), 'No renting o PDF diz que a manutencao esta incluida');
    }

    @IsTest
    static void soAsFrotasEmLeasingOuRentingLevamEsteContrato() {
        System.assert(LobautoContratoLocacaoController.eLocacaoDeFrota('Frota_B2B', 'Leasing'), 'Leasing de frota');
        System.assert(LobautoContratoLocacaoController.eLocacaoDeFrota('Frota_B2B', 'Renting'), 'Renting de frota');
        System.assert(
            !LobautoContratoLocacaoController.eLocacaoDeFrota('Frota_B2B', 'Crédito'),
            'Uma frota a credito e uma compra: CPCV'
        );
        System.assert(
            !LobautoContratoLocacaoController.eLocacaoDeFrota('Venda_B2C', 'Leasing'),
            'O leasing de um particular e pago a Lobauto por um banco: e uma venda, CPCV'
        );
    }
}
