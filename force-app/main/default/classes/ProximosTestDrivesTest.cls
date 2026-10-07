/**
 * Testa a accao "Proximos Test Drives" do Assistente Comercial: os test
 * drives de leads e de negocios a partir de hoje, pela data, quantos vem e os
 * que ficam de fora.
 *
 * Os test drives sao dos particulares: corre como a comercial de
 * particulares, e como o comercial de frotas para provar que ele recebe uma
 * explicacao em vez de um erro. Num teste, as regras de partilha por criterio
 * nao se aplicam aos registos criados no teste: por isso cada registo e criado
 * em nome de quem o deve ver.
 */
@IsTest
private class ProximosTestDrivesTest {
    private static User comercial(String perfil) {
        return [SELECT Id FROM User WHERE Profile.Name = :perfil AND IsActive = TRUE LIMIT 1];
    }

    private static Id tipo(SObjectType objeto, String nome) {
        return objeto.getDescribe().getRecordTypeInfosByDeveloperName().get(nome).getRecordTypeId();
    }

    /** Uma lead de particular com o test drive marcado para daqui a N dias (negativo e no passado). */
    private static Lead leadComTestDrive(String nome, Integer daquiADias) {
        return new Lead(
            RecordTypeId = tipo(Lead.SObjectType, 'Particular_B2C'),
            LastName = nome,
            Status = 'Test Drive Agendado',
            DataTestDrive__c = Date.today().addDays(daquiADias),
            LeadSource = 'Phone Inquiry',
            OwnerId = comercial('Comercial B2C Lobauto').Id
        );
    }

    /** Leads de teste parecidas entre si: as regras de duplicados avisam, mas nao impedem de as criar. */
    private static void gravar(List<Lead> leads) {
        Database.DMLOptions semDuplicados = new Database.DMLOptions();
        semDuplicados.DuplicateRuleHeader.AllowSave = true;
        for (Database.SaveResult gravou : Database.insert(leads, semDuplicados)) {
            System.assert(gravou.isSuccess(), 'Nao foi possivel criar as leads de teste: ' + gravou.getErrors());
        }
    }

