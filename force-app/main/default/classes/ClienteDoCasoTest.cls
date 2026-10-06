@IsTest
private class ClienteDoCasoTest {
    private static Account empresa(String nome) {
        Account conta = new Account(
            Name = nome,
            RecordTypeId = Account.SObjectType.getDescribe()
                .getRecordTypeInfosByDeveloperName()
                .get('Business_Account')
                .getRecordTypeId()
        );
        insert conta;
        return conta;
    }

    private static Asset viaturaDe(Account dono, String matricula) {
        Asset viatura = new Asset(Name = 'Teste Actros — ' + matricula, AccountId = dono.Id, Matricula__c = matricula);
        insert viatura;
        return viatura;
    }

    private static Id clienteDo(Case caso) {
        return [SELECT AccountId FROM Case WHERE Id = :caso.Id].AccountId;
    }

    @IsTest
    static void oClienteDoCasoEODonoDaViatura() {
        Account transportadora = empresa('Teste Caso - transportadora');
        Account outra = empresa('Teste Caso - outra empresa');
        Asset camiao = viaturaDe(transportadora, 'TT-01-AA');

        Case caso = new Case(
            Subject = 'Teste - camiao imobilizado',
            Origin = 'Phone',
            AccountId = outra.Id,
            AssetId = camiao.Id
        );
        insert caso;

        System.assertEquals(transportadora.Id, clienteDo(caso), 'Um caso sobre uma viatura e do dono dela');
    }

    @IsTest
    static void trocarAViaturaTrocaOCliente() {
        Account transportadora = empresa('Teste Caso - transportadora');
        Account construtora = empresa('Teste Caso - construtora');
        Case caso = new Case(
            Subject = 'Teste - viatura errada',
            Origin = 'Phone',
            AssetId = viaturaDe(transportadora, 'TT-02-AA').Id
        );
        insert caso;

        // O comercial enganou-se na viatura e escolhe a certa, de outro cliente.
        update new Case(Id = caso.Id, AssetId = viaturaDe(construtora, 'TT-03-AA').Id);

        System.assertEquals(construtora.Id, clienteDo(caso), 'O cliente acompanha a viatura escolhida');
    }

    @IsTest
    static void oDonoDaViaturaGanhaAoContacto() {
        Account transportadora = empresa('Teste Caso - transportadora');
        Account antigoDono = empresa('Teste Caso - antigo dono');
        Contact quemLigou = new Contact(LastName = 'Teste Caso - gestor de frota', AccountId = antigoDono.Id);
        insert quemLigou;

        // Quem liga e de outra empresa, mas a viatura ja e da transportadora.
        Case caso = new Case(
            Subject = 'Teste - viatura que mudou de dono',
            Origin = 'Phone',
            ContactId = quemLigou.Id,
            AssetId = viaturaDe(transportadora, 'TT-04-AA').Id
        );
        insert caso;

        System.assertEquals(transportadora.Id, clienteDo(caso), 'O caso e do dono atual da viatura');
    }

    @IsTest
    static void umCasoSemViaturaFicaComOSeuCliente() {
        Account cliente = empresa('Teste Caso - pedido de informacao');
        Case caso = new Case(Subject = 'Teste - sem viatura', Origin = 'Email', AccountId = cliente.Id);
        insert caso;

        System.assertEquals(cliente.Id, clienteDo(caso), 'Sem viatura, o cliente e o que foi escolhido');
    }
}
