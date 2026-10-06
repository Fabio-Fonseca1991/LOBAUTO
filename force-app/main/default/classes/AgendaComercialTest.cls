@IsTest
private class AgendaComercialTest {
    private static Id tipoDeRegisto(SObjectType objecto, String nomeApi) {
        return objecto.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    private static Account empresa() {
        Account conta = new Account(
            Name = 'Teste Agenda - transportadora',
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );
        insert conta;
        return conta;
    }

    /** Um negocio de frota aberto do comercial, com a data do CPCV previsto (o fecho) e a da entrega. */
    private static Opportunity negocio(Account conta, String nome, Date fecho, Date entrega) {
        Opportunity novo = new Opportunity(
            Name = nome,
            AccountId = conta.Id,
            RecordTypeId = tipoDeRegisto(Opportunity.SObjectType, 'Frota_B2B'),
            StageName = 'Proposta / Cotação',
            CloseDate = fecho,
            DataPrevistaDeEntrega__c = entrega,
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert novo;
        return novo;
    }

    private static Lead leadComTestDrive(String apelido, Date dataDoTestDrive) {
        Lead lead = new Lead(
            LastName = apelido,
            RecordTypeId = tipoDeRegisto(Lead.SObjectType, 'Particular_B2C'),
            Status = 'Test Drive Agendado',
            DataTestDrive__c = dataDoTestDrive
        );
        insert lead;
        return lead;
    }

    /** A agenda do utilizador que corre o teste: o titulo de cada grupo e os titulos das linhas dele. */
    private static Map<String, Set<String>> agenda() {
        Map<String, Set<String>> porGrupo = new Map<String, Set<String>>();
        for (AgendaComercial.Grupo grupo : AgendaComercial.grupos()) {
            Set<String> titulos = new Set<String>();
            for (AgendaComercial.Item item : grupo.itens) {
                titulos.add(item.tipo + ': ' + item.titulo);
            }
            porGrupo.put(grupo.titulo, titulos);
        }
        return porGrupo;
    }

    private static void confirmaQueEsta(Map<String, Set<String>> agenda, String grupo, String linha) {
        System.assert(agenda.containsKey(grupo), 'Falta o grupo "' + grupo + '": ' + agenda);
        System.assert(agenda.get(grupo).contains(linha), 'Falta "' + linha + '" em "' + grupo + '": ' + agenda);
    }

    private static void confirmaQueNaoEsta(Map<String, Set<String>> agenda, String linha) {
        for (Set<String> titulos : agenda.values()) {
            System.assert(!titulos.contains(linha), '"' + linha + '" nao devia estar na agenda: ' + agenda);
        }
    }

    @IsTest
    static void oTituloDeCadaDiaDizODiaDaSemana() {
        Date hoje = Date.today();
        System.assert(AgendaComercial.tituloDoDia(hoje).startsWith('Hoje'), 'O dia de hoje chama-se Hoje');
        System.assert(AgendaComercial.tituloDoDia(hoje.addDays(1)).startsWith('Amanhã'), 'E o seguinte Amanhã');
        System.assertEquals(
            'qui 03/01',
            AgendaComercial.tituloDoDia(Date.newInstance(2030, 1, 3)),
            'Os outros dias: dia da semana e data'
        );
    }

    @IsTest
    static void umTestDriveApareceNoSeuDia() {
        Date daquiADoisDias = Date.today().addDays(2);
        leadComTestDrive('Teste Agenda - Marta Silva', daquiADoisDias);

        confirmaQueEsta(
            agenda(),
            AgendaComercial.tituloDoDia(daquiADoisDias),
            'Test drive: Teste Agenda - Marta Silva'
        );
    }

    @IsTest
    static void umTestDriveQuePassouSemSeguimentoFicaAtrasado() {
        leadComTestDrive('Teste Agenda - Rui Costa', Date.today().addDays(-3));

        confirmaQueEsta(agenda(), 'Atrasado', 'Test drive: Teste Agenda - Rui Costa');
    }

    @IsTest
    static void oCpcvPrevistoEAEntregaDoNegocio() {
        Date fecho = Date.today().addDays(5);
        Date entrega = Date.today().addDays(10);
        negocio(empresa(), 'Teste Agenda - 4 Sprinter', fecho, entrega);

        Map<String, Set<String>> agenda = agenda();
        confirmaQueEsta(agenda, AgendaComercial.tituloDoDia(fecho), 'CPCV previsto: Teste Agenda - 4 Sprinter');
        confirmaQueEsta(agenda, AgendaComercial.tituloDoDia(entrega), 'Entrega: Teste Agenda - 4 Sprinter');
    }

    @IsTest
    static void soEntraOQueEDoComercialENosProximos14Dias() {
        Account conta = empresa();
        negocio(conta, 'Teste Agenda - daqui a um mes', Date.today().addDays(30), null);
        Opportunity deOutro = negocio(conta, 'Teste Agenda - de outro comercial', Date.today().addDays(3), null);
        update new Opportunity(
            Id = deOutro.Id,
            OwnerId = [
                SELECT Id
                FROM User
                WHERE IsActive = TRUE AND UserType = 'Standard' AND Id != :UserInfo.getUserId()
                LIMIT 1
            ]
            .Id
        );

        Map<String, Set<String>> agenda = agenda();
        confirmaQueNaoEsta(agenda, 'CPCV previsto: Teste Agenda - daqui a um mes');
        confirmaQueNaoEsta(agenda, 'CPCV previsto: Teste Agenda - de outro comercial');
    }

    @IsTest
    static void umaPropostaApresentadaAExpirarEUmaEncomendaAChegar() {
        Account conta = empresa();
        Opportunity frota = negocio(conta, 'Teste Agenda - frota com proposta', Date.today().addDays(40), null);
        Quote proposta = new Quote(
            Name = 'Teste Agenda - proposta',
            OpportunityId = frota.Id,
            Pricebook2Id = Test.getStandardPricebookId(),
            Modalidade__c = 'Pronto pagamento',
            ExpirationDate = Date.today().addDays(4)
        );
        insert proposta;
        update new Quote(Id = proposta.Id, Status = 'Presented');
        insert new Order(
            AccountId = conta.Id,
            OpportunityId = frota.Id,
            Pricebook2Id = Test.getStandardPricebookId(),
            EffectiveDate = Date.today(),
            Status = 'Encomendada',
            DataPrevistaDeChegada__c = Date.today().addDays(6)
        );

        Map<String, Set<String>> agenda = agenda();
        confirmaQueEsta(
            agenda,
            AgendaComercial.tituloDoDia(Date.today().addDays(4)),
            'Proposta expira: Teste Agenda - proposta'
        );
        Boolean encomendaNaAgenda = false;
        for (String linha : agenda.get(AgendaComercial.tituloDoDia(Date.today().addDays(6)))) {
            encomendaNaAgenda = encomendaNaAgenda || linha.startsWith('Encomenda chega: ');
        }
        System.assert(encomendaNaAgenda, 'A encomenda a fabrica aparece no dia em que deve chegar: ' + agenda);
    }

    @IsTest
    static void umaPropostaDeUmNegocioPerdidoNaoEntra() {
        Opportunity frota = negocio(empresa(), 'Teste Agenda - frota perdida', Date.today().addDays(40), null);
        Quote proposta = new Quote(
            Name = 'Teste Agenda - proposta perdida',
            OpportunityId = frota.Id,
            Pricebook2Id = Test.getStandardPricebookId(),
            Modalidade__c = 'Pronto pagamento',
            ExpirationDate = Date.today().addDays(-2)
        );
        insert proposta;
        update new Quote(Id = proposta.Id, Status = 'Presented');
        // O cliente foi para outro lado: a proposta continua apresentada, mas ja nao ha nada a fazer.
        update new Opportunity(Id = frota.Id, StageName = 'Perdido', MotivoDePerda__c = 'Preco');

        confirmaQueNaoEsta(agenda(), 'Proposta expirou: Teste Agenda - proposta perdida');
    }

    @IsTest
    static void tarefasEReunioesSemRepetirOsTestDrives() {
        insert new Task(
            Subject = 'Teste Agenda - ligar ao cliente',
            ActivityDate = Date.today(),
            Status = 'Not Started'
        );
        Date amanha = Date.today().addDays(1);
        insert new List<Event>{
            new Event(Subject = 'Teste Agenda - reunião de frota', ActivityDate = amanha, IsAllDayEvent = true),
            new Event(Subject = 'Test Drive', ActivityDate = amanha, IsAllDayEvent = true)
        };

        Map<String, Set<String>> agenda = agenda();
        confirmaQueEsta(agenda, AgendaComercial.tituloDoDia(Date.today()), 'Tarefa: Teste Agenda - ligar ao cliente');
        confirmaQueEsta(agenda, AgendaComercial.tituloDoDia(amanha), 'Evento: Teste Agenda - reunião de frota');
        confirmaQueNaoEsta(agenda, 'Evento: Test Drive');
    }

    @IsTest
    static void osContratosQueAcabamNosProximosSeisMesesFicamARenovar() {
        Account conta = empresa();
        insert new List<ServiceContract>{
            new ServiceContract(
                Name = 'Teste Agenda - manutenção a acabar',
                AccountId = conta.Id,
                StartDate = Date.today().addMonths(-32),
                EndDate = Date.today().addMonths(4)
            ),
            new ServiceContract(
                Name = 'Teste Agenda - manutenção longa',
                AccountId = conta.Id,
                StartDate = Date.today().addMonths(-2),
                EndDate = Date.today().addMonths(10)
            )
        };
        Contract renting = new Contract(
            Name = 'Teste Agenda - renting a acabar',
            AccountId = conta.Id,
            StartDate = Date.today().addMonths(-33),
            ContractTerm = 36,
            Status = 'Draft'
        );
        insert renting;
        update new Contract(Id = renting.Id, Status = 'Activated');

        Map<String, Set<String>> agenda = agenda();
        confirmaQueEsta(agenda, 'A renovar', 'Plano de manutenção termina: Teste Agenda - manutenção a acabar');
        confirmaQueEsta(agenda, 'A renovar', 'Contrato termina: Teste Agenda - renting a acabar');
        confirmaQueNaoEsta(agenda, 'Plano de manutenção termina: Teste Agenda - manutenção longa');
    }

    @IsTest
    static void umaAgendaSemNadaNaoTemGrupos() {
        System.assertEquals(0, AgendaComercial.grupos().size(), 'Sem datas, a agenda fica vazia');
    }
}
