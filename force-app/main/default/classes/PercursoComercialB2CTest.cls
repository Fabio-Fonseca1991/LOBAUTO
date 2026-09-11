/**
 * O mesmo que o teste das frotas, mas para o funil dos particulares.
 *
 * Corre como a comercial B2C e nao como administrador, porque um administrador
 * ve tudo e por isso nunca apanharia uma permissao em falta.
 *
 * Usa os dados reais da org e a Salesforce desfaz tudo no fim de cada teste.
 * O "with sharing" e essencial: sem ele o teste corria em modo de sistema e
 * veria registos que as regras de partilha escondem.
 */
@IsTest(SeeAllData=true)
private with sharing class PercursoComercialB2CTest {
    private static final String CATALOGO_DO_STAND = 'Stand Viaturas';

    private static User comercialB2C() {
        return [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'Comercial B2C Lobauto' AND IsActive = TRUE
            LIMIT 1
        ];
    }

    /** Uma viatura em stock que o stand possa mesmo vender. */
    private static PricebookEntry modeloComStock() {
        Set<Id> comStock = new Set<Id>();
        for (Asset viatura : [SELECT Product2Id FROM Asset WHERE EstadoDeStock__c = 'Em Stock']) {
            comStock.add(viatura.Product2Id);
        }
        for (PricebookEntry entrada : [
            SELECT Id, UnitPrice, Product2Id
            FROM PricebookEntry
            WHERE Pricebook2.Name = :CATALOGO_DO_STAND AND IsActive = TRUE AND Product2Id IN :comStock
        ]) {
            return entrada;
        }
        return null;
    }

    /** Um cliente particular com NIF, que o CPCV exige. */
    private static Account clienteParticular() {
        Account cliente = [SELECT Id, Name, NIF__c FROM Account WHERE IsPersonAccount = TRUE LIMIT 1];
        if (String.isBlank(cliente.NIF__c)) {
            // Num Person Account o nome e calculado e nao se escreve, por isso
            // grava-se so o campo que muda em vez do registo inteiro.
            cliente.NIF__c = '2' + String.valueOf(Math.abs(Crypto.getRandomInteger())).right(8);
            update new Account(Id = cliente.Id, NIF__c = cliente.NIF__c);
        }
        return cliente;
    }

    private static Opportunity abrirNegocio(Account cliente, String nome) {
        Id tipoB2C = [
            SELECT Id
            FROM RecordType
            WHERE SobjectType = 'Opportunity' AND DeveloperName = 'Venda_B2C'
            LIMIT 1
        ]
        .Id;
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = :CATALOGO_DO_STAND LIMIT 1].Id;
        Opportunity negocio = new Opportunity(
            Name = nome,
            AccountId = cliente.Id,
            RecordTypeId = tipoB2C,
            Pricebook2Id = catalogo,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert negocio;
        return negocio;
    }

    @IsTest
    static void veOsClientesParticularesEOStock() {
        System.runAs(comercialB2C()) {
            Integer particulares = [SELECT COUNT() FROM Account WHERE IsPersonAccount = TRUE];
            System.assert(particulares > 0, 'A comercial B2C tem de ver os clientes particulares');

            Integer viaturas = [SELECT COUNT() FROM Asset WHERE EstadoDeStock__c = 'Em Stock'];
            System.assert(viaturas > 0, 'Tem de ver o stock para escolher o carro do cliente');

            // Os dados de uma pessoa nao levam permissao propria: seguem os campos
            // equivalentes do contacto. Le-se um cliente a serio para confirmar que
            // a comercial ve mesmo o e-mail e a morada, que sao o que o CPCV precisa.
            Account pessoa = [
                SELECT PersonEmail, PersonMobilePhone, PersonMailingCity
                FROM Account
                WHERE IsPersonAccount = TRUE AND PersonEmail != NULL
                LIMIT 1
            ];
            System.assertNotEquals(null, pessoa.PersonEmail, 'Tem de ver o e-mail do cliente');
            System.assertNotEquals(null, pessoa.PersonMobilePhone, 'Tem de ver o telemovel do cliente');
            System.assertNotEquals(null, pessoa.PersonMailingCity, 'Tem de ver a morada do cliente');
        }
    }

    @IsTest
    static void naoVeOsNegociosDeFrota() {
        System.runAs(comercialB2C()) {
            Integer frotas = [
                SELECT COUNT()
                FROM Opportunity
                WHERE RecordType.DeveloperName = 'Frota_B2B' AND OwnerId != :UserInfo.getUserId()
            ];
            System.assertEquals(0, frotas, 'O funil das frotas dos outros nao lhe diz respeito');
        }
    }

    @IsTest
    static void levaUmaVendaAParticularAteGanho() {
        System.runAs(comercialB2C()) {
            Account cliente = clienteParticular();
            Opportunity negocio = abrirNegocio(cliente, 'Teste de permissoes - venda ganha');

            PricebookEntry entrada = modeloComStock();
            System.assertNotEquals(null, entrada, 'Faltam viaturas em stock no catalogo do stand');
            Asset viatura = [
                SELECT Id
                FROM Asset
                WHERE Product2Id = :entrada.Product2Id AND EstadoDeStock__c = 'Em Stock'
                LIMIT 1
            ];

            insert new OpportunityLineItem(
                OpportunityId = negocio.Id,
                PricebookEntryId = entrada.Id,
                Quantity = 1,
                UnitPrice = entrada.UnitPrice,
                Viatura__c = viatura.Id
            );

            // Em negociação a viatura fica reservada para este cliente.
            update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');
            Asset reservada = [SELECT EstadoDeStock__c FROM Asset WHERE Id = :viatura.Id];
            System.assertEquals('Reservado', reservada.EstadoDeStock__c, 'A viatura tem de ficar reservada');

            Date dataDoCpcv = Date.today();
            update new Opportunity(
                Id = negocio.Id,
                StageName = 'CPCV',
                DataCPCV__c = dataDoCpcv,
                DataPrevistaDeEntrega__c = dataDoCpcv.addDays(30),
                DescontoComercial__c = 3
            );

            update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');

            Opportunity ganho = [SELECT StageName, CloseDate FROM Opportunity WHERE Id = :negocio.Id];
            System.assertEquals('Closed Won', ganho.StageName, 'A comercial tem de conseguir fechar a venda');
            System.assertEquals(dataDoCpcv, ganho.CloseDate, 'A data de fecho e a da assinatura do CPCV');

            Asset vendida = [
                SELECT EstadoDeStock__c, AccountId, PurchaseDate
                FROM Asset
                WHERE Id = :viatura.Id
            ];
            System.assertEquals('Vendido', vendida.EstadoDeStock__c, 'A viatura tem de ficar vendida');
            System.assertEquals(cliente.Id, vendida.AccountId, 'A viatura passa para o cliente');
            System.assertEquals(dataDoCpcv, vendida.PurchaseDate, 'A data de compra e a do CPCV');
        }
    }

    @IsTest
    static void converteUmaLeadParticularEmNegocio() {
        System.runAs(comercialB2C()) {
            Id tipoParticular = [
                SELECT Id
                FROM RecordType
                WHERE SobjectType = 'Lead' AND DeveloperName = 'Particular_B2C'
                LIMIT 1
            ]
            .Id;
            // A lead vem do site com a retoma assinalada mas sem valor, porque o
            // valor so se apura quando o carro e avaliado. Antes, o negocio exigia
            // o valor assim que a caixa vinha marcada e recusava a conversao toda.
            Lead lead = new Lead(
                RecordTypeId = tipoParticular,
                FirstName = 'Teste',
                LastName = 'Conversao B2C',
                Email = 'teste.conversao@example.com',
                Retoma__c = true,
                MatriculaRetoma__c = 'AA-00-BB',
                DataTestDrive__c = Date.today().addDays(2)
            );
            insert lead;

            Database.LeadConvert conversao = new Database.LeadConvert();
            conversao.setLeadId(lead.Id);
            conversao.setConvertedStatus('Closed - Converted');
            Database.LeadConvertResult resultado = Database.convertLead(conversao);
            System.assert(resultado.isSuccess(), 'A comercial tem de conseguir converter a lead');

            Opportunity negocio = [
                SELECT RecordType.DeveloperName, Pricebook2.Name, DataTestDrive__c, Retoma__c, MatriculaRetoma__c
                FROM Opportunity
                WHERE Id = :resultado.getOpportunityId()
            ];
            System.assertEquals('Venda_B2C', negocio.RecordType.DeveloperName, 'O negocio entra no funil B2C');
            System.assertEquals(CATALOGO_DO_STAND, negocio.Pricebook2.Name, 'O negocio usa o catalogo do stand');
            System.assertEquals(
                lead.DataTestDrive__c,
                negocio.DataTestDrive__c,
                'A data do test drive passa para o negocio'
            );
            System.assertEquals(true, negocio.Retoma__c, 'A retoma indicada no site passa para o negocio');
            System.assertEquals(
                lead.MatriculaRetoma__c,
                negocio.MatriculaRetoma__c,
                'A matricula da retoma passa para o negocio'
            );

            // O valor da retoma so e exigido quando o negocio chega a negociacao.
            Boolean recusado = false;
            try {
                update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');
            } catch (DmlException erro) {
                recusado = true;
            }
            System.assert(recusado, 'Em negociacao a retoma tem de ter valor');

            update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review', ValorDeRetoma__c = 8500);
            Opportunity emNegociacao = [SELECT StageName FROM Opportunity WHERE Id = :negocio.Id];
            System.assertEquals('Negotiation/Review', emNegociacao.StageName, 'Com valor de retoma o negocio avanca');
        }
    }

    @IsTest
    static void marcaOTestDriveNoCalendario() {
        System.runAs(comercialB2C()) {
            Account cliente = clienteParticular();
            Opportunity negocio = abrirNegocio(cliente, 'Teste de permissoes - test drive');

            Date primeiraData = Date.today().addDays(3);
            update new Opportunity(Id = negocio.Id, DataTestDrive__c = primeiraData);

            List<Event> eventos = [SELECT ActivityDate, IsAllDayEvent, OwnerId FROM Event WHERE WhatId = :negocio.Id];
            System.assertEquals(1, eventos.size(), 'A data do test drive cria um evento no calendario');
            System.assertEquals(primeiraData, eventos[0].ActivityDate, 'O evento fica no dia do test drive');
            System.assert(eventos[0].IsAllDayEvent, 'Sem hora marcada, o evento e de dia inteiro');
            System.assertEquals(UserInfo.getUserId(), eventos[0].OwnerId, 'O evento e do comercial dono do negocio');

            // Remarcar muda a data do mesmo evento em vez de criar outro.
            Date segundaData = Date.today().addDays(5);
            update new Opportunity(Id = negocio.Id, DataTestDrive__c = segundaData);

            eventos = [SELECT ActivityDate FROM Event WHERE WhatId = :negocio.Id];
            System.assertEquals(1, eventos.size(), 'Remarcar nao pode deixar dois eventos');
            System.assertEquals(segundaData, eventos[0].ActivityDate, 'O evento passa para a nova data');
        }
    }

    @IsTest
    static void naoFechaUmaVendaSemViatura() {
        System.runAs(comercialB2C()) {
            Account cliente = clienteParticular();
            Opportunity negocio = abrirNegocio(cliente, 'Teste de permissoes - venda sem carro');
            Date dataDoCpcv = Date.today();
            update new Opportunity(
                Id = negocio.Id,
                StageName = 'CPCV',
                DataCPCV__c = dataDoCpcv,
                DataPrevistaDeEntrega__c = dataDoCpcv.addDays(30)
            );

            Boolean recusado = false;
            try {
                update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');
            } catch (DmlException erro) {
                recusado = true;
            }
            System.assert(recusado, 'Uma venda a particular nao pode ser ganha sem viatura');
        }
    }

    @IsTest
    static void oCpcvExigeONifDoComprador() {
        System.runAs(comercialB2C()) {
            Account semNif = [SELECT Id FROM Account WHERE IsPersonAccount = TRUE LIMIT 1];
            update new Account(Id = semNif.Id, NIF__c = null);

            Opportunity negocio = abrirNegocio(semNif, 'Teste de permissoes - sem NIF');
            Boolean recusado = false;
            try {
                update new Opportunity(
                    Id = negocio.Id,
                    StageName = 'CPCV',
                    DataCPCV__c = Date.today(),
                    DataPrevistaDeEntrega__c = Date.today().addDays(30)
                );
            } catch (DmlException erro) {
                recusado = true;
            }
            System.assert(recusado, 'O CPCV nao pode ser gerado sem o NIF do comprador');
        }
    }

    @IsTest
    static void umaVendaTemDeSerAUmParticular() {
        System.runAs(comercialB2C()) {
            Id tipoB2C = [
                SELECT Id
                FROM RecordType
                WHERE SobjectType = 'Opportunity' AND DeveloperName = 'Venda_B2C'
                LIMIT 1
            ]
            .Id;
            Boolean recusado = false;
            try {
                insert new Opportunity(
                    Name = 'Teste de permissoes - sem cliente',
                    RecordTypeId = tipoB2C,
                    StageName = 'Prospecting',
                    CloseDate = Date.today().addDays(30)
                );
            } catch (DmlException erro) {
                recusado = true;
            }
            System.assert(recusado, 'Uma venda a particular tem de ter um cliente');
        }
    }
}