    @TestSetup
    static void criarTestDrives() {
        Lead perdida = leadComTestDrive('Teste Lead Perdida', 1);
        perdida.Status = 'Closed - Not Converted';
        gravar(
            new List<Lead>{
                leadComTestDrive('Teste Lead Hoje', 0),
                leadComTestDrive('Teste Lead Ontem', -1),
                leadComTestDrive('Teste Lead Daqui a Quatro Dias', 4),
                leadComTestDrive('Teste Lead Daqui a Cinco Dias', 5),
                leadComTestDrive('Teste Lead Daqui a Seis Dias', 6),
                leadComTestDrive('Teste Lead Daqui a Dez Dias', 10),
                perdida
            }
        );

        User flavia = comercial('Comercial B2C Lobauto');
        Account cliente = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'PersonAccount'),
            LastName = 'Teste Cliente do Negocio',
            OwnerId = flavia.Id
        );
        insert cliente;

        Opportunity aberto = new Opportunity(
            RecordTypeId = tipo(Opportunity.SObjectType, 'Venda_B2C'),
            AccountId = cliente.Id,
            Name = 'Teste Negocio Daqui a Tres Dias',
            StageName = 'Qualificação',
            CloseDate = Date.today().addDays(30),
            DataTestDrive__c = Date.today().addDays(3),
            OwnerId = flavia.Id
        );
        Opportunity perdido = aberto.clone();
        perdido.Name = 'Teste Negocio Perdido';
        perdido.StageName = 'Perdido';
        perdido.MotivoDePerda__c = 'Preco';
        perdido.DataTestDrive__c = Date.today().addDays(2);
        insert new List<Opportunity>{ aberto, perdido };
    }

    private static String testDrivesVistosPor(String perfil, Integer quantidade) {
        ProximosTestDrives.Pedido pedido = new ProximosTestDrives.Pedido();
        pedido.quantidade = quantidade;
        String testDrives;
        System.runAs(comercial(perfil)) {
            testDrives = ProximosTestDrives.listar(new List<ProximosTestDrives.Pedido>{ pedido })[0].testDrives;
        }
        return testDrives;
    }

    private static String testDrivesVistosPelaComercial() {
        return testDrivesVistosPor('Comercial B2C Lobauto', null);
    }

    /** Quantas linhas numeradas ("1. ...") tem a lista. */
    private static Integer linhasNumeradas(String lista) {
        Integer linhas = 0;
        for (String linha : lista.split('\n')) {
            if (linha.substringBefore('. ').isNumeric()) {
                linhas++;
            }
        }
        return linhas;
    }

    @IsTest
    static void juntaLeadsENegociosPelaData() {
        String testDrives = testDrivesVistosPelaComercial();

        List<String> ordemEsperada = new List<String>{
            'Teste Lead Hoje',
            'Teste Negocio Daqui a Tres Dias',
            'Teste Lead Daqui a Quatro Dias',
            'Teste Lead Daqui a Cinco Dias',
            'Teste Lead Daqui a Seis Dias'
        };
        Integer anterior = -1;
        for (String nome : ordemEsperada) {
            Integer posicao = testDrives.indexOf(nome);
            System.assert(posicao > anterior, nome + ' esta fora de ordem ou falta. Veio: ' + testDrives);
            anterior = posicao;
        }
    }

    @IsTest
    static void mostraCincoPorDefeito() {
        String testDrives = testDrivesVistosPelaComercial();

        System.assertEquals(5, linhasNumeradas(testDrives), 'Sem quantidade pedida vem cinco. Veio: ' + testDrives);
        System.assert(!testDrives.contains('Teste Lead Daqui a Dez Dias'), 'O sexto ja nao cabe. Veio: ' + testDrives);
    }

    @IsTest
    static void respeitaAQuantidadePedida() {
        String testDrives = testDrivesVistosPor('Comercial B2C Lobauto', 7);

        System.assert(
            testDrives.contains('Teste Lead Daqui a Dez Dias'),
            'Pedindo sete, ja cabe o de daqui a dez dias. Veio: ' + testDrives
        );
    }

    @IsTest
    static void deixaDeForaOsQueJaPassaram() {
        String testDrives = testDrivesVistosPelaComercial();

        System.assert(!testDrives.contains('Teste Lead Ontem'), 'O de ontem ja passou. Veio: ' + testDrives);
    }

    @IsTest
    static void deixaDeForaLeadsPerdidasENegociosFechados() {
        String testDrives = testDrivesVistosPelaComercial();

        System.assert(!testDrives.contains('Teste Lead Perdida'), 'A lead perdida nao conta. Veio: ' + testDrives);
        System.assert(
            !testDrives.contains('Teste Negocio Perdido'),
            'O negocio perdido nao conta. Veio: ' + testDrives
        );
    }

    @IsTest
    static void oDeHojeDizHoje() {
        String testDrives = testDrivesVistosPelaComercial();

        String linhaDeHoje = '';
        for (String linha : testDrives.split('\n')) {
            if (linha.contains('Teste Lead Hoje')) {
                linhaDeHoje = linha;
            }
        }
        System.assert(linhaDeHoje.contains('Hoje ·'), 'O test drive de hoje diz Hoje. Veio: ' + testDrives);
    }

    @IsTest
    static void oComercialDeFrotasRecebeUmaExplicacao() {
        String testDrives = testDrivesVistosPor('Comercial B2B Lobauto', null);

        System.assertEquals(
            'Os test drives são marcados pelos comerciais de particulares e não tens acesso a eles.',
            testDrives
        );
    }

    @IsTest
    static void semTestDrivesDizQueNaoHa() {
        delete [SELECT Id FROM Lead];
        delete [SELECT Id FROM Opportunity];

        System.assertEquals('Não há test drives marcados a partir de hoje.', testDrivesVistosPelaComercial());
    }
}
