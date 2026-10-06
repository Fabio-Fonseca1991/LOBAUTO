@IsTest
private class CoberturaDoCasoTest {
    private static Account cliente;
    private static ServiceContract contrato;

    /** Um cliente com um contrato de manutencao em vigor. */
    private static void clienteComContrato() {
        cliente = new Account(
            Name = 'Teste Cobertura - transportadora',
            RecordTypeId = Account.SObjectType.getDescribe()
                .getRecordTypeInfosByDeveloperName()
                .get('Business_Account')
                .getRecordTypeId()
        );
        insert cliente;
        contrato = new ServiceContract(
            Name = 'Teste Cobertura - frota',
            AccountId = cliente.Id,
            StartDate = Date.today().addMonths(-6),
            EndDate = Date.today().addMonths(30)
        );
        insert contrato;
    }

    private static Asset viatura(String matricula) {
        Asset viatura = new Asset(
            Name = 'Teste Atego — ' + matricula,
            AccountId = cliente.Id,
            Matricula__c = matricula
        );
        insert viatura;
        return viatura;
    }

    /** A cobertura do plano de manutencao de uma viatura, entre as duas datas. */
    private static Entitlement cobertura(Id viaturaId, Date inicio, Date fim) {
        Entitlement cobertura = new Entitlement(
            Name = 'Teste Cobertura - plano',
            Type = 'Plano de Manutenção',
            AccountId = cliente.Id,
            AssetId = viaturaId,
            ServiceContractId = contrato.Id,
            StartDate = inicio,
            EndDate = fim
        );
        insert cobertura;
        return cobertura;
    }

    private static Case casoSobre(Id viaturaId) {
        Case caso = new Case(Subject = 'Teste Cobertura - avaria', Origin = 'Phone', AssetId = viaturaId);
        insert caso;
        return [SELECT EntitlementId, ServiceContractId FROM Case WHERE Id = :caso.Id];
    }

    @IsTest
    static void umCasoFicaComACoberturaDaViatura() {
        clienteComContrato();
        Asset camiao = viatura('TC-01-AA');
        Entitlement plano = cobertura(camiao.Id, Date.today().addMonths(-6), Date.today().addMonths(30));

        Case caso = casoSobre(camiao.Id);

        System.assertEquals(plano.Id, caso.EntitlementId, 'O caso fica coberto pelo plano da viatura');
        System.assertEquals(contrato.Id, caso.ServiceContractId, 'E com o contrato de manutencao dele');
    }

    @IsTest
    static void umaCoberturaQueJaAcabouNaoConta() {
        clienteComContrato();
        Asset camiao = viatura('TC-02-AA');
        cobertura(camiao.Id, Date.today().addMonths(-40), Date.today().addDays(-1));

        Case caso = casoSobre(camiao.Id);

        System.assertEquals(null, caso.EntitlementId, 'Um plano que ja acabou nao cobre o caso');
        System.assertEquals(null, caso.ServiceContractId, 'Nem o contrato dele');
    }

    @IsTest
    static void trocarAViaturaTrocaACobertura() {
        clienteComContrato();
        Asset coberto = viatura('TC-03-AA');
        cobertura(coberto.Id, Date.today().addMonths(-6), Date.today().addMonths(30));
        Asset semPlano = viatura('TC-04-AA');
        Case caso = casoSobre(coberto.Id);

        // O comercial enganou-se na viatura: a certa nao tem plano.
        update new Case(Id = caso.Id, AssetId = semPlano.Id);

        caso = [SELECT EntitlementId, ServiceContractId FROM Case WHERE Id = :caso.Id];
        System.assertEquals(null, caso.EntitlementId, 'A cobertura era da outra viatura e sai com ela');
        System.assertEquals(null, caso.ServiceContractId, 'E o contrato tambem');
    }

    @IsTest
    static void umCasoSemViaturaNaoApanhaCoberturas() {
        clienteComContrato();
        // Uma cobertura sem viatura nenhuma nao pode cair num caso sem viatura.
        cobertura(null, Date.today().addMonths(-6), Date.today().addMonths(30));

        Case caso = casoSobre(null);

        System.assertEquals(null, caso.EntitlementId, 'Sem viatura nao ha cobertura a encontrar');
    }
}
