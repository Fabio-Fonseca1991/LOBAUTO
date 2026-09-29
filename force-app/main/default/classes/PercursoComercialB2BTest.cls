/**
 * Prova que o comercial B2B consegue mesmo levar um negocio de frota do
 * principio ao fim.
 *
 * O teste corre como o comercial e nao como administrador. E a unica forma de
 * apanhar falta de permissoes: o administrador ve tudo, por isso um percurso
 * que passa com o administrador nao prova nada sobre o comercial.
 *
 * Usa os dados reais da org porque o percurso depende do catalogo, dos tipos
 * de registo e das viaturas que estao em stock. Nada fica gravado: a Salesforce
 * desfaz tudo no fim de cada teste.
 */
// "with sharing" e essencial: sem isso o teste corria em modo de sistema e via
// tudo, mesmo os registos que as regras de partilha escondem do comercial.
@IsTest(SeeAllData=true)
private with sharing class PercursoComercialB2BTest {
    private static User comercialB2B() {
        return [
            SELECT Id
            FROM User
            WHERE Profile.Name = 'Comercial B2B Lobauto' AND IsActive = TRUE
            LIMIT 1
        ];
    }

    private static Id tipoDeLeadDeEmpresa() {
        return [SELECT Id FROM RecordType WHERE SobjectType = 'Lead' AND DeveloperName = 'Empresa_B2B' LIMIT 1].Id;
    }

    /** Uma empresa cliente com NIF e morada de facturacao, que o CPCV exige. A conta de stock nao serve. */
    private static Account contaDeEmpresa() {
        Account conta = [
            SELECT Id, Name, NIF__c, BillingStreet, BillingCity
            FROM Account
            WHERE RecordType.DeveloperName = 'Business_Account' AND Name != 'Lobauto — Stock'
            LIMIT 1
        ];
        if (String.isBlank(conta.NIF__c)) {
            conta.NIF__c = '5' + String.valueOf(Math.abs(Crypto.getRandomInteger())).right(8);
        }
        if (String.isBlank(conta.BillingStreet)) {
            conta.BillingStreet = 'Zona Industrial de Teste, Lote 1';
        }
        if (String.isBlank(conta.BillingCity)) {
            conta.BillingCity = 'Braga';
        }
        update conta;
        return conta;
    }

    /** O que o CPCV obriga a ter preenchido antes de o negocio chegar a essa fase. */
    private static Opportunity prontoParaCpcv(Id negocio, Date dataDoCpcv, Date dataDeEntrega) {
        return new Opportunity(
            Id = negocio,
            StageName = 'CPCV',
            DataCPCV__c = dataDoCpcv,
            DataPrevistaDeEntrega__c = dataDeEntrega,
            ValorDoSinal__c = 20000,
            ModalidadeDeFinanciamento__c = 'Pronto pagamento'
        );
    }

    /** Um modelo que esteja ao mesmo tempo no catalogo e com viaturas em stock. */
    private static PricebookEntry modeloComStock(Id catalogoId) {
        Set<Id> comStock = new Set<Id>();
        for (Asset viatura : [SELECT Product2Id FROM Asset WHERE EstadoDeStock__c = 'Em Stock']) {
            comStock.add(viatura.Product2Id);
        }
        for (PricebookEntry entrada : [
            SELECT Id, UnitPrice, Product2Id
            FROM PricebookEntry
            WHERE Pricebook2Id = :catalogoId AND IsActive = TRUE AND Product2Id IN :comStock
        ]) {
            Integer quantas = [
                SELECT COUNT()
                FROM Asset
                WHERE Product2Id = :entrada.Product2Id AND EstadoDeStock__c = 'Em Stock'
            ];
            if (quantas >= 2) {
                return entrada;
            }
        }
        return null;
    }

    @IsTest
    static void veAsContasDeEmpresaEAsPessoasDelas() {
        System.runAs(comercialB2B()) {
            List<Account> contas = [
                SELECT Id, (SELECT Id FROM Contacts)
                FROM Account
                WHERE RecordType.DeveloperName = 'Business_Account'
            ];
            System.assert(!contas.isEmpty(), 'O comercial B2B tem de ver as contas de empresa');

            Integer pessoas = 0;
            for (Account conta : contas) {
                pessoas += conta.Contacts.size();
            }
            System.assert(pessoas > 0, 'Tem de ver os contactos das contas de empresa');

            Integer viaturas = [SELECT COUNT() FROM Asset WHERE EstadoDeStock__c = 'Em Stock'];
            System.assert(viaturas > 0, 'Tem de ver o stock para escolher a viatura de cada linha');
        }
    }

    @IsTest
    static void naoVeOsNegociosDeParticulares() {
        System.runAs(comercialB2B()) {
            // Dos outros, nada. Os registos que ele proprio criou continuam a ser
            // dele, por isso ficam de fora da conta: a partilha nunca tira a
            // ninguem aquilo de que e dono.
            Integer particulares = [
                SELECT COUNT()
                FROM Opportunity
                WHERE RecordType.DeveloperName = 'Venda_B2C' AND OwnerId != :UserInfo.getUserId()
            ];
            System.assertEquals(0, particulares, 'O funil de particulares dos outros nao lhe diz respeito');
        }
    }

    @IsTest
    static void levaUmNegocioDeFrotaAteGanho() {
        System.runAs(comercialB2B()) {
            Account conta = contaDeEmpresa();

            Id negocioId = converterUmaLead(conta, 'Teste de permissoes - frota ganha');
            Opportunity negocio = [
                SELECT Id, Pricebook2Id, RecordType.DeveloperName
                FROM Opportunity
                WHERE Id = :negocioId
            ];
            System.assertEquals(
                'Frota_B2B',
                negocio.RecordType.DeveloperName,
                'A lead de empresa tem de cair no funil de frota'
            );

            PricebookEntry entrada = modeloComStock(negocio.Pricebook2Id);
            System.assertNotEquals(null, entrada, 'Faltam viaturas em stock de um modelo do catalogo B2B');
            List<Asset> viaturas = [
                SELECT Id
                FROM Asset
                WHERE Product2Id = :entrada.Product2Id AND EstadoDeStock__c = 'Em Stock'
                LIMIT 2
            ];

            List<OpportunityLineItem> linhas = new List<OpportunityLineItem>();
            for (Asset viatura : viaturas) {
                linhas.add(
                    new OpportunityLineItem(
                        OpportunityId = negocioId,
                        PricebookEntryId = entrada.Id,
                        Quantity = 1,
                        UnitPrice = entrada.UnitPrice,
                        Viatura__c = viatura.Id
                    )
                );
            }
            insert linhas;

            // Em proposta as viaturas ficam reservadas para este negocio.
            update new Opportunity(Id = negocioId, StageName = 'Proposta / Cotação', DescontoDeVolume__c = 3);
            Integer reservadas = [
                SELECT COUNT()
                FROM Asset
                WHERE Id IN :viaturas AND EstadoDeStock__c = 'Reservado'
            ];
            System.assertEquals(viaturas.size(), reservadas, 'Em proposta o stock tem de ficar reservado');

            Date dataDoCpcv = Date.today();
            update prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));

            // O contrato de manutencao e criado pelo proprio comercial.
            ServiceContract contrato = new ServiceContract(
                Name = 'Teste de permissoes - manutencao',
                AccountId = conta.Id,
                StartDate = dataDoCpcv.addDays(45),
                Term = 48,
                Pricebook2Id = negocio.Pricebook2Id
            );
            insert contrato;

            update new Opportunity(Id = negocioId, ContratoDeServico__c = contrato.Id, StageName = 'Ganho');

            Opportunity ganho = [SELECT StageName, CloseDate FROM Opportunity WHERE Id = :negocioId];
            System.assertEquals('Ganho', ganho.StageName, 'O comercial tem de conseguir fechar o negocio');
            System.assertEquals(dataDoCpcv, ganho.CloseDate, 'A data de fecho e a da assinatura do CPCV');

            for (Asset vendida : [
                SELECT EstadoDeStock__c, AccountId, PurchaseDate, ContratoFrota__c
                FROM Asset
                WHERE Id IN :viaturas
            ]) {
                System.assertEquals('Vendido', vendida.EstadoDeStock__c, 'A viatura tem de ficar vendida');
                System.assertEquals(conta.Id, vendida.AccountId, 'A viatura passa para o cliente');
                System.assertEquals(dataDoCpcv, vendida.PurchaseDate, 'A data de compra e a do CPCV');
                System.assertEquals(contrato.Id, vendida.ContratoFrota__c, 'A viatura entra no contrato');
            }

            Integer linhasDoContrato = [
                SELECT COUNT()
                FROM ContractLineItem
                WHERE ServiceContractId = :contrato.Id
            ];
            System.assertEquals(viaturas.size(), linhasDoContrato, 'Cada viatura gera uma linha de contrato');
        }
    }

    @IsTest
    static void naoFechaComDescontoPorAprovar() {
        System.runAs(comercialB2B()) {
            Account conta = contaDeEmpresa();
            Id negocioId = converterUmaLead(conta, 'Teste de permissoes - desconto alto');
            Opportunity negocio = [SELECT Id, Pricebook2Id FROM Opportunity WHERE Id = :negocioId];

            PricebookEntry entrada = modeloComStock(negocio.Pricebook2Id);
            Asset viatura = [
                SELECT Id
                FROM Asset
                WHERE Product2Id = :entrada.Product2Id AND EstadoDeStock__c = 'Em Stock'
                LIMIT 1
            ];
            insert new OpportunityLineItem(
                OpportunityId = negocioId,
                PricebookEntryId = entrada.Id,
                Quantity = 1,
                UnitPrice = entrada.UnitPrice,
                Viatura__c = viatura.Id
            );

            Date dataDoCpcv = Date.today();
            Opportunity cpcv = prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));
            cpcv.DescontoDeVolume__c = 7;
            update cpcv;

            ServiceContract contrato = new ServiceContract(
                Name = 'Teste de permissoes - contrato',
                AccountId = conta.Id,
                StartDate = dataDoCpcv.addDays(45),
                Term = 48,
                Pricebook2Id = negocio.Pricebook2Id
            );
            insert contrato;

            Boolean recusado = false;
            try {
                update new Opportunity(Id = negocioId, ContratoDeServico__c = contrato.Id, StageName = 'Ganho');
            } catch (DmlException erro) {
                recusado = true;
            }
            System.assert(recusado, 'Sete por cento de desconto nao pode fechar sem aprovacao');
        }
    }

    @IsTest
    static void naoGravaLeadDeEmpresaSemEmpresa() {
        System.runAs(comercialB2B()) {
            Lead semEmpresa = new Lead(
                RecordTypeId = tipoDeLeadDeEmpresa(),
                LastName = 'Teste',
                FirstName = 'Sem Empresa',
                LeadSource = 'Partner Referral'
            );
            // Sem isto, um aviso de duplicado podia recusar a lead e o teste
            // passava pela razao errada. Assim so a regra da empresa pode falhar.
            Database.DMLOptions semDuplicados = new Database.DMLOptions();
            semDuplicados.DuplicateRuleHeader.AllowSave = true;
            semDuplicados.OptAllOrNone = false;

            Database.SaveResult gravou = Database.insert(semEmpresa, semDuplicados);

            System.assert(!gravou.isSuccess(), 'Uma lead de empresa sem empresa converte-se num particular');
            System.assert(
                gravou.getErrors()[0].getMessage().startsWith('Indique o nome da empresa'),
                'Tem de ser a regra da empresa a recusar: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void veORelatorioDeLeadsDeFrota() {
        System.runAs(comercialB2B()) {
            Integer relatorios = [SELECT COUNT() FROM Report WHERE DeveloperName = 'Leads_de_Frota_por_Estado'];
            System.assertEquals(1, relatorios, 'O comercial B2B tem de conseguir abrir o relatorio das leads de frota');
        }
    }

    @IsTest
    static void levaAPesquisaParaAContaEASugestaoParaONegocio() {
        System.runAs(comercialB2B()) {
            Account conta = contaDeEmpresa();
            Lead lead = novaLeadDeEmpresa(conta, 'Operador logistico com 200 carrinhas.', '10 x Vito 114 CDI.');

            Id negocioId = converter(lead, conta, 'Teste - pesquisa e sugestao').getOpportunityId();

            Account contaConvertida = [SELECT PesquisaDaEmpresa__c FROM Account WHERE Id = :conta.Id];
            Opportunity negocio = [SELECT SugestaoDeFrota__c FROM Opportunity WHERE Id = :negocioId];
            System.assertEquals(
                'Operador logistico com 200 carrinhas.',
                contaConvertida.PesquisaDaEmpresa__c,
                'A pesquisa da lead tem de passar para a conta da empresa'
            );
            System.assertEquals(
                '10 x Vito 114 CDI.',
                negocio.SugestaoDeFrota__c,
                'A sugestao de frota da lead tem de passar para o negocio'
            );
        }
    }

    @IsTest
    static void umaLeadSemPesquisaNaoApagaAPesquisaDaConta() {
        // A pesquisa que a conta ja tem veio de uma conversao anterior. O
        // comercial so a pode ler, por isso e o administrador que a prepara.
        Account conta = contaDeEmpresa();
        update new Account(Id = conta.Id, PesquisaDaEmpresa__c = 'Pesquisa de uma lead anterior.');

        System.runAs(comercialB2B()) {
            Lead lead = novaLeadDeEmpresa(conta, null, null);
            converter(lead, conta, 'Teste - lead sem pesquisa');
        }

        Account contaConvertida = [SELECT PesquisaDaEmpresa__c FROM Account WHERE Id = :conta.Id];
        System.assertEquals(
            'Pesquisa de uma lead anterior.',
            contaConvertida.PesquisaDaEmpresa__c,
            'Uma lead sem pesquisa nao pode apagar a pesquisa que a conta ja tem'
        );
    }

    @IsTest
    static void levaAPesquisaParaAContaMesmoSemNegocio() {
        System.runAs(comercialB2B()) {
            Account conta = contaDeEmpresa();
            Lead lead = novaLeadDeEmpresa(conta, 'Empresa de distribuicao alimentar.', null);

            // Sem nome de negocio a conversao nao cria negocio.
            converter(lead, conta, null);

            Account contaConvertida = [SELECT PesquisaDaEmpresa__c FROM Account WHERE Id = :conta.Id];
            System.assertEquals(
                'Empresa de distribuicao alimentar.',
                contaConvertida.PesquisaDaEmpresa__c,
                'A pesquisa tem de chegar a conta mesmo quando a conversao nao cria negocio'
            );
        }
    }

    @IsTest
    static void pedeAAprovacaoDoDescontoAoEntrarNaProposta() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - desconto na proposta');

            update new Opportunity(Id = negocioId, StageName = 'Proposta / Cotação', DescontoDeVolume__c = 7);

            System.assertEquals(
                'Pendente',
                [SELECT EstadoDaAprovacao__c FROM Opportunity WHERE Id = :negocioId].EstadoDaAprovacao__c,
                'Numa frota, um desconto acima de 5% vai para aprovacao logo na proposta'
            );
        }
    }

    @IsTest
    static void naoApresentaACotacaoComDescontoPorAprovar() {
        Id negocioId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao por aprovar');
            update new Opportunity(Id = negocioId, DescontoDeVolume__c = 7);
        }
        // A direccao comercial recusou o desconto. Recusado, o negocio nao fica
        // bloqueado (so fica enquanto a aprovacao corre), mas tambem nao esta
        // aprovado. E o administrador que o regista, como faria o processo.
        update new Opportunity(Id = negocioId, EstadoDaAprovacao__c = 'Rejeitada');

        System.runAs(comercialB2B()) {
            Quote cotacao = novaCotacao(negocioId);

            Database.SaveResult gravou = Database.update(new Quote(Id = cotacao.Id, Status = 'Presented'), false);

            System.assert(!gravou.isSuccess(), 'Uma cotacao com desconto por aprovar nao pode ser apresentada');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('aprovação'),
                'A mensagem tem de falar da aprovacao: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void apresentarACotacaoMandaGerarOPdf() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao apresentada');
            Quote cotacao = novaCotacao(negocioId);

            // O PDF e gerado numa tarefa em segundo plano, que num teste nao
            // chega a desenhar o PDF. O que se prova aqui e que so a passagem a
            // Apresentada manda gera-lo.
            Test.startTest();
            update new Quote(Id = cotacao.Id, Status = 'Needs Review');
            Integer tarefasPorRever = Limits.getQueueableJobs();
            update new Quote(Id = cotacao.Id, Status = 'Presented');
            Integer tarefasApresentada = Limits.getQueueableJobs();
            Test.stopTest();

            System.assertEquals(0, tarefasPorRever, 'Por Rever ja nao gera o PDF: o desconto pode nao estar aprovado');
            System.assertEquals(1, tarefasApresentada, 'Ao ficar Apresentada, a cotacao manda gerar o PDF da proposta');
        }
    }

    @IsTest
    static void aceitarUmaCotacaoFinanciadaExigeAAprovacaoDoBanco() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - leasing sem banco');
            update new Opportunity(Id = negocioId, ModalidadeDeFinanciamento__c = 'Leasing');
            Quote cotacao = novaCotacao(negocioId);

            Database.SaveResult gravou = Database.update(new Quote(Id = cotacao.Id, Status = 'Accepted'), false);

            System.assert(!gravou.isSuccess(), 'Num negocio financiado, aceitar exige a aprovacao do banco');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('banco'),
                'A mensagem tem de falar do banco: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void aceitarComAprovacaoDoBancoAprovaOFinanciamento() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - leasing com banco');
            update new Opportunity(Id = negocioId, ModalidadeDeFinanciamento__c = 'Leasing');
            Quote cotacao = novaCotacao(negocioId);

            update new Quote(Id = cotacao.Id, AprovacaoDoBancoRecebida__c = true, Status = 'Accepted');

            System.assert(
                [SELECT FinanciamentoAprovado__c FROM Opportunity WHERE Id = :negocioId].FinanciamentoAprovado__c,
                'Aceitar a cotacao com a aprovacao do banco aprova o financiamento do negocio'
            );
        }
    }

    @IsTest
    static void umaFrotaFinanciadaNaoChegaAoCpcvSemFinanciamentoAprovado() {
        System.runAs(comercialB2B()) {
            Account conta = contaDeEmpresa();
            Id negocioId = converterUmaLead(conta, 'Teste - CPCV sem banco');
            Opportunity negocio = [SELECT Id, Pricebook2Id FROM Opportunity WHERE Id = :negocioId];
            PricebookEntry entrada = modeloComStock(negocio.Pricebook2Id);
            Asset viatura = [
                SELECT Id
                FROM Asset
                WHERE Product2Id = :entrada.Product2Id AND EstadoDeStock__c = 'Em Stock'
                LIMIT 1
            ];
            insert new OpportunityLineItem(
                OpportunityId = negocioId,
                PricebookEntryId = entrada.Id,
                Quantity = 1,
                UnitPrice = entrada.UnitPrice,
                Viatura__c = viatura.Id
            );
            update new Opportunity(Id = negocioId, ModalidadeDeFinanciamento__c = 'Leasing');

            System.assert(
                [SELECT FaltaParaCPCV__c FROM Opportunity WHERE Id = :negocioId].FaltaParaCPCV__c.contains('banco'),
                'O campo Falta para o CPCV tem de dizer que falta a aprovacao do banco'
            );

            Date dataDoCpcv = Date.today();
            Opportunity cpcv = prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));
            cpcv.ModalidadeDeFinanciamento__c = 'Leasing';
            Database.SaveResult gravou = Database.update(cpcv, false);

            System.assert(!gravou.isSuccess(), 'Um negocio de frota financiado nao chega ao CPCV sem o banco aprovar');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('financiamento'),
                'A mensagem tem de falar do financiamento: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void naoCriaCotacaoAntesDaProposta() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao cedo demais');

            Database.SaveResult gravou = Database.insert(
                new Quote(Name = 'Teste - cotacao cedo demais', OpportunityId = negocioId),
                false
            );

            System.assert(!gravou.isSuccess(), 'Antes da proposta ainda nao ha nada para cotar');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('Proposta / Cotação'),
                'A mensagem tem de dizer em que etapa se cria a cotacao: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void naoApresentaUmaCotacaoDiferenteDoNegocio() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao desactualizada');
            Opportunity negocio = [SELECT Pricebook2Id FROM Opportunity WHERE Id = :negocioId];
            PricebookEntry entrada = modeloComStock(negocio.Pricebook2Id);
            insert new OpportunityLineItem(
                OpportunityId = negocioId,
                PricebookEntryId = entrada.Id,
                Quantity = 1,
                UnitPrice = entrada.UnitPrice
            );
            // Criada por Apex, a cotacao nao copia as linhas (so o botao Nova
            // Cotacao as copia): o total dela fica a zero e o do negocio nao.
            Quote cotacao = novaCotacao(negocioId);

            Database.SaveResult gravou = Database.update(new Quote(Id = cotacao.Id, Status = 'Presented'), false);

            System.assert(!gravou.isSuccess(), 'O cliente nao pode receber um valor diferente do do negocio');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('valor do negócio'),
                'A mensagem tem de falar do valor do negocio: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void umaCotacaoNovaFicaValidaTrintaDias() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - validade da cotacao');
            Quote cotacao = novaCotacao(negocioId);

            System.assertEquals(
                Date.today().addDays(30),
                [SELECT ExpirationDate FROM Quote WHERE Id = :cotacao.Id].ExpirationDate,
                'O PDF promete uma data de validade, por isso a cotacao nasce valida por 30 dias'
            );
        }
    }

    @IsTest
    static void subirOValorDepoisDoBancoDesligaOFinanciamento() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - valor sobe depois do banco');
            update new Opportunity(Id = negocioId, ModalidadeDeFinanciamento__c = 'Leasing', Amount = 0);
            Quote cotacao = novaCotacao(negocioId);
            update new Quote(Id = cotacao.Id, AprovacaoDoBancoRecebida__c = true, Status = 'Accepted');

            update new Opportunity(Id = negocioId, Amount = 50000);

            System.assert(
                ![SELECT FinanciamentoAprovado__c FROM Opportunity WHERE Id = :negocioId].FinanciamentoAprovado__c,
                'O banco aprovou o valor antigo: um valor mais alto precisa de nova aprovacao'
            );
        }
    }

    /**
     * Uma cotacao nova do negocio, no catalogo do negocio. O negocio passa
     * primeiro a Proposta / Cotacao, a unica etapa (com a Negociacao) em que
     * se pode criar uma cotacao.
     */
    private static Quote novaCotacao(Id negocioId) {
        update new Opportunity(Id = negocioId, StageName = 'Proposta / Cotação');
        Opportunity negocio = [SELECT Pricebook2Id FROM Opportunity WHERE Id = :negocioId];
        Quote cotacao = new Quote(
            Name = 'Teste - cotacao',
            OpportunityId = negocioId,
            Pricebook2Id = negocio.Pricebook2Id
        );
        insert cotacao;
        return cotacao;
    }

    /** A lead de empresa, convertida para uma conta que ja existe. */
    private static Id converterUmaLead(Account conta, String nomeDoNegocio) {
        Lead lead = novaLeadDeEmpresa(conta, null, null);
        return converter(lead, conta, nomeDoNegocio).getOpportunityId();
    }

    /** Uma lead de empresa gravada pelo comercial, com a pesquisa e a sugestao que os botoes teriam guardado. */
    private static Lead novaLeadDeEmpresa(Account conta, String pesquisa, String sugestao) {
        Lead lead = new Lead(
            RecordTypeId = tipoDeLeadDeEmpresa(),
            LastName = 'Teste',
            FirstName = 'Permissoes',
            Company = conta.Name,
            Email = 'teste.permissoes.' + Math.abs(Crypto.getRandomInteger()) + '@exemplo-lobauto.pt',
            LeadSource = 'Partner Referral'
        );
        // So se mexe nestes campos quando o teste lhes da valor. Assim os testes
        // que nao precisam deles tambem nao dependem da permissao de os editar.
        if (pesquisa != null) {
            lead.PesquisaDaEmpresa__c = pesquisa;
        }
        if (sugestao != null) {
            lead.SugestaoDeFrota__c = sugestao;
        }
        // A regra de duplicados avisa que a empresa ja existe, e bem. O comercial
        // carregaria em gravar mesmo assim; aqui faz-se o equivalente.
        Database.DMLOptions semDuplicados = new Database.DMLOptions();
        semDuplicados.DuplicateRuleHeader.AllowSave = true;
        // Com DMLOptions o insert nao rebenta sozinho: falha em silencio. Sem
        // esta verificacao o erro so aparecia depois, na conversao, disfarcado.
        Database.SaveResult gravou = Database.insert(lead, semDuplicados);
        System.assert(gravou.isSuccess(), 'O comercial nao conseguiu criar a lead: ' + gravou.getErrors());
        return lead;
    }

    /** Converte a lead para a conta. Sem nome de negocio, a conversao nao cria negocio. */
    private static Database.LeadConvertResult converter(Lead lead, Account conta, String nomeDoNegocio) {
        Database.LeadConvert conversao = new Database.LeadConvert();
        conversao.setLeadId(lead.Id);
        conversao.setConvertedStatus([SELECT ApiName FROM LeadStatus WHERE IsConverted = TRUE LIMIT 1].ApiName);
        conversao.setAccountId(conta.Id);
        if (nomeDoNegocio == null) {
            conversao.setDoNotCreateOpportunity(true);
        } else {
            conversao.setOpportunityName(nomeDoNegocio);
        }
        return Database.convertLead(conversao);
    }
}
