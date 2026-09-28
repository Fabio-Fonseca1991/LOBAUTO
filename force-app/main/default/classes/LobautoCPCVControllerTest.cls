@IsTest
private class LobautoCPCVControllerTest {
    private static Opportunity negocio(String modalidade, Boolean aprovado) {
        // Conta de empresa e tipo Frota_B2B, e nao Venda_B2C: evita ter de montar
        // uma person account so para satisfazer regras (NIF, catalogo, viatura)
        // que nada tem a ver com o que aqui se testa. Fica em Prospecting pela
        // mesma razao: as regras da fase CPCV tambem nao interessam aqui.
        Account empresa = new Account(Name = 'Teste CPCV - conta');
        insert empresa;

        Id tipoFrota = [
            SELECT Id
            FROM RecordType
            WHERE SObjectType = 'Opportunity' AND DeveloperName = 'Frota_B2B'
            LIMIT 1
        ]
        .Id;

        Opportunity opp = new Opportunity(
            Name = 'Teste CPCV - financiamento',
            RecordTypeId = tipoFrota,
            AccountId = empresa.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            ModalidadeDeFinanciamento__c = modalidade,
            FinanciamentoAprovado__c = aprovado
        );
        insert opp;
        return opp;
    }

    private static LobautoCPCVController controllerPara(Id oppId) {
        return new LobautoCPCVController(new ApexPages.StandardController(new Opportunity(Id = oppId)));
    }

    @IsTest
    static void bloqueiaFinanciadoSemAprovacao() {
        Opportunity opp = negocio('Crédito', false);
        System.assert(
            controllerPara(opp.Id).getFinancingBlocked(),
            'Um negocio financiado sem aprovacao tem de bloquear o CPCV'
        );
    }

    @IsTest
    static void naoBloqueiaFinanciadoComAprovacao() {
        Opportunity opp = negocio('Crédito', true);
        System.assert(
            !controllerPara(opp.Id).getFinancingBlocked(),
            'O financiamento aprovado nao pode bloquear o CPCV'
        );
    }

    @IsTest
    static void naoBloqueiaProntoPagamento() {
        Opportunity opp = negocio('Pronto pagamento', false);
        System.assert(
            !controllerPara(opp.Id).getFinancingBlocked(),
            'Um negocio a pronto pagamento nao precisa de aprovacao'
        );
    }

    @IsTest
    static void naoBloqueiaSemModalidadeEscolhida() {
        Opportunity opp = negocio(null, false);
        System.assert(
            !controllerPara(opp.Id).getFinancingBlocked(),
            'Sem modalidade escolhida nao ha nada para aprovar'
        );
    }
}
