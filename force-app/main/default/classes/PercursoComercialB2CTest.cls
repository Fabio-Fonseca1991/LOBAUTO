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
        return modeloComStock(null);
    }

    /** Uma viatura em stock com a condicao pedida (Novo, Usado...), ou qualquer uma se a condicao vier vazia. */
    private static PricebookEntry modeloComStock(String condicao) {
        Set<Id> comStock = new Set<Id>();
        for (Asset viatura : [SELECT Product2Id, Condicao__c FROM Asset WHERE EstadoDeStock__c = 'Em Stock']) {
            if (condicao == null || viatura.Condicao__c == condicao) {
                comStock.add(viatura.Product2Id);
            }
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

    /** A viatura em stock do modelo dado, com a condicao pedida. */
    private static Asset viaturaEmStock(Id modelo, String condicao) {
        return [
            SELECT Id, Name
            FROM Asset
            WHERE Product2Id = :modelo AND EstadoDeStock__c = 'Em Stock' AND Condicao__c = :condicao
            LIMIT 1
        ];
    }

    /** O plano de manutencao de 36 meses, no catalogo do stand. */
    private static PricebookEntry planoDeManutencao() {
        return [
            SELECT Id, UnitPrice, Product2Id, Product2.DuracaoDoPlanoMeses__c
            FROM PricebookEntry
            WHERE Pricebook2.Name = :CATALOGO_DO_STAND AND Product2.ProductCode = 'PLN-036' AND IsActive = TRUE
            LIMIT 1
        ];
    }

    private static OpportunityLineItem linha(Opportunity negocio, PricebookEntry entrada, Id viatura) {
        return new OpportunityLineItem(
            OpportunityId = negocio.Id,
            PricebookEntryId = entrada.Id,
            Quantity = 1,
            UnitPrice = entrada.UnitPrice,
            Viatura__c = viatura
        );
    }

    /** Um cliente particular com NIF e morada, que o CPCV exige. */
    private static Account clienteParticular() {
        Account cliente = [
            SELECT Id, Name, NIF__c, PersonMailingStreet, PersonMailingCity
            FROM Account
            WHERE IsPersonAccount = TRUE
            LIMIT 1
        ];
        // Num Person Account o nome e calculado e nao se escreve, por isso
        // grava-se so o que falta em vez do registo inteiro.
        Account completar = new Account(Id = cliente.Id);
        if (String.isBlank(cliente.NIF__c)) {
            completar.NIF__c = '2' + String.valueOf(Math.abs(Crypto.getRandomInteger())).right(8);
        }
        if (String.isBlank(cliente.PersonMailingStreet)) {
            completar.PersonMailingStreet = 'Rua de Teste, 1';
        }
        if (String.isBlank(cliente.PersonMailingCity)) {
            completar.PersonMailingCity = 'Porto';
        }
        update completar;
        return cliente;
    }

    /** O que o CPCV obriga a ter preenchido antes de o negocio chegar a essa fase. */
    private static Opportunity prontoParaCpcv(Id negocio, Date dataDeEntrega) {
        return new Opportunity(
            Id = negocio,
            StageName = 'CPCV',
            DataPrevistaDeEntrega__c = dataDeEntrega,
            ValorDoSinal__c = 5000,
            ModalidadeDeFinanciamento__c = 'Pronto pagamento'
        );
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

    /** Um modelo de carro do catalogo, para dizer que carro e a retoma. */
    private static Product2 modeloDeCarro() {
        return [SELECT Id, Name FROM Product2 WHERE Family = 'Mercedes-Benz Cars' AND IsActive = TRUE LIMIT 1];
    }

    /** Uma matricula que de certeza nao existe nas viaturas: nenhuma comeca por ZZ. */
    private static String matriculaNova() {
        Integer dois = Math.mod(Math.abs(Crypto.getRandomInteger()), 90) + 10;
        return 'ZZ-' + dois + '-ZZ';
    }

    /**
     * Leva um negocio ja aberto ate Closed Won pelo caminho normal: uma viatura
     * em stock na linha, negociacao, CPCV e fecho. E o que qualquer venda faz.
     */
    private static void ganharComViatura(Opportunity negocio, Date dataDoCpcv, Date dataDeEntrega) {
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
        update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');
        Opportunity cpcv = prontoParaCpcv(negocio.Id, dataDeEntrega);
        cpcv.DataCPCV__c = dataDoCpcv;
        cpcv.DescontoComercial__c = 3;
        update cpcv;
        update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');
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
            Opportunity cpcv = prontoParaCpcv(negocio.Id, dataDoCpcv.addDays(30));
            cpcv.DataCPCV__c = dataDoCpcv;
            cpcv.DescontoComercial__c = 3;
            update cpcv;

            update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');

            Opportunity ganho = [SELECT StageName, CloseDate FROM Opportunity WHERE Id = :negocio.Id];
            System.assertEquals('Closed Won', ganho.StageName, 'A comercial tem de conseguir fechar a venda');
            System.assertEquals(dataDoCpcv, ganho.CloseDate, 'A data de fecho e a da assinatura do CPCV');

            Asset vendida = [
                SELECT EstadoDeStock__c, AccountId, ContactId, PurchaseDate, InstallDate
                FROM Asset
                WHERE Id = :viatura.Id
            ];
            System.assertEquals('Vendido', vendida.EstadoDeStock__c, 'A viatura tem de ficar vendida');
            System.assertEquals(cliente.Id, vendida.AccountId, 'A viatura passa para o cliente');
            System.assertEquals(dataDoCpcv, vendida.PurchaseDate, 'A data de compra e a do CPCV');
            System.assertEquals(
                dataDoCpcv.addDays(30),
                vendida.InstallDate,
                'A data de entrega da viatura e a combinada no CPCV'
            );
            Account comContacto = [SELECT PersonContactId FROM Account WHERE Id = :cliente.Id];
            System.assertEquals(
                comContacto.PersonContactId,
                vendida.ContactId,
                'A viatura fica ligada ao contacto do cliente, para a oficina saber a quem telefonar'
            );
        }
    }

    @IsTest
    static void naoGanhaUmaVendaSemEscolherAViatura() {
        System.runAs(comercialB2C()) {
            // O erro que deixava o cliente sem carro: a linha traz o modelo do
            // catalogo, mas enquanto o campo Viatura estiver vazio nao ha carro
            // nenhum para entregar e o negocio nao pode ser ganho.
            Opportunity negocio = abrirNegocio(clienteParticular(), 'Teste de venda - sem escolher a viatura');
            PricebookEntry carro = modeloComStock('Novo');
            System.assertNotEquals(null, carro, 'Faltam carros novos em stock no catalogo do stand');
            Asset viatura = viaturaEmStock(carro.Product2Id, 'Novo');
            OpportunityLineItem linhaDoCarro = linha(negocio, carro, viatura.Id);
            insert linhaDoCarro;
            update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');
            Opportunity cpcv = prontoParaCpcv(negocio.Id, Date.today().addDays(30));
            cpcv.DataCPCV__c = Date.today();
            update cpcv;

            // Depois do CPCV alguem tira o carro da linha: o negocio volta a nao
            // ter viatura escolhida e nao pode ser ganho.
            update new OpportunityLineItem(Id = linhaDoCarro.Id, Viatura__c = null);
            System.assertEquals(
                0,
                [SELECT ViaturasNoNegocio__c FROM Opportunity WHERE Id = :negocio.Id].ViaturasNoNegocio__c,
                'Uma linha so com o modelo nao conta como viatura escolhida'
            );

            String mensagem = '';
            try {
                update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');
            } catch (DmlException erro) {
                mensagem = erro.getMessage();
            }
            System.assert(
                mensagem.contains('campo Viatura'),
                'Ganhar sem viatura escolhida tem de ser recusado. Erro: ' + mensagem
            );

            // Com o carro de volta na linha, a mesma venda fecha e entrega.
            update new OpportunityLineItem(Id = linhaDoCarro.Id, Viatura__c = viatura.Id);
            System.assertEquals(
                1,
                [SELECT ViaturasNoNegocio__c FROM Opportunity WHERE Id = :negocio.Id].ViaturasNoNegocio__c,
                'Escolhida a viatura, o negocio passa a contar uma'
            );
            update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');
            System.assertEquals(
                'Vendido',
                [SELECT EstadoDeStock__c FROM Asset WHERE Id = :viatura.Id].EstadoDeStock__c,
                'Com a viatura escolhida, ganhar o negocio entrega-a ao cliente'
            );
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

            // O valor e a identificacao da retoma so sao exigidos quando o negocio
            // chega a negociacao, que e quando o carro e avaliado.
            Boolean recusado = false;
            try {
                update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');
            } catch (DmlException erro) {
                recusado = true;
            }
            System.assert(recusado, 'Em negociacao a retoma tem de ter valor');

            update new Opportunity(
                Id = negocio.Id,
                StageName = 'Negotiation/Review',
                ModeloDaRetoma__c = modeloDeCarro().Id,
                QuilometragemDaRetoma__c = 120000,
                ValorDeRetoma__c = 8500
            );
            Opportunity emNegociacao = [SELECT StageName FROM Opportunity WHERE Id = :negocio.Id];
            System.assertEquals('Negotiation/Review', emNegociacao.StageName, 'Com a retoma avaliada o negocio avanca');
        }
    }

    @IsTest
    static void converteUmaLeadComTestDriveMarcado() {
        System.runAs(comercialB2C()) {
            Id tipoParticular = [
                SELECT Id
                FROM RecordType
                WHERE SobjectType = 'Lead' AND DeveloperName = 'Particular_B2C'
                LIMIT 1
            ]
            .Id;
            // A lead fica como o botao "Marcar test drive" a deixa: com a data, no
            // estado Test Drive Agendado e com um evento "Test Drive" com hora.
            Date dia = Date.today().addDays(3);
            Lead lead = new Lead(
                RecordTypeId = tipoParticular,
                FirstName = 'Teste',
                LastName = 'Test drive marcado',
                Email = 'teste.testdrive@example.com',
                Status = 'Test Drive Agendado',
                DataTestDrive__c = dia
            );
            insert lead;
            Datetime inicio = Datetime.newInstance(dia, Time.newInstance(15, 0, 0, 0));
            insert new Event(Subject = 'Test Drive', WhoId = lead.Id, StartDateTime = inicio, DurationInMinutes = 60);

            Database.LeadConvert conversao = new Database.LeadConvert();
            conversao.setLeadId(lead.Id);
            conversao.setConvertedStatus('Closed - Converted');
            Database.LeadConvertResult resultado = Database.convertLead(conversao);
            System.assert(resultado.isSuccess(), 'A lead com test drive marcado tem de converter');

            // O fluxo do negocio procura o evento "Test Drive" pelo nome: tem de
            // encontrar o da lead em vez de criar um segundo, de dia inteiro.
            List<Event> eventos = [
                SELECT WhoId, IsAllDayEvent, StartDateTime
                FROM Event
                WHERE WhatId = :resultado.getOpportunityId() AND Subject = 'Test Drive'
            ];
            System.assertEquals(1, eventos.size(), 'Depois da conversao fica um so evento de test drive');
            System.assertEquals(false, eventos[0].IsAllDayEvent, 'O evento guarda a hora marcada');
            System.assertEquals(inicio, eventos[0].StartDateTime, 'A hora do test drive nao muda');
            System.assertEquals(resultado.getContactId(), eventos[0].WhoId, 'O evento passa para o cliente');
        }
    }

    @IsTest
    static void converteUmaLeadComQualquerFinanciamento() {
        // A conversao copia a modalidade de financiamento da lead para o negocio.
        // Se o negocio nao tiver o mesmo valor que a lead, a conversao falha toda,
        // por isso experimenta-se cada valor que a lead oferece, lido da propria lead.
        List<String> modalidades = new List<String>();
        for (Schema.PicklistEntry valor : Lead.ModalidadeDeFinanciamento__c.getDescribe().getPicklistValues()) {
            if (valor.isActive()) {
                modalidades.add(valor.getValue());
            }
        }

        System.runAs(comercialB2C()) {
            Id tipoParticular = [
                SELECT Id
                FROM RecordType
                WHERE SobjectType = 'Lead' AND DeveloperName = 'Particular_B2C'
                LIMIT 1
            ]
            .Id;
            for (Integer i = 0; i < modalidades.size(); i++) {
                String modalidade = modalidades[i];
                Lead lead = new Lead(
                    RecordTypeId = tipoParticular,
                    FirstName = 'Teste',
                    LastName = 'Financiamento ' + i,
                    Email = 'teste.financiamento' + i + '@example.com',
                    ModalidadeDeFinanciamento__c = modalidade
                );
                insert lead;

                Database.LeadConvert conversao = new Database.LeadConvert();
                conversao.setLeadId(lead.Id);
                conversao.setConvertedStatus('Closed - Converted');
                Database.LeadConvertResult resultado = Database.convertLead(conversao, false);
                System.assert(
                    resultado.isSuccess(),
                    'A lead com financiamento ' + modalidade + ' tem de converter: ' + resultado.getErrors()
                );

                Opportunity negocio = [
                    SELECT ModalidadeDeFinanciamento__c
                    FROM Opportunity
                    WHERE Id = :resultado.getOpportunityId()
                ];
                System.assertEquals(
                    modalidade,
                    negocio.ModalidadeDeFinanciamento__c,
                    'O financiamento da lead passa para o negocio'
                );
            }
        }
    }

    @IsTest
    static void naoNegoceiaUmaRetomaSemIdentificarAViatura() {
        System.runAs(comercialB2C()) {
            Opportunity negocio = abrirNegocio(clienteParticular(), 'Teste de retoma - sem identificar o carro');
            // Ha valor mas nao se sabe que carro e: sem modelo, matricula e
            // quilometros a viatura nao pode entrar em stock quando o negocio for ganho.
            String mensagem = '';
            try {
                update new Opportunity(
                    Id = negocio.Id,
                    StageName = 'Negotiation/Review',
                    Retoma__c = true,
                    ValorDeRetoma__c = 8500
                );
            } catch (DmlException erro) {
                mensagem = erro.getMessage();
            }
            System.assert(
                mensagem.contains('modelo, matrícula e quilometragem'),
                'A negociacao tem de exigir a identificacao da retoma. Erro: ' + mensagem
            );
        }
    }

    @IsTest
    static void recebeARetomaEmStockAoGanhar() {
        System.runAs(comercialB2C()) {
            Account cliente = clienteParticular();
            Opportunity negocio = abrirNegocio(cliente, 'Teste de retoma - carro novo para nos');
            Product2 modelo = modeloDeCarro();
            String matricula = matriculaNova();
            update new Opportunity(
                Id = negocio.Id,
                Retoma__c = true,
                ModeloDaRetoma__c = modelo.Id,
                // Escrita em minusculas de proposito: a viatura tem de ficar com a matricula limpa.
                MatriculaRetoma__c = matricula.toLowerCase(),
                QuilometragemDaRetoma__c = 85000,
                ValorDeRetoma__c = 8500
            );

            Date dataDoCpcv = Date.today();
            Date dataDeEntrega = dataDoCpcv.addDays(30);
            ganharComViatura(negocio, dataDoCpcv, dataDeEntrega);

            List<Asset> retomas = [
                SELECT
                    Name,
                    Account.Name,
                    RecordType.DeveloperName,
                    Product2Id,
                    Matricula__c,
                    Condicao__c,
                    EstadoDeStock__c,
                    Quilometragem__c,
                    Price,
                    PurchaseDate,
                    DataEntradaStockUsado__c,
                    NumeroDeProprietariosAnteriores__c,
                    NegocioDeRetoma__c
                FROM Asset
                WHERE Matricula__c = :matricula
            ];
            System.assertEquals(1, retomas.size(), 'A retoma entra em stock como uma viatura');
            Asset retoma = retomas[0];
            System.assertEquals('Lobauto — Stock', retoma.Account.Name, 'A retoma fica na conta de stock');
            System.assertEquals('Ligeiro', retoma.RecordType.DeveloperName, 'Um carro do catalogo da um ligeiro');
            System.assertEquals(modelo.Id, retoma.Product2Id, 'A viatura e do modelo escolhido no negocio');
            System.assertEquals(
                modelo.Name.replace('Mercedes-Benz ', '') + ' — ' + matricula,
                retoma.Name,
                'O nome segue a convencao das outras viaturas em stock'
            );
            System.assertEquals(matricula, retoma.Matricula__c, 'A matricula fica em maiusculas');
            System.assertEquals('Usado', retoma.Condicao__c, 'Uma retoma e sempre um usado');
            System.assertEquals('Em Preparação', retoma.EstadoDeStock__c, 'Entra em preparacao, ainda nao a venda');
            System.assertEquals(85000, retoma.Quilometragem__c, 'Os quilometros vem do negocio');
            System.assertEquals(8500, retoma.Price, 'O preco e o que a Lobauto pagou pela retoma');
            System.assertEquals(dataDoCpcv, retoma.PurchaseDate, 'Comprada no dia do CPCV');
            System.assertEquals(dataDeEntrega, retoma.DataEntradaStockUsado__c, 'Entra em stock no dia da entrega');
            System.assertEquals(1, retoma.NumeroDeProprietariosAnteriores__c, 'O cliente conta como proprietario');
            System.assertEquals(negocio.Id, retoma.NegocioDeRetoma__c, 'A viatura sabe de que negocio veio');

            // Gravar o negocio outra vez depois de ganho nao cria uma segunda viatura.
            update new Opportunity(Id = negocio.Id, Description = 'Gravado outra vez depois de ganho');
            System.assertEquals(
                1,
                [SELECT COUNT() FROM Asset WHERE Matricula__c = :matricula],
                'O mesmo negocio nao pode por a retoma em stock duas vezes'
            );
        }
    }

    @IsTest
    static void recuperaUmaViaturaConhecidaNaRetoma() {
        // Um carro que a Lobauto ja vendeu um dia volta como retoma: entra no
        // mesmo registo, com a historia toda, em vez de se criar outro.
        Asset conhecida = [
            SELECT Id, Matricula__c, Product2Id, NumeroDeProprietariosAnteriores__c
            FROM Asset
            WHERE EstadoDeStock__c = 'Vendido' AND Matricula__c != NULL
            LIMIT 1
        ];
        Decimal donosAntes = conhecida.NumeroDeProprietariosAnteriores__c == null
            ? 0
            : conhecida.NumeroDeProprietariosAnteriores__c;

        Opportunity negocio;
        System.runAs(comercialB2C()) {
            negocio = abrirNegocio(clienteParticular(), 'Teste de retoma - carro que ja conhecemos');
            update new Opportunity(
                Id = negocio.Id,
                Retoma__c = true,
                ModeloDaRetoma__c = modeloDeCarro().Id,
                MatriculaRetoma__c = conhecida.Matricula__c,
                QuilometragemDaRetoma__c = 150000,
                ValorDeRetoma__c = 6000
            );
            Date dataDoCpcv = Date.today();
            ganharComViatura(negocio, dataDoCpcv, dataDoCpcv.addDays(15));
        }

        // As verificacoes ficam fora do runAs: o contrato de frota e coisa do
        // lado B2B e a comercial de particulares nem sequer ve esse campo.
        System.assertEquals(
            1,
            [SELECT COUNT() FROM Asset WHERE Matricula__c = :conhecida.Matricula__c],
            'A matricula e unica: o carro volta ao mesmo registo, nao se cria outro'
        );
        Asset deVolta = [
            SELECT
                Account.Name,
                Product2Id,
                Condicao__c,
                EstadoDeStock__c,
                Quilometragem__c,
                Price,
                DataVendaUsado__c,
                ValorVendaUsado__c,
                ContratoFrota__c,
                NumeroDeProprietariosAnteriores__c,
                NegocioDeRetoma__c
            FROM Asset
            WHERE Id = :conhecida.Id
        ];
        System.assertEquals('Lobauto — Stock', deVolta.Account.Name, 'O carro volta para a conta de stock');
        System.assertEquals('Em Preparação', deVolta.EstadoDeStock__c, 'Volta a entrar em preparacao');
        System.assertEquals('Usado', deVolta.Condicao__c, 'Volta como usado');
        System.assertEquals(conhecida.Product2Id, deVolta.Product2Id, 'O modelo que a viatura ja tinha fica');
        System.assertEquals(150000, deVolta.Quilometragem__c, 'Os quilometros sao os de agora');
        System.assertEquals(6000, deVolta.Price, 'O preco passa a ser o valor da retoma');
        System.assertEquals(null, deVolta.DataVendaUsado__c, 'A venda anterior sai da viatura');
        System.assertEquals(null, deVolta.ValorVendaUsado__c, 'O valor da venda anterior sai da viatura');
        System.assertEquals(null, deVolta.ContratoFrota__c, 'Deixa de estar coberta por um contrato de frota');
        System.assertEquals(donosAntes + 1, deVolta.NumeroDeProprietariosAnteriores__c, 'Mais um proprietario');
        System.assertEquals(negocio.Id, deVolta.NegocioDeRetoma__c, 'A viatura sabe de que negocio veio');
    }

    @IsTest
    static void activaOPlanoDeManutencaoAoGanhar() {
        Account cliente;
        Opportunity negocio;
        Asset viatura;
        PricebookEntry plano = planoDeManutencao();
        Date dataDoCpcv = Date.today();
        Date dataDeEntrega = dataDoCpcv.addDays(30);

        System.runAs(comercialB2C()) {
            cliente = clienteParticular();
            negocio = abrirNegocio(cliente, 'Teste de plano - carro novo com plano');
            PricebookEntry carro = modeloComStock('Novo');
            System.assertNotEquals(null, carro, 'Faltam carros novos em stock no catalogo do stand');
            viatura = viaturaEmStock(carro.Product2Id, 'Novo');

            // O carro e o plano entram como produtos, como em qualquer venda.
            insert linha(negocio, carro, viatura.Id);
            insert linha(negocio, plano, null);
            Opportunity comPlano = [SELECT PlanosDeManutencao__c FROM Opportunity WHERE Id = :negocio.Id];
            System.assertEquals(1, comPlano.PlanosDeManutencao__c, 'O negocio conta a linha do plano');

            update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');
            Opportunity cpcv = prontoParaCpcv(negocio.Id, dataDeEntrega);
            cpcv.DataCPCV__c = dataDoCpcv;
            cpcv.DescontoComercial__c = 3;
            update cpcv;
            update new Opportunity(Id = negocio.Id, StageName = 'Closed Won');

            // A comercial ve o contrato que a venda dela criou.
            Opportunity ganho = [SELECT ContratoDeServico__r.Name FROM Opportunity WHERE Id = :negocio.Id];
            System.assertNotEquals(null, ganho.ContratoDeServico__r.Name, 'O negocio ganho aponta para o contrato');
        }

        Opportunity ganho = [SELECT ContratoDeServico__c FROM Opportunity WHERE Id = :negocio.Id];
        ServiceContract contrato = [
            SELECT Name, AccountId, Status, StartDate, EndDate, Term
            FROM ServiceContract
            WHERE Id = :ganho.ContratoDeServico__c
        ];
        System.assertEquals(cliente.Id, contrato.AccountId, 'O contrato e do cliente');
        // O estado e calculado pela plataforma a partir das datas: com a
        // entrega daqui a 30 dias, o plano ainda nao comecou.
        System.assertEquals('Inactive', contrato.Status, 'Antes da entrega o plano ainda nao esta activo');
        System.assertEquals(dataDeEntrega, contrato.StartDate, 'O plano comeca na entrega do carro');
        System.assertEquals(
            dataDeEntrega.addMonths(36).addDays(-1),
            contrato.EndDate,
            'Um plano de 36 meses acaba na vespera do aniversario'
        );
        System.assertEquals(36, contrato.Term, 'O prazo e o do produto');

        List<ContractLineItem> linhas = [
            SELECT Id, AssetId, Product2Id, UnitPrice
            FROM ContractLineItem
            WHERE ServiceContractId = :contrato.Id
        ];
        System.assertEquals(1, linhas.size(), 'O contrato tem uma linha: o plano');
        System.assertEquals(viatura.Id, linhas[0].AssetId, 'A linha do plano esta ligada ao carro vendido');
        System.assertEquals(plano.Product2Id, linhas[0].Product2Id, 'A linha do contrato e o produto do plano');
        System.assertEquals(plano.UnitPrice, linhas[0].UnitPrice, 'Ao preco a que foi vendido');

        List<Entitlement> direitos = [
            SELECT Type, AssetId, ContractLineItemId, StartDate, EndDate
            FROM Entitlement
            WHERE ServiceContractId = :contrato.Id
        ];
        System.assertEquals(1, direitos.size(), 'O carro fica com um entitlement');
        System.assertEquals('Plano de Manutenção', direitos[0].Type, 'Do tipo plano de manutencao');
        System.assertEquals(viatura.Id, direitos[0].AssetId, 'Ligado ao carro vendido');
        System.assertEquals(linhas[0].Id, direitos[0].ContractLineItemId, 'E a linha do plano');
        System.assertEquals(dataDeEntrega, direitos[0].StartDate, 'Com o inicio do plano');
        System.assertEquals(contrato.EndDate, direitos[0].EndDate, 'E o fim do plano');

        Asset coberta = [SELECT ContratoFrota__c FROM Asset WHERE Id = :viatura.Id];
        System.assertEquals(contrato.Id, coberta.ContratoFrota__c, 'O carro sabe que contrato o cobre');

        // Gravar o negocio outra vez depois de ganho nao cria um segundo contrato.
        update new Opportunity(Id = negocio.Id, Description = 'Gravado outra vez depois de ganho');
        System.assertEquals(
            1,
            [SELECT COUNT() FROM ContractLineItem WHERE AssetId = :viatura.Id],
            'O mesmo negocio nao pode criar o plano duas vezes'
        );
    }

    @IsTest
    static void oStandSoVendeCarrosEPlanos() {
        System.runAs(comercialB2C()) {
            // O que a comercial ve ao adicionar produtos a uma venda e a lista de
            // precos do stand: so carros de passageiros e planos, nunca vans nem
            // camioes, que sao coisa de frotas.
            Integer foraDoStand = [
                SELECT COUNT()
                FROM PricebookEntry
                WHERE
                    Pricebook2.Name = :CATALOGO_DO_STAND
                    AND IsActive = TRUE
                    AND Product2.Family NOT IN ('Mercedes-Benz Cars', 'Outras Marcas', 'Planos de Manutenção')
            ];
            System.assertEquals(0, foraDoStand, 'O catalogo do stand so pode ter carros e planos activos');
            Integer carros = [
                SELECT COUNT()
                FROM PricebookEntry
                WHERE
                    Pricebook2.Name = :CATALOGO_DO_STAND
                    AND IsActive = TRUE
                    AND Product2.Family = 'Mercedes-Benz Cars'
            ];
            System.assert(carros > 0, 'O catalogo do stand tem de ter carros para vender');
        }
    }

    @IsTest
    static void naoVendePlanoEmViaturaUsada() {
        // O stand so vende carros, e os usados em stock sao vans e camioes, por
        // isso o carro usado deste teste e criado aqui (como administrador: a
        // comercial nao cria viaturas). Fica num modelo que o stand vende.
        PricebookEntry usado = modeloComStock('Novo');
        System.assertNotEquals(null, usado, 'Faltam carros em stock no catalogo do stand');
        String matricula = matriculaNova();
        Asset viatura = new Asset(
            Name = 'Teste usado — ' + matricula,
            AccountId = [SELECT Id FROM Account WHERE Name = 'Lobauto — Stock' LIMIT 1]
            .Id,
            RecordTypeId = [SELECT Id FROM RecordType WHERE SobjectType = 'Asset' AND DeveloperName = 'Ligeiro' LIMIT 1]
            .Id,
            Product2Id = usado.Product2Id,
            Matricula__c = matricula,
            Condicao__c = 'Usado',
            EstadoDeStock__c = 'Em Stock',
            Quilometragem__c = 90000
        );
        insert viatura;

        System.runAs(comercialB2C()) {
            PricebookEntry plano = planoDeManutencao();

            // Primeiro a viatura usada, depois o plano: o plano e recusado.
            Opportunity negocio = abrirNegocio(clienteParticular(), 'Teste de plano - usado, plano depois');
            OpportunityLineItem linhaDoUsado = linha(negocio, usado, viatura.Id);
            insert linhaDoUsado;
            String mensagem = '';
            try {
                insert linha(negocio, plano, null);
            } catch (DmlException erro) {
                mensagem = erro.getMessage();
            }
            System.assert(
                mensagem.contains('viatura nova'),
                'O plano num usado tem de ser recusado. Erro: ' + mensagem
            );

            // Liberta-se a viatura, senao o segundo negocio era recusado por ela
            // estar prometida ao primeiro, e nao pelo plano.
            update new OpportunityLineItem(Id = linhaDoUsado.Id, Viatura__c = null);

            // Primeiro o plano, depois a viatura usada: a viatura e recusada.
            Opportunity outro = abrirNegocio(clienteParticular(), 'Teste de plano - plano, usado depois');
            insert linha(outro, plano, null);
            mensagem = '';
            try {
                insert linha(outro, usado, viatura.Id);
            } catch (DmlException erro) {
                mensagem = erro.getMessage();
            }
            System.assert(
                mensagem.contains('viatura nova'),
                'Um usado num negocio que ja tem plano tem de ser recusado. Erro: ' + mensagem
            );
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

            // Sem carro nao se chega sequer ao CPCV: o contrato imprime a matricula.
            String mensagem = '';
            try {
                update prontoParaCpcv(negocio.Id, Date.today().addDays(30));
            } catch (DmlException erro) {
                mensagem = erro.getMessage();
            }
            System.assert(
                mensagem.contains('Para gerar o CPCV'),
                'Uma venda sem viatura nao pode chegar ao CPCV. Erro: ' + mensagem
            );
        }
    }

    @IsTest
    static void geraOCpcvAoChegarAoCpcv() {
        System.runAs(comercialB2C()) {
            Opportunity negocio = abrirNegocio(clienteParticular(), 'Teste de CPCV - gerado sozinho');
            PricebookEntry carro = modeloComStock('Novo');
            insert linha(negocio, carro, viaturaEmStock(carro.Product2Id, 'Novo').Id);
            update new Opportunity(Id = negocio.Id, StageName = 'Negotiation/Review');

            // Sem data do CPCV de proposito: ao entrar na fase fica com a de hoje,
            // e o PDF e feito em fila, que so corre no stopTest.
            Test.startTest();
            update prontoParaCpcv(negocio.Id, Date.today().addDays(30));
            Test.stopTest();

            Opportunity emCpcv = [SELECT DataCPCV__c FROM Opportunity WHERE Id = :negocio.Id];
            System.assertEquals(Date.today(), emCpcv.DataCPCV__c, 'O CPCV fica com a data de hoje');

            List<ContentDocumentLink> ficheiros = [
                SELECT ContentDocument.Title
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :negocio.Id
            ];
            System.assertEquals(1, ficheiros.size(), 'O CPCV fica guardado nas Notas e Anexos do negocio');
            System.assert(
                ficheiros[0].ContentDocument.Title.startsWith('CPCV — '),
                'O ficheiro chama-se CPCV. Nome: ' + ficheiros[0].ContentDocument.Title
            );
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
                update prontoParaCpcv(negocio.Id, Date.today().addDays(30));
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
