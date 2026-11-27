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

    /**
     * Uma empresa cliente com NIF e morada de facturacao, que o CPCV exige. A conta de stock nao serve, nem a do
     * fornecedor (Type = Other): nao sao clientes.
     */
    private static Account contaDeEmpresa() {
        Account conta = [
            SELECT Id, Name, NIF__c, BillingStreet, BillingCity
            FROM Account
            WHERE RecordType.DeveloperName = 'Business_Account' AND Name != 'Lobauto — Stock' AND Type != 'Other'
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
            ValorDoSinal__c = 20000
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

            // A proposta faz-se na cotacao, aqui com o plano de manutencao. Quando
            // o cliente a aceita, o negocio recebe uma linha por viatura.
            PricebookEntry modelo = modeloComStock(negocio.Pricebook2Id);
            System.assertNotEquals(null, modelo, 'Faltam viaturas em stock de um modelo do catalogo B2B');
            PricebookEntry plano = planoDoCatalogo(negocio.Pricebook2Id);
            propostaAceiteComPlano(negocioId, modelo, plano, 2);

            // Na negociacao escolhe-se a viatura concreta de cada linha, que fica reservada.
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            List<Id> viaturas = escolherViaturas(negocioId, modelo.Product2Id, 2);
            Integer reservadas = [
                SELECT COUNT()
                FROM Asset
                WHERE Id IN :viaturas AND EstadoDeStock__c = 'Reservado'
            ];
            System.assertEquals(2, reservadas, 'A viatura escolhida em cada linha fica reservada');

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

            for (ContractLineItem linha : [
                SELECT Product2Id, UnitPrice
                FROM ContractLineItem
                WHERE ServiceContractId = :contrato.Id
            ]) {
                System.assertEquals(
                    plano.Product2Id,
                    linha.Product2Id,
                    'O contrato cobre a viatura com o plano vendido'
                );
                System.assertEquals(plano.UnitPrice, linha.UnitPrice, 'Ao preco do plano, nao ao da viatura');
            }
            System.assertEquals(
                viaturas.size(),
                [SELECT COUNT() FROM ContractLineItem WHERE ServiceContractId = :contrato.Id],
                'Cada viatura gera uma linha no contrato escolhido'
            );
        }
    }

    @IsTest
    static void aceitarPoeEmCadaLinhaUmaViaturaEmStock() {
        PricebookEntry modelo;
        Date fabricoMaisRecente;
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - escolher viaturas');
            modelo = modeloComStock(catalogoDoNegocio(negocioId));

            propostaAceite(negocioId, modelo, 2);

            for (OpportunityLineItem linha : [
                SELECT Viatura__c, Viatura__r.Product2Id, Viatura__r.EstadoDeStock__c, Viatura__r.DataDeFabrico__c
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId
            ]) {
                System.assertNotEquals(null, linha.Viatura__c, 'Ao aceitar, cada linha fica com uma viatura');
                System.assertEquals(modelo.Product2Id, linha.Viatura__r.Product2Id, 'Uma viatura do modelo da linha');
                System.assertEquals(
                    'Reservado',
                    linha.Viatura__r.EstadoDeStock__c,
                    'A viatura escolhida fica reservada'
                );
                Date fabrico = linha.Viatura__r.DataDeFabrico__c;
                if (fabrico != null && (fabricoMaisRecente == null || fabrico > fabricoMaisRecente)) {
                    fabricoMaisRecente = fabrico;
                }
            }
        }

        // Confere-se como administrador, que ve as viaturas prometidas em todos os negocios.
        Id modeloId = modelo.Product2Id;
        System.assertEquals(
            0,
            [
                SELECT COUNT()
                FROM Asset
                WHERE
                    Product2Id = :modeloId
                    AND EstadoDeStock__c = 'Em Stock'
                    AND DataDeFabrico__c < :fabricoMaisRecente
                    AND Id NOT IN (
                        SELECT Viatura__c
                        FROM OpportunityLineItem
                        WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL
                    )
            ],
            'O stock mais antigo sai primeiro: nao fica livre nenhuma viatura fabricada antes das escolhidas'
        );
    }

    @IsTest
    static void escolherViaturasPreencheAsLinhasVazias() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - linhas vazias');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 2);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            // O comercial tira as viaturas das linhas, por exemplo para trocar de cor.
            tirarAViaturaDeUmaLinha(negocioId);
            tirarAViaturaDeUmaLinha(negocioId);

            String mensagem = EscolherViaturas.escolher(new List<Id>{ negocioId })[0].mensagem;

            System.assertEquals(
                0,
                [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :negocioId AND Viatura__c = NULL],
                'O botao volta a por uma viatura em stock em cada linha vazia'
            );
            System.assert(mensagem.contains('2 viaturas'), 'A mensagem diz quantas ficaram escolhidas: ' + mensagem);
        }
    }

    @IsTest
    static void escolherViaturasDizOQueNaoHaEmStock() {
        // O stock livre conta-se como administrador, que ve os negocios todos.
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        PricebookEntry modelo = modeloComStock(catalogo);
        Integer livres = viaturasLivres(modelo.Product2Id);

        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - viaturas em falta');
            propostaAceite(negocioId, modelo, livres + 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            // A linha da viatura encomendada fica vazia: ja nao ha stock livre para ela.
            for (OpportunityLineItem linha : [
                SELECT Id
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId AND Viatura__r.EstadoDeStock__c = 'Em Trânsito'
            ]) {
                update new OpportunityLineItem(Id = linha.Id, Viatura__c = null);
            }

            String mensagem = EscolherViaturas.escolher(new List<Id>{ negocioId })[0].mensagem;

            System.assertEquals(
                1,
                [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :negocioId AND Viatura__c = NULL],
                'Fica por preencher so a linha para a qual nao ha stock'
            );
            System.assert(mensagem.contains('Sem stock para: 1 de'), 'A mensagem diz o que falta: ' + mensagem);
        }
    }

    @IsTest
    static void ganharUmaFrotaComPlanoCriaOContratoAoPrecoDoPlano() {
        Id contratoId;
        Id planoId;
        List<Id> viaturas;
        System.runAs(comercialB2B()) {
            Account conta = contaDeEmpresa();
            Id negocioId = converterUmaLead(conta, 'Teste - contrato automatico');
            Id catalogo = catalogoDoNegocio(negocioId);
            PricebookEntry modelo = modeloComStock(catalogo);
            PricebookEntry plano = planoDoCatalogo(catalogo);
            propostaAceiteComPlano(negocioId, modelo, plano, 2);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            viaturas = escolherViaturas(negocioId, modelo.Product2Id, 2);
            Date dataDoCpcv = Date.today();
            update prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));

            // Sem escolher contrato nenhum: o negocio ganha-se na mesma.
            update new Opportunity(Id = negocioId, StageName = 'Ganho');

            contratoId = [SELECT ContratoDeServico__c FROM Opportunity WHERE Id = :negocioId].ContratoDeServico__c;
            System.assertNotEquals(null, contratoId, 'Com um plano vendido, a frota fica com um contrato de servico');
            ServiceContract contrato = [
                SELECT AccountId, StartDate, Term, TipoDeFrota__c, GrandTotal
                FROM ServiceContract
                WHERE Id = :contratoId
            ];
            planoId = plano.Product2Id;
            Decimal duracaoDoPlano = [SELECT DuracaoDoPlanoMeses__c FROM Product2 WHERE Id = :planoId]
            .DuracaoDoPlanoMeses__c;
            System.assertEquals(conta.Id, contrato.AccountId, 'O contrato e do cliente');
            System.assertEquals(dataDoCpcv.addDays(45), contrato.StartDate, 'O contrato comeca na entrega');
            System.assertEquals(duracaoDoPlano, contrato.Term, 'O contrato dura o plano vendido');
            System.assertNotEquals(null, contrato.TipoDeFrota__c, 'O tipo de frota vem das viaturas');
            System.assertEquals(
                plano.UnitPrice * 2,
                contrato.GrandTotal,
                'O contrato vale o plano das duas viaturas, nao o preco delas'
            );
        }

        // As linhas e os entitlements conferem-se como administrador: lidas como o
        // comercial, a partilha do contrato trava a consulta das linhas.
        for (ContractLineItem linha : [
            SELECT Product2Id, AssetId
            FROM ContractLineItem
            WHERE ServiceContractId = :contratoId
        ]) {
            System.assertEquals(planoId, linha.Product2Id, 'Cada linha e o plano de uma viatura');
            System.assert(viaturas.contains(linha.AssetId), 'Cada linha cobre uma das viaturas vendidas');
        }
        System.assertEquals(
            2,
            [SELECT COUNT() FROM Entitlement WHERE ServiceContractId = :contratoId AND AssetId IN :viaturas],
            'Cada viatura coberta tem o seu entitlement, como nas vendas a particulares'
        );
    }

    @IsTest
    static void ganharUmaFrotaSemPlanoNaoCriaContrato() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - frota sem plano');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 1);
            Date dataDoCpcv = Date.today();
            update prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));

            update new Opportunity(Id = negocioId, StageName = 'Ganho');

            System.assertEquals(
                null,
                [SELECT ContratoDeServico__c FROM Opportunity WHERE Id = :negocioId].ContratoDeServico__c,
                'Sem plano de manutencao nao ha nada para a Lobauto manter: nao ha contrato'
            );
        }
    }

    @IsTest
    static void voltarDoCpcvApagaADataDoCpcv() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - voltar do CPCV');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 1);
            update prontoParaCpcv(negocioId, Date.today().addDays(-10), Date.today().addDays(45));

            // O cliente pede outra proposta: o negocio volta a Negociacao.
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            System.assertEquals(
                null,
                [SELECT DataCPCV__c FROM Opportunity WHERE Id = :negocioId].DataCPCV__c,
                'O CPCV anterior deixa de valer: o proximo e datado quando for assinado'
            );

            update prontoParaCpcv(negocioId, null, Date.today().addDays(45));
            System.assertEquals(
                Date.today(),
                [SELECT DataCPCV__c FROM Opportunity WHERE Id = :negocioId].DataCPCV__c,
                'Ao voltar ao CPCV, o contrato novo leva a data de hoje'
            );
        }
    }

    @IsTest
    static void soNegociaComUmaPropostaApresentada() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - negociar sem proposta');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);

            Database.SaveResult cedo = Database.update(
                new Opportunity(Id = negocioId, StageName = 'Negociação'),
                false
            );
            System.assert(!cedo.isSuccess(), 'Sem proposta apresentada ao cliente ainda nao ha nada para negociar');
            System.assert(
                cedo.getErrors()[0].getMessage().contains('Apresentada'),
                'A mensagem tem de dizer que falta apresentar a proposta: ' + cedo.getErrors()
            );

            update new Quote(Id = cotacao.Id, Status = 'Presented');
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            System.assertEquals(
                'Negociação',
                [SELECT StageName FROM Opportunity WHERE Id = :negocioId].StageName,
                'Com a proposta apresentada, o negocio passa a Negociacao'
            );
        }
    }

    @IsTest
    static void oNegocioMostraOEstadoDaPropostaMaisRecente() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - estado da proposta');
            Quote primeira = novaCotacao(negocioId);
            update new Quote(Id = primeira.Id, Status = 'Presented');
            System.assertEquals('Presented', estadoDaProposta(negocioId), 'O negocio mostra a proposta apresentada');

            // A cotacao nova recusa a primeira; o negocio mostra a nova, nao a recusada.
            novaCotacao(negocioId);
            System.assertEquals('Draft', estadoDaProposta(negocioId), 'O negocio mostra a proposta mais recente');
        }
    }

    @IsTest
    static void linhasDoMesmoModeloFicamNumaSo() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - linhas agrupadas');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = novaCotacao(negocioId);

            // O que o New Quote faz num negocio que ja tem uma linha por viatura:
            // copia nove linhas de uma viatura do mesmo modelo.
            List<QuoteLineItem> copiadas = new List<QuoteLineItem>();
            for (Integer i = 0; i < 9; i++) {
                copiadas.add(
                    new QuoteLineItem(
                        QuoteId = cotacao.Id,
                        PricebookEntryId = modelo.Id,
                        Quantity = 1,
                        UnitPrice = modelo.UnitPrice
                    )
                );
            }
            insert copiadas;
            // E a seguir o comercial junta mais uma viatura do mesmo modelo.
            linhaNaCotacao(cotacao.Id, modelo, 1);

            List<QuoteLineItem> linhas = [SELECT Quantity FROM QuoteLineItem WHERE QuoteId = :cotacao.Id];
            System.assertEquals(1, linhas.size(), 'Um modelo ao mesmo desconto fica numa so linha da proposta');
            System.assertEquals(10, linhas[0].Quantity, 'Com a soma das viaturas');
        }
    }

    @IsTest
    static void linhasComDescontosDiferentesFicamSeparadas() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - descontos diferentes');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = novaCotacao(negocioId);

            insert new List<QuoteLineItem>{
                new QuoteLineItem(
                    QuoteId = cotacao.Id,
                    PricebookEntryId = modelo.Id,
                    Quantity = 2,
                    UnitPrice = modelo.UnitPrice,
                    Discount = 2
                ),
                new QuoteLineItem(
                    QuoteId = cotacao.Id,
                    PricebookEntryId = modelo.Id,
                    Quantity = 3,
                    UnitPrice = modelo.UnitPrice,
                    Discount = 5
                )
            };

            System.assertEquals(
                2,
                [SELECT COUNT() FROM QuoteLineItem WHERE QuoteId = :cotacao.Id],
                'O mesmo modelo com descontos diferentes sao duas linhas da proposta'
            );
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
    static void umaCotacaoAcimaDosLimitesVaiADireccao() {
        Id negocioId;
        Id cotacaoId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - aprovacao da cotacao');
            Quote cotacao = novaCotacao(negocioId);
            cotacaoId = cotacao.Id;
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            update new Quote(Id = cotacao.Id, DescontoDeVolume__c = 7);

            Approval.ProcessSubmitRequest pedido = new Approval.ProcessSubmitRequest();
            pedido.setObjectId(cotacao.Id);
            Approval.process(pedido);

            System.assertEquals(
                'In Review',
                [SELECT Status FROM Quote WHERE Id = :cotacao.Id].Status,
                'Enviada para aprovacao, a cotacao fica Em Aprovacao'
            );
        }

        // A direccao comercial aprova. Aprovada, a proposta fica logo
        // Apresentada: o PDF e gerado e o negocio passa a valer a proposta.
        Approval.ProcessWorkitemRequest decisao = new Approval.ProcessWorkitemRequest();
        decisao.setWorkitemId(
            [SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId = :cotacaoId LIMIT 1].Id
        );
        decisao.setAction('Approve');
        Test.startTest();
        Approval.process(decisao);
        Integer tarefas = Limits.getQueueableJobs();
        Test.stopTest();

        Quote aprovada = [SELECT Status, TotalPrice FROM Quote WHERE Id = :cotacaoId];
        System.assertEquals('Presented', aprovada.Status, 'Aprovada pela direccao, a proposta fica logo Apresentada');
        System.assertEquals(1, tarefas, 'Ao ficar Apresentada, a cotacao manda gerar o PDF da proposta');
        System.assertEquals(
            aprovada.TotalPrice,
            [SELECT Amount FROM Opportunity WHERE Id = :negocioId].Amount,
            'O negocio passa a valer a proposta aprovada'
        );
    }

    @IsTest
    static void umaCotacaoSemAprovacaoPassaLogoAApresentada() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao sem aprovacao');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);

            // O Mark Status as Complete do percurso passa o Rascunho ao estado
            // seguinte, Em Aprovacao. Sem nada para aprovar, fica Apresentada.
            update new Quote(Id = cotacao.Id, Status = 'In Review');

            System.assertEquals(
                'Presented',
                [SELECT Status FROM Quote WHERE Id = :cotacao.Id].Status,
                'Dentro dos limites nao ha nada para aprovar: a cotacao fica logo Apresentada'
            );
        }
    }

    @IsTest
    static void umaCotacaoAcimaDosLimitesNaoSaltaAAprovacao() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - aprovacao obrigatoria');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            update new Quote(Id = cotacao.Id, DescontoDeVolume__c = 7);

            Database.SaveResult gravou = Database.update(new Quote(Id = cotacao.Id, Status = 'In Review'), false);

            System.assert(
                !gravou.isSuccess(),
                'Acima dos limites, so o pedido de aprovacao poe a cotacao Em Aprovacao'
            );
            System.assert(
                gravou.getErrors()[0].getMessage().contains('Submit for Approval'),
                'A mensagem tem de mandar usar o Submit for Approval: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void naoApresentaACotacaoComDescontoPorAprovar() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao por aprovar');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            update new Quote(Id = cotacao.Id, DescontoDeVolume__c = 7);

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
            // chega a desenhar o PDF. O que se prova aqui e que a passagem a
            // Apresentada manda gera-lo.
            Test.startTest();
            update new Quote(Id = cotacao.Id, Status = 'Presented');
            Integer tarefas = Limits.getQueueableJobs();
            Test.stopTest();

            System.assertEquals(1, tarefas, 'Ao ficar Apresentada, a cotacao manda gerar o PDF da proposta');
        }
    }

    @IsTest
    static void aPropostaSegueNoModeloDeEmailDaLobauto() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - email da proposta');
            Quote cotacao = novaCotacao(negocioId);
            String numero = [SELECT QuoteNumber FROM Quote WHERE Id = :cotacao.Id].QuoteNumber;
            Id modelo = [SELECT Id FROM EmailTemplate WHERE DeveloperName = 'Proposta_de_Frota'].Id;

            // O mesmo que o Email PDF faz quando se escolhe o modelo: junta-lhe os dados da cotacao.
            Messaging.SingleEmailMessage email = Messaging.renderStoredEmailTemplate(modelo, null, cotacao.Id);

            System.assert(
                email.getSubject().contains(numero),
                'O assunto leva o numero da proposta: ' + email.getSubject()
            );
            System.assert(
                email.getHtmlBody().contains('/sfsites/c/resource/LobautoEmailLogo'),
                'O email abre com o logotipo da barra do site'
            );
            // Um campo que o modelo nao consegue juntar fica simplesmente em branco.
            String total = email.getPlainTextBody().substringBetween('Valor total, sem IVA: ', '\n');
            System.assert(String.isNotBlank(total), 'O email mostra o valor total da proposta');
        }
    }

    @IsTest
    static void aceitarUmCreditoExigeAAprovacaoDoBanco() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - credito sem banco');
            Quote cotacao = novaCotacao(negocioId);
            update new Quote(Id = cotacao.Id, Modalidade__c = 'Crédito');
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            Database.SaveResult gravou = Database.update(new Quote(Id = cotacao.Id, Status = 'Accepted'), false);

            System.assert(
                !gravou.isSuccess(),
                'Num credito, quem paga a Lobauto e o banco: aceitar exige a aprovacao dele'
            );
            System.assert(
                gravou.getErrors()[0].getMessage().contains('banco'),
                'A mensagem tem de falar do banco: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void aceitarComAprovacaoDoBancoAprovaOFinanciamento() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - credito com banco');
            Quote cotacao = novaCotacao(negocioId);
            update new Quote(Id = cotacao.Id, Modalidade__c = 'Crédito');
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            update new Quote(Id = cotacao.Id, AprovacaoDoBancoRecebida__c = true, Status = 'Accepted');

            System.assert(
                [SELECT FinanciamentoAprovado__c FROM Opportunity WHERE Id = :negocioId].FinanciamentoAprovado__c,
                'Aceitar a cotacao com a aprovacao do banco aprova o financiamento do negocio'
            );
        }
    }

    @IsTest
    static void naoAceitaUmaPropostaAbaixoDoSinal() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - proposta abaixo do sinal');
            Id catalogo = catalogoDoNegocio(negocioId);
            PricebookEntry modelo = modeloComStock(catalogo);
            propostaAceite(negocioId, modelo, 1);
            // O cliente deixou de sinal o preco da viatura inteira.
            update new Opportunity(Id = negocioId, ValorDoSinal__c = modelo.UnitPrice);

            // Depois pede uma proposta nova, so com o plano de manutencao.
            Quote nova = novaCotacao(negocioId);
            linhaNaCotacao(nova.Id, planoDoCatalogo(catalogo), 1);
            update new Quote(Id = nova.Id, Status = 'Presented');

            Database.SaveResult gravou = Database.update(new Quote(Id = nova.Id, Status = 'Accepted'), false);

            System.assert(!gravou.isSuccess(), 'Uma proposta que vale menos do que o sinal nao pode ser aceite');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('vale menos do que o sinal'),
                'A mensagem tem de explicar que o sinal passa o valor da proposta: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void naoApresentaSemSaberComoOClientePaga() {
        System.runAs(comercialB2B()) {
            // A proposta ainda nao diz como o cliente paga: a mensalidade, o banco e o PDF dependem disso.
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - proposta sem modalidade');
            Quote cotacao = novaCotacao(negocioId);
            update new Quote(Id = cotacao.Id, Modalidade__c = null);

            Database.SaveResult gravou = Database.update(new Quote(Id = cotacao.Id, Status = 'Presented'), false);

            System.assert(!gravou.isSuccess(), 'Sem saber como o cliente paga, a proposta nao se apresenta');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('Modalidade'),
                'A mensagem tem de pedir a modalidade: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void aModalidadeDaFrotaVemDaProposta() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - modalidade da proposta');
            propostaAceite(negocioId, modeloComStock(catalogoDoNegocio(negocioId)), 1);

            // O cliente aceitou a pronto pagamento; mudar para leasing a mao deixava a proposta para tras.
            Database.SaveResult gravou = Database.update(
                new Opportunity(Id = negocioId, ModalidadeDeFinanciamento__c = 'Leasing'),
                false
            );

            System.assert(!gravou.isSuccess(), 'Numa frota a modalidade e a da proposta aceite');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('cotação nova'),
                'A mensagem tem de mandar fazer uma cotacao nova: ' + gravou.getErrors()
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
    static void aceitarAPropostaPoeUmaLinhaPorViatura() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - uma linha por viatura');
            Id catalogo = catalogoDoNegocio(negocioId);
            PricebookEntry modelo = modeloComStock(catalogo);
            PricebookEntry plano = planoDoCatalogo(catalogo);
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modelo, 3);
            linhaNaCotacao(cotacao.Id, plano, 3);
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            update new Quote(Id = cotacao.Id, Status = 'Accepted');

            Integer linhasDeViatura = [
                SELECT COUNT()
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId AND Product2Id = :modelo.Product2Id AND Quantity = 1
            ];
            OpportunityLineItem linhaDoPlano = [
                SELECT Quantity
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId AND Product2Id = :plano.Product2Id
            ];
            Opportunity negocio = [SELECT Amount, ValorAceite__c FROM Opportunity WHERE Id = :negocioId];
            System.assertEquals(3, linhasDeViatura, 'Cada viatura da proposta fica numa linha sua do negocio');
            System.assertEquals(3, linhaDoPlano.Quantity, 'O plano de manutencao fica numa so linha');
            System.assertEquals(
                [SELECT TotalPrice FROM Quote WHERE Id = :cotacao.Id].TotalPrice,
                negocio.Amount,
                'O negocio passa a valer a proposta aceite'
            );
            System.assertEquals(negocio.Amount, negocio.ValorAceite__c, 'O negocio guarda o valor aceite');
        }
    }

    @IsTest
    static void oDescontoDeVolumeChegaATodasAsLinhas() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - desconto de volume');
            Id catalogo = catalogoDoNegocio(negocioId);
            PricebookEntry modelo = modeloComStock(catalogo);
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modelo, 2);
            linhaNaCotacao(cotacao.Id, planoDoCatalogo(catalogo), 2);

            update new Quote(Id = cotacao.Id, DescontoDeVolume__c = 4);
            linhaNaCotacao(cotacao.Id, modelo, 1);

            // A viatura juntada depois recebe o mesmo desconto e por isso junta-se a linha do seu modelo.
            List<QuoteLineItem> linhas = [SELECT Discount FROM QuoteLineItem WHERE QuoteId = :cotacao.Id];
            System.assertEquals(2, linhas.size(), 'A cotacao fica com a linha do modelo e a do plano');
            for (QuoteLineItem linha : linhas) {
                System.assertEquals(
                    4,
                    linha.Discount,
                    'O desconto de volume vale para todas as linhas, tambem as que se juntam depois'
                );
            }
        }
    }

    @IsTest
    static void umaCotacaoApresentadaJaNaoMuda() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - cotacao congelada');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = novaCotacao(negocioId);
            QuoteLineItem linha = linhaNaCotacao(cotacao.Id, modelo, 1);
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            Database.SaveResult juntar = Database.insert(
                new QuoteLineItem(
                    QuoteId = cotacao.Id,
                    PricebookEntryId = modelo.Id,
                    Quantity = 1,
                    UnitPrice = modelo.UnitPrice
                ),
                false
            );
            confirmaQueFicaIgual(juntar.isSuccess(), juntar.getErrors(), 'Nao se junta uma linha');

            Database.SaveResult mudar = Database.update(new QuoteLineItem(Id = linha.Id, Quantity = 2), false);
            confirmaQueFicaIgual(mudar.isSuccess(), mudar.getErrors(), 'Nao se muda uma linha');

            Database.DeleteResult apagar = Database.delete(linha.Id, false);
            confirmaQueFicaIgual(apagar.isSuccess(), apagar.getErrors(), 'Nao se apaga uma linha');

            Database.SaveResult desconto = Database.update(new Quote(Id = cotacao.Id, DescontoDeVolume__c = 3), false);
            confirmaQueFicaIgual(desconto.isSuccess(), desconto.getErrors(), 'Nao se muda o desconto');

            Database.SaveResult recuar = Database.update(new Quote(Id = cotacao.Id, Status = 'Draft'), false);
            confirmaQueFicaIgual(recuar.isSuccess(), recuar.getErrors(), 'Nao volta a Rascunho');
        }
    }

    @IsTest
    static void oValorDoNegocioSegueAPropostaApresentada() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - valor da proposta');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 2);

            update new Quote(Id = cotacao.Id, Status = 'Presented');

            System.assertEquals(
                [SELECT TotalPrice FROM Quote WHERE Id = :cotacao.Id].TotalPrice,
                [SELECT Amount FROM Opportunity WHERE Id = :negocioId].Amount,
                'Com a proposta apresentada, o negocio passa a valer o total dela'
            );
        }
    }

    @IsTest
    static void umaCotacaoNovaSubstituiAAnterior() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - proposta substituida');
            Quote primeira = novaCotacao(negocioId);
            update new Quote(Id = primeira.Id, Modalidade__c = 'Crédito');
            update new Quote(Id = primeira.Id, Status = 'Presented');
            update new Quote(Id = primeira.Id, AprovacaoDoBancoRecebida__c = true, Status = 'Accepted');

            novaCotacao(negocioId);

            System.assertEquals(
                'Denied',
                [SELECT Status FROM Quote WHERE Id = :primeira.Id].Status,
                'A proposta anterior fica Recusada'
            );
            Opportunity negocio = [
                SELECT FinanciamentoAprovado__c, ValorAceite__c
                FROM Opportunity
                WHERE Id = :negocioId
            ];
            System.assert(!negocio.FinanciamentoAprovado__c, 'O banco tem de aprovar a proposta nova');
            System.assertEquals(null, negocio.ValorAceite__c, 'O negocio deixa de ter uma proposta aceite');
        }
    }

    @IsTest
    static void umaPropostaNovaAceiteGuardaAsViaturasJaEscolhidas() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - viaturas guardadas');
            Id catalogo = catalogoDoNegocio(negocioId);
            PricebookEntry modelo = modeloComStock(catalogo);
            propostaAceite(negocioId, modelo, 2);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            List<Id> escolhidas = escolherViaturas(negocioId, modelo.Product2Id, 2);

            // O cliente pede outra proposta com os mesmos dois carros e mais um plano, e aceita-a.
            Quote nova = new Quote(
                Name = 'Teste - proposta revista',
                OpportunityId = negocioId,
                Pricebook2Id = catalogo,
                Modalidade__c = 'Pronto pagamento'
            );
            insert nova;
            linhaNaCotacao(nova.Id, modelo, 2);
            linhaNaCotacao(nova.Id, planoDoCatalogo(catalogo), 2);
            update new Quote(Id = nova.Id, Status = 'Presented');
            update new Quote(Id = nova.Id, Status = 'Accepted');

            Set<Id> nasLinhas = new Set<Id>();
            for (OpportunityLineItem linha : [
                SELECT Viatura__c
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId AND Viatura__c != NULL
            ]) {
                nasLinhas.add(linha.Viatura__c);
            }
            System.assert(
                nasLinhas.containsAll(escolhidas),
                'As viaturas ja escolhidas passam para as linhas novas do mesmo modelo'
            );
            System.assertEquals(
                2,
                [SELECT COUNT() FROM Asset WHERE Id IN :escolhidas AND EstadoDeStock__c = 'Reservado'],
                'E continuam reservadas para este negocio'
            );
        }
    }

    @IsTest
    static void umaCotacaoAceiteNaoPassaARecusadaAMao() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - proposta aceite');
            Quote aceite = propostaAceite(negocioId, modeloComStock(catalogoDoNegocio(negocioId)), 1);

            // No percurso, o Mark Status as Complete passaria a Aceite ao estado seguinte, Recusada.
            Database.SaveResult recusar = Database.update(new Quote(Id = aceite.Id, Status = 'Denied'), false);

            System.assert(!recusar.isSuccess(), 'Uma proposta aceite pelo cliente nao passa a Recusada a mao');
            System.assert(
                recusar.getErrors()[0].getMessage().contains('cotação nova'),
                'A mensagem tem de mandar fazer uma cotacao nova: ' + recusar.getErrors()
            );
        }
    }

    @IsTest
    static void oCpcvExigeUmaViaturaEmCadaLinha() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - CPCV com todas as viaturas');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 2);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 2);
            tirarAViaturaDeUmaLinha(negocioId);

            Date hoje = Date.today();
            Database.SaveResult semTodas = Database.update(prontoParaCpcv(negocioId, hoje, hoje.addDays(45)), false);
            System.assert(!semTodas.isSuccess(), 'Com uma linha ainda sem viatura o CPCV nao pode sair');
            System.assert(
                [SELECT FaltaParaCPCV__c FROM Opportunity WHERE Id = :negocioId].FaltaParaCPCV__c.contains('viatura'),
                'O campo Falta para o CPCV tem de dizer que falta escolher uma viatura'
            );

            escolherViaturas(negocioId, modelo.Product2Id, 1);
            update prontoParaCpcv(negocioId, hoje, hoje.addDays(45));
            System.assertEquals(
                'CPCV',
                [SELECT StageName FROM Opportunity WHERE Id = :negocioId].StageName,
                'Com a viatura escolhida em todas as linhas, o CPCV avanca'
            );
        }
    }

    @IsTest
    static void oPrecoEODoCatalogo() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - preco de catalogo');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = novaCotacao(negocioId);

            Database.SaveResult gravou = Database.insert(
                new QuoteLineItem(
                    QuoteId = cotacao.Id,
                    PricebookEntryId = modelo.Id,
                    Quantity = 1,
                    UnitPrice = modelo.UnitPrice - 1000
                ),
                false
            );

            System.assert(!gravou.isSuccess(), 'O preco de uma proposta e o do catalogo');
            System.assert(
                gravou.getErrors()[0].getMessage().contains('catálogo'),
                'A mensagem tem de falar do catalogo: ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void aMensalidadeSegueOExemploDoDesenho() {
        // O exemplo do desenho: 10 carrinhas a 45 000 EUR, 48 meses, residual 30%, taxa 6%.
        Quote leasing = propostaEmMemoria('Leasing', 450000, 0, 48, 30, 0);
        Quote renting = propostaEmMemoria('Renting', 508000, 58000, 48, 30, 0);
        Quote comEntrada = propostaEmMemoria('Leasing', 450000, 0, 48, 30, 45000);

        Formula.recalculateFormulas(new List<Quote>{ leasing, renting, comEntrada });

        System.assertEquals(8025.00, leasing.Mensalidade__c, 'Depreciacao 6 562,50 mais juros 1 462,50');
        System.assertEquals(1208.33, renting.MensalidadeManutencao__c, 'No renting a manutencao divide-se pelos meses');
        System.assertEquals(9233.33, renting.Mensalidade__c, 'O renting soma a manutencao a mensalidade das viaturas');
        System.assertEquals(6975.00, comEntrada.Mensalidade__c, 'A entrada baixa o valor financiado e a mensalidade');
    }

    @IsTest
    static void umaCotacaoNovaGuardaATaxaEmVigor() {
        Decimal emVigor = CondicoesDeLocacao__mdt.getInstance('Em_Vigor').TaxaAnual__c;
        System.runAs(comercialB2B()) {
            Quote cotacao = novaCotacao(converterUmaLead(contaDeEmpresa(), 'Teste - taxa da cotacao'));

            System.assertEquals(
                emVigor,
                [SELECT TaxaAnual__c FROM Quote WHERE Id = :cotacao.Id].TaxaAnual__c,
                'A cotacao guarda a taxa do dia em que foi feita: mudar a taxa depois nao muda a proposta'
            );
        }
    }

    @IsTest
    static void umLeasingVaiSempreADireccao() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - leasing aprovado pela direccao');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = propostaDeLocacao(negocioId, 'Leasing', 48, modelo, 1, null);

            Database.SaveResult apresentar = Database.update(new Quote(Id = cotacao.Id, Status = 'Presented'), false);
            System.assert(!apresentar.isSuccess(), 'Sem desconto nenhum, um leasing nao se apresenta sem a direccao');
            System.assert(
                apresentar.getErrors()[0].getMessage().contains('aprovação'),
                'A mensagem tem de falar da aprovacao: ' + apresentar.getErrors()
            );

            // O Mark Status as Complete passa a Em Aprovacao, que so o pedido de aprovacao pode fazer.
            Database.SaveResult marcar = Database.update(new Quote(Id = cotacao.Id, Status = 'In Review'), false);
            System.assert(!marcar.isSuccess(), 'Um leasing nao salta a aprovacao');
            System.assert(
                marcar.getErrors()[0].getMessage().contains('Submit for Approval'),
                'A mensagem tem de mandar usar o Submit for Approval: ' + marcar.getErrors()
            );
        }
    }

    @IsTest
    static void umLeasingSemPrazoNaoSeSubmete() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - leasing sem prazo');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = propostaDeLocacao(negocioId, 'Leasing', null, modelo, 1, null);

            String erro = submeterAAprovacao(cotacao.Id);

            System.assertNotEquals(null, erro, 'Um leasing sem prazo nao vai a aprovacao');
            System.assert(erro.contains('Prazo'), 'A mensagem tem de pedir o prazo: ' + erro);
        }
    }

    @IsTest
    static void umRentingTemDeIncluirAManutencao() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - renting sem manutencao');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = propostaDeLocacao(negocioId, 'Renting', 48, modelo, 2, null);

            String erro = submeterAAprovacao(cotacao.Id);

            System.assertNotEquals(null, erro, 'Um renting sem plano de manutencao nao vai a aprovacao');
            System.assert(erro.contains('manutenção'), 'A mensagem tem de pedir o plano: ' + erro);
        }
    }

    @IsTest
    static void umLeasingAprovadoEAceiteSemOBanco() {
        Id negocioId;
        Id cotacaoId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - leasing aceite');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            Quote cotacao = propostaDeLocacao(negocioId, 'Leasing', 48, modelo, 2, null);
            cotacaoId = cotacao.Id;
            update new Quote(Id = cotacaoId, ValorDeEntrada__c = 10000);
            System.assertEquals(null, submeterAAprovacao(cotacaoId), 'Um leasing completo vai a aprovacao');
        }
        aprovarComoDireccao(cotacaoId);

        System.runAs(comercialB2B()) {
            // A Lobauto e a dona das viaturas e a direccao ja aprovou o cliente: nao ha banco.
            update new Quote(Id = cotacaoId, Status = 'Accepted');

            Quote aceite = [SELECT Mensalidade__c FROM Quote WHERE Id = :cotacaoId];
            Opportunity negocio = [
                SELECT
                    ModalidadeDeFinanciamento__c,
                    PrazoContratoMeses__c,
                    ValorResidual__c,
                    ValorDeEntrada__c,
                    Mensalidade__c,
                    FinanciamentoAprovado__c
                FROM Opportunity
                WHERE Id = :negocioId
            ];
            System.assertEquals(
                'Leasing',
                negocio.ModalidadeDeFinanciamento__c,
                'O negocio fica com a modalidade aceite'
            );
            System.assertEquals(48, negocio.PrazoContratoMeses__c, 'E com o prazo');
            System.assertEquals(30, negocio.ValorResidual__c, 'E com o residual');
            System.assertEquals(10000, negocio.ValorDeEntrada__c, 'E com a entrada');
            System.assertNotEquals(null, aceite.Mensalidade__c, 'A proposta tem mensalidade');
            System.assertEquals(aceite.Mensalidade__c, negocio.Mensalidade__c, 'E com a mensalidade aceite');
            System.assert(negocio.FinanciamentoAprovado__c, 'Aprovado pela direccao, o financiamento esta aprovado');
        }
    }

    @IsTest
    static void umLeasingNaoPedeSinalEAssinaOContratoDeLeasing() {
        Id negocioId;
        Id cotacaoId;
        PricebookEntry modelo;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - contrato de leasing');
            modelo = modeloComStock(catalogoDoNegocio(negocioId));
            cotacaoId = propostaDeLocacao(negocioId, 'Leasing', 48, modelo, 1, null).Id;
            System.assertEquals(null, submeterAAprovacao(cotacaoId), 'Um leasing completo vai a aprovacao');
        }
        aprovarComoDireccao(cotacaoId);

        System.runAs(comercialB2B()) {
            update new Quote(Id = cotacaoId, Status = 'Accepted');
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 1);

            // Sem sinal: num leasing nao ha compra, ha uma entrada opcional na proposta.
            Test.startTest();
            update new Opportunity(
                Id = negocioId,
                StageName = 'CPCV',
                DataPrevistaDeEntrega__c = Date.today().addDays(30)
            );
            Test.stopTest();
        }

        System.assertEquals(
            'CPCV',
            [SELECT StageName FROM Opportunity WHERE Id = :negocioId].StageName,
            'Um leasing chega a assinatura sem sinal'
        );
        String documento = [
            SELECT ContentDocument.Title
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :negocioId
            LIMIT 1
        ]
        .ContentDocument.Title;
        System.assert(
            documento.startsWith('Contrato de Leasing'),
            'O que se assina num leasing e o Contrato de Leasing, nao um CPCV: ' + documento
        );
    }

    @IsTest
    static void umaFrotaProntaDizQueJaPodePassarAoCpcv() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - frota pronta para o CPCV');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 1);
            update new Opportunity(
                Id = negocioId,
                DataPrevistaDeEntrega__c = Date.today().addDays(45),
                ValorDoSinal__c = 20000
            );

            System.assertEquals(
                'Nada. Pode passar ao CPCV.',
                [SELECT FaltaParaCPCV__c FROM Opportunity WHERE Id = :negocioId].FaltaParaCPCV__c,
                'Uma frota nao tem test drive: sem ele, o campo tem de dizer que ja nada falta'
            );
        }
    }

    @IsTest
    static void umaCompraContinuaAPedirOSinal() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - compra sem sinal');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 1);

            Database.SaveResult gravou = Database.update(
                new Opportunity(
                    Id = negocioId,
                    StageName = 'CPCV',
                    DataPrevistaDeEntrega__c = Date.today().addDays(30)
                ),
                false
            );

            System.assert(!gravou.isSuccess(), 'Uma compra so chega ao CPCV com o sinal');
            String falta = [SELECT FaltaParaCPCV__c FROM Opportunity WHERE Id = :negocioId].FaltaParaCPCV__c;
            System.assert(
                falta.contains('sinal'),
                'O campo Falta para o CPCV tem de pedir o sinal: ' + falta + ' / ' + gravou.getErrors()
            );
        }
    }

    @IsTest
    static void ganharUmLeasingDeixaAsViaturasDaLobauto() {
        Id negocioId = frotaAlugadaGanha('Leasing', 48, false, 2);

        Opportunity negocio = [
            SELECT AccountId, Mensalidade__c, ValorDeEntrada__c, DataPrevistaDeEntrega__c, DataCPCV__c
            FROM Opportunity
            WHERE Id = :negocioId
        ];
        Contract contrato = [
            SELECT
                Status,
                AccountId,
                StartDate,
                ContractTerm,
                Modalidade__c,
                Mensalidade__c,
                PercentagemResidual__c,
                ValorResidual__c,
                NumeroDeViaturas__c,
                CustoDeAquisicao__c
            FROM Contract
            WHERE Negocio__c = :negocioId
        ];
        System.assertEquals('Activated', contrato.Status, 'O contrato de leasing fica activo ao ganhar');
        System.assertEquals(negocio.AccountId, contrato.AccountId, 'E do cliente');
        System.assertEquals(48, contrato.ContractTerm, 'Dura o prazo aceite');
        System.assertEquals(negocio.DataPrevistaDeEntrega__c, contrato.StartDate, 'Comeca na entrega');
        System.assertEquals('Leasing', contrato.Modalidade__c, 'Diz a modalidade');
        System.assertEquals(negocio.Mensalidade__c, contrato.Mensalidade__c, 'Com a mensalidade aceite');
        System.assertEquals(30, contrato.PercentagemResidual__c, 'E o residual aceite');
        System.assert(contrato.ValorResidual__c > 0, 'O residual em euros e o preco da opcao de compra');
        System.assertEquals(2, contrato.NumeroDeViaturas__c, 'Cobre as duas viaturas');
        System.assert(contrato.CustoDeAquisicao__c > 0, 'Sabe quanto a Lobauto pagou pelas viaturas');

        Contract doNegocio = contrato;
        for (Asset viatura : [
            SELECT EstadoDeStock__c, AccountId, PurchaseDate, ContratoDeLocacao__c, ValorResidualEstimado__c
            FROM Asset
            WHERE Id IN (SELECT Viatura__c FROM OpportunityLineItem WHERE OpportunityId = :negocioId)
        ]) {
            System.assertEquals('Em Contrato', viatura.EstadoDeStock__c, 'A viatura continua da Lobauto, em contrato');
            System.assertEquals(negocio.AccountId, viatura.AccountId, 'Fica com o cliente, que a usa');
            System.assertNotEquals(negocio.DataCPCV__c, viatura.PurchaseDate, 'Nao foi comprada pelo cliente');
            System.assertEquals(doNegocio.Id, viatura.ContratoDeLocacao__c, 'Aponta para o contrato de leasing');
            System.assert(viatura.ValorResidualEstimado__c > 0, 'Com o valor que deve ter no fim');
        }
    }

    @IsTest
    static void ganharUmRentingCriaOContratoEAManutencao() {
        Id negocioId = frotaAlugadaGanha('Renting', 48, true, 1);

        Contract contrato = [SELECT Modalidade__c FROM Contract WHERE Negocio__c = :negocioId];
        System.assertEquals('Renting', contrato.Modalidade__c, 'O renting tem o seu contrato de locacao');
        Id manutencao = [SELECT ContratoDeServico__c FROM Opportunity WHERE Id = :negocioId].ContratoDeServico__c;
        System.assertNotEquals(null, manutencao, 'E o contrato de servico da manutencao incluida');
        System.assertEquals(
            1,
            [SELECT COUNT() FROM Asset WHERE ContratoFrota__c = :manutencao AND ContratoDeLocacao__c = :contrato.Id],
            'A mesma viatura esta nos dois contratos: o da locacao e o da manutencao'
        );
    }

    @IsTest
    static void umaViaturaEmContratoNaoEntraNoutroNegocio() {
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        PricebookEntry modelo = modeloComStock(catalogo);
        Id modeloId = modelo.Product2Id;
        Asset alugada = [SELECT Id FROM Asset WHERE Product2Id = :modeloId AND EstadoDeStock__c = 'Em Stock' LIMIT 1];
        update new Asset(Id = alugada.Id, EstadoDeStock__c = 'Em Contrato');

        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - viatura em contrato');
            propostaAceite(negocioId, modelo, 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            OpportunityLineItem linha = [
                SELECT Id
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId
                LIMIT 1
            ];

            Database.SaveResult gravou = Database.update(
                new OpportunityLineItem(Id = linha.Id, Viatura__c = alugada.Id),
                false
            );

            System.assert(!gravou.isSuccess(), 'Uma viatura alugada a um cliente nao se promete a outro');
        }
    }

    @IsTest
    static void umPlanoDeManutencaoTemDeTerDuracao() {
        // Sem a duracao, ao ganhar nao se sabe quanto tempo fica cada viatura coberta.
        Database.SaveResult gravou = Database.insert(
            new Product2(Name = 'Teste - plano sem duracao', Family = 'Planos de Manutenção', IsActive = true),
            false
        );

        System.assert(!gravou.isSuccess(), 'Um plano de manutencao sem duracao nao se grava');
        System.assert(
            gravou.getErrors()[0].getMessage().contains('meses'),
            'A mensagem tem de pedir a duracao em meses: ' + gravou.getErrors()
        );
    }

    @IsTest
    static void cadaViaturaFicaCobertaOTempoDoSeuPlano() {
        Id contratoId;
        Date entrega = Date.today().addDays(45);
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - planos de duracoes diferentes');
            Id catalogo = catalogoDoNegocio(negocioId);
            PricebookEntry modelo = modeloComStock(catalogo);
            // Duas viaturas: uma com o plano de 36 meses, a outra com o de 60.
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modelo, 2);
            linhaNaCotacao(cotacao.Id, planoDeMeses(catalogo, 36), 1);
            linhaNaCotacao(cotacao.Id, planoDeMeses(catalogo, 60), 1);
            update new Quote(Id = cotacao.Id, Status = 'Presented');
            update new Quote(Id = cotacao.Id, Status = 'Accepted');
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 2);
            update prontoParaCpcv(negocioId, Date.today(), entrega);

            update new Opportunity(Id = negocioId, StageName = 'Ganho');

            contratoId = [SELECT ContratoDeServico__c FROM Opportunity WHERE Id = :negocioId].ContratoDeServico__c;
        }

        // Conferido como administrador: lidas como o comercial, a partilha do contrato trava os entitlements.
        ServiceContract contrato = [SELECT Term, EndDate FROM ServiceContract WHERE Id = :contratoId];
        System.assertEquals(60, contrato.Term, 'O contrato dura o plano mais longo');
        System.assertEquals(entrega.addMonths(60).addDays(-1), contrato.EndDate, 'E acaba com ele');
        Set<Date> fins = new Set<Date>();
        for (Entitlement cobertura : [
            SELECT StartDate, EndDate
            FROM Entitlement
            WHERE ServiceContractId = :contratoId
        ]) {
            System.assertEquals(entrega, cobertura.StartDate, 'A cobertura comeca na entrega');
            fins.add(cobertura.EndDate);
        }
        System.assertEquals(
            new Set<Date>{ entrega.addMonths(36).addDays(-1), entrega.addMonths(60).addDays(-1) },
            fins,
            'Cada viatura fica coberta o tempo do seu plano'
        );
    }

    @IsTest
    static void ganharOutraVezNaoCriaOutroContratoDeLocacao() {
        Id negocioId = frotaAlugadaGanha('Leasing', 48, false, 1);

        // So um administrador reabre um negocio ganho; ganha-lo de novo nao faz outro contrato.
        update new Opportunity(Id = negocioId, StageName = 'CPCV');
        update new Opportunity(Id = negocioId, StageName = 'Ganho');

        System.assertEquals(
            1,
            [SELECT COUNT() FROM Contract WHERE Negocio__c = :negocioId],
            'O negocio continua com um so contrato de locacao'
        );
    }

    @IsTest
    static void umaCompraAceiteNaoFicaComCondicoesDeLocacao() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - compra com prazo esquecido');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            // A proposta comecou como leasing e passou a pronto pagamento: o prazo e o residual ficaram la.
            update new Quote(Id = cotacao.Id, PrazoMeses__c = 48, PercentagemResidual__c = 30);
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            update new Quote(Id = cotacao.Id, Status = 'Accepted');

            Opportunity negocio = [
                SELECT PrazoContratoMeses__c, ValorResidual__c, Mensalidade__c
                FROM Opportunity
                WHERE Id = :negocioId
            ];
            System.assertEquals(null, negocio.PrazoContratoMeses__c, 'Uma compra a pronto nao tem prazo');
            System.assertEquals(null, negocio.ValorResidual__c, 'Nem residual');
            System.assertEquals(null, negocio.Mensalidade__c, 'Nem mensalidade');
        }
    }

    @IsTest
    static void aceitarUmCreditoNaoMudaOPrazoDoBanco() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - credito com prazo na proposta');
            // O prazo de um credito e o que o banco aprova, e o comercial guarda-o no negocio.
            update new Opportunity(Id = negocioId, PrazoContratoMeses__c = 60);
            Quote cotacao = novaCotacao(negocioId);
            update new Quote(Id = cotacao.Id, Modalidade__c = 'Crédito', PrazoMeses__c = 84);
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            update new Quote(Id = cotacao.Id, AprovacaoDoBancoRecebida__c = true, Status = 'Accepted');

            System.assertEquals(
                60,
                [SELECT PrazoContratoMeses__c FROM Opportunity WHERE Id = :negocioId].PrazoContratoMeses__c,
                'Aceitar um credito nao muda o prazo do banco'
            );
        }
    }

    @IsTest
    static void aceitarSemStockSuficienteEncomendaOQueFalta() {
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        PricebookEntry modelo = modeloComStock(catalogo);
        Id modeloId = modelo.Product2Id;
        Integer livres = viaturasLivres(modeloId);
        Id negocioId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - frota maior que o stock');

            // O cliente quer mais duas viaturas do que as que estao livres em stock.
            propostaAceite(negocioId, modelo, livres + 2);

            System.assertEquals(
                1,
                [SELECT COUNT() FROM Order WHERE OpportunityId = :negocioId],
                'O comercial ve a encomenda do seu negocio'
            );
        }

        Order encomenda = [
            SELECT Id, Status, Account.Name, (SELECT Product2Id, Quantity, UnitPrice FROM OrderItems)
            FROM Order
            WHERE OpportunityId = :negocioId
        ];
        System.assertEquals('Encomendada', encomenda.Status, 'A encomenda fica feita logo ao aceitar');
        System.assertEquals('Mercedes-Benz Portugal', encomenda.Account.Name, 'Encomenda-se a Mercedes-Benz');
        System.assertEquals(1, encomenda.OrderItems.size(), 'Uma linha por modelo em falta');
        System.assertEquals(modeloId, encomenda.OrderItems[0].Product2Id, 'Do modelo que faltou');
        System.assertEquals(2, encomenda.OrderItems[0].Quantity, 'So o que faltou');
        System.assertEquals(
            [SELECT PrecoDeCusto__c FROM Product2 WHERE Id = :modeloId].PrecoDeCusto__c,
            encomenda.OrderItems[0].UnitPrice,
            'Ao preco de custo do modelo'
        );

        Integer reservadas = 0;
        Integer aCaminho = 0;
        for (OpportunityLineItem linha : [
            SELECT Viatura__c, Viatura__r.EstadoDeStock__c, Viatura__r.Encomenda__c
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId
        ]) {
            System.assertNotEquals(null, linha.Viatura__c, 'Depois de aceitar, todas as linhas tem viatura');
            if (linha.Viatura__r.EstadoDeStock__c == 'Reservado') {
                reservadas++;
            }
            if (linha.Viatura__r.EstadoDeStock__c == 'Em Trânsito' && linha.Viatura__r.Encomenda__c == encomenda.Id) {
                aCaminho++;
            }
        }
        System.assertEquals(livres, reservadas, 'O stock livre sai primeiro, reservado para o negocio');
        System.assertEquals(2, aCaminho, 'As que faltam vem na encomenda, Em Transito');
    }

    @IsTest
    static void aceitarComStockSuficienteNaoEncomenda() {
        Id negocioId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - frota dentro do stock');
            propostaAceite(negocioId, modeloComStock(catalogoDoNegocio(negocioId)), 1);
        }

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Order WHERE OpportunityId = :negocioId],
            'Com stock que chegue nao se encomenda nada'
        );
    }

    @IsTest
    static void receberAEncomendaReservaAsViaturasQueOsNegociosEsperam() {
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        PricebookEntry modelo = modeloComStock(catalogo);
        Integer livres = viaturasLivres(modelo.Product2Id);
        Id negocioId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - encomenda que chega');
            propostaAceite(negocioId, modelo, livres + 2);
        }
        Order encomenda = [SELECT Id FROM Order WHERE OpportunityId = :negocioId];
        List<OpportunityLineItem> encomendadas = [
            SELECT Id, Viatura__c
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId AND Viatura__r.Encomenda__c = :encomenda.Id
        ];
        Id esperada = encomendadas[0].Viatura__c;
        Id dispensada = encomendadas[1].Viatura__c;
        // Uma das viaturas encomendadas sai da proposta: ja nenhum negocio a espera.
        update new OpportunityLineItem(Id = encomendadas[1].Id, Viatura__c = null);

        // As compras marcam a encomenda como recebida quando as viaturas chegam.
        update new Order(Id = encomenda.Id, Status = 'Recebida');

        Asset naLinha = [SELECT EstadoDeStock__c, EstadoAntesReserva__c FROM Asset WHERE Id = :esperada];
        System.assertEquals(
            'Reservado',
            naLinha.EstadoDeStock__c,
            'A viatura que um negocio espera chega reservada para ele'
        );
        System.assertEquals('Em Stock', naLinha.EstadoAntesReserva__c, 'Se o negocio se perder, volta ao stock');
        System.assertEquals(
            'Em Stock',
            [SELECT EstadoDeStock__c FROM Asset WHERE Id = :dispensada].EstadoDeStock__c,
            'A que nenhum negocio espera chega como stock livre'
        );
    }

    @IsTest
    static void umaFrotaGanhaComViaturasAindaEmEncomenda() {
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        PricebookEntry modelo = modeloComStock(catalogo);
        Integer livres = viaturasLivres(modelo.Product2Id);
        Id negocioId;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - ganha com viaturas a caminho');
            propostaAceite(negocioId, modelo, livres + 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
        }
        System.assertEquals(
            1,
            [
                SELECT COUNT()
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId AND Viatura__r.EstadoDeStock__c = 'Em Trânsito'
            ],
            'Na Negociacao a viatura encomendada continua Em Transito: ainda nao ha nada para reservar'
        );

        System.runAs(comercialB2B()) {
            Date hoje = Date.today();
            update prontoParaCpcv(negocioId, hoje, hoje.addDays(60));
            update new Opportunity(Id = negocioId, StageName = 'Ganho');
        }

        for (OpportunityLineItem linha : [
            SELECT Viatura__r.EstadoDeStock__c
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId
        ]) {
            System.assertEquals(
                'Vendido',
                linha.Viatura__r.EstadoDeStock__c,
                'Ganho e a assinatura: as viaturas ainda a caminho ficam vendidas na mesma'
            );
        }
        Order encomenda = [SELECT Id FROM Order WHERE OpportunityId = :negocioId];
        update new Order(Id = encomenda.Id, Status = 'Recebida');
        System.assertEquals(
            0,
            [
                SELECT COUNT()
                FROM Asset
                WHERE Encomenda__c = :encomenda.Id AND EstadoDeStock__c != 'Vendido'
            ],
            'Ao chegar, a viatura de um negocio ganho continua vendida'
        );
    }

    @IsTest
    static void umLeasingComViaturasEmEncomendaFicaEmContrato() {
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        Integer livres = viaturasLivres(modeloComStock(catalogo).Product2Id);

        Id negocioId = frotaAlugadaGanha('Leasing', 48, false, livres + 1);

        System.assertEquals(
            livres + 1,
            [
                SELECT COUNT()
                FROM OpportunityLineItem
                WHERE OpportunityId = :negocioId AND Viatura__r.EstadoDeStock__c = 'Em Contrato'
            ],
            'Num leasing todas as viaturas ficam da Lobauto, em contrato, tambem a que vem a caminho'
        );
        System.assertEquals(
            livres + 1,
            [SELECT NumeroDeViaturas__c FROM Contract WHERE Negocio__c = :negocioId].NumeroDeViaturas__c,
            'O contrato conta a viatura encomendada'
        );
        Order encomenda = [SELECT Id FROM Order WHERE OpportunityId = :negocioId];
        update new Order(Id = encomenda.Id, Status = 'Recebida');
        System.assertEquals(
            'Em Contrato',
            [SELECT EstadoDeStock__c FROM Asset WHERE Encomenda__c = :encomenda.Id LIMIT 1].EstadoDeStock__c,
            'Ao chegar continua em contrato'
        );
    }

    @IsTest
    static void aCotacaoDizSePrecisaDeAprovacaoEOQueFalta() {
        recalcularOsAcessosDoComercial();
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - precisa de aprovacao');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);

            Quote dentro = oQueACotacaoDiz(cotacao.Id);
            System.assertEquals(false, dentro.PrecisaDeAprovacao__c, 'Dentro dos limites nao ha nada para aprovar');
            System.assertEquals(
                'Nada. Pode apresentar.',
                dentro.FaltaParaApresentar__c,
                'Completa e dentro dos limites, a proposta pode ser apresentada'
            );

            update new Quote(Id = cotacao.Id, DescontoDeVolume__c = 7);
            Quote acima = oQueACotacaoDiz(cotacao.Id);
            System.assertEquals(true, acima.PrecisaDeAprovacao__c, 'Acima de 5% de desconto a proposta vai a direccao');
            System.assertEquals(
                'Nada. Segue para aprovação.',
                acima.FaltaParaApresentar__c,
                'Completa mas acima dos limites, o campo manda-a para aprovacao'
            );

            update new Quote(Id = cotacao.Id, DescontoDeVolume__c = 0, Modalidade__c = 'Leasing');
            Quote leasing = oQueACotacaoDiz(cotacao.Id);
            System.assertEquals(true, leasing.PrecisaDeAprovacao__c, 'Um leasing vai sempre a direccao');
            System.assert(
                leasing.FaltaParaApresentar__c.contains('Prazo (meses)'),
                'Num leasing sem prazo nem residual o campo diz que faltam: ' + leasing.FaltaParaApresentar__c
            );

            update new Quote(Id = cotacao.Id, Modalidade__c = null);
            Quote semModalidade = oQueACotacaoDiz(cotacao.Id);
            System.assert(
                semModalidade.FaltaParaApresentar__c.contains('Modalidade'),
                'Sem modalidade o campo diz que falta: ' + semModalidade.FaltaParaApresentar__c
            );
        }
    }

    @IsTest
    static void oQueFaltaParaApresentarSoContaNoRascunho() {
        recalcularOsAcessosDoComercial();
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - falta para apresentar');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            System.assertEquals(
                '—',
                oQueACotacaoDiz(cotacao.Id).FaltaParaApresentar__c,
                'Depois de apresentada ja nao falta nada para apresentar: o campo mostra um traco'
            );
        }
    }

    @IsTest
    static void aRecusaGuardaOMotivoEAsPalavrasDoCliente() {
        recalcularOsAcessosDoComercial();
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - motivo da recusa');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            update new Quote(Id = cotacao.Id, Status = 'Presented');

            // "as user": prova que o comercial pode mesmo escrever os dois campos, e nao so o administrador.
            update as user new Quote(Id = cotacao.Id, Status = 'Denied', MotivoDaRecusa__c = 'Preco');
            // As palavras do cliente chegam muitas vezes depois: a cotacao recusada ainda as aceita.
            update as user new Quote(Id = cotacao.Id, PalavrasDoCliente__c = 'Ficou acima do que tínhamos previsto.');

            Quote recusada = [
                SELECT Status, MotivoDaRecusa__c, PalavrasDoCliente__c
                FROM Quote
                WHERE Id = :cotacao.Id
                WITH USER_MODE
            ];
            System.assertEquals('Denied', recusada.Status, 'O cliente recusou a proposta apresentada');
            System.assertEquals('Preco', recusada.MotivoDaRecusa__c, 'A recusa guarda o motivo');
            System.assertEquals(
                'Ficou acima do que tínhamos previsto.',
                recusada.PalavrasDoCliente__c,
                'E as palavras do cliente, mesmo escritas depois'
            );
        }
    }

    @IsTest
    static void umaFrotaSoEGanhaDepoisDoCpcv() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - ganho so depois do CPCV');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 1);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 1);

            Database.SaveResult saltou = Database.update(new Opportunity(Id = negocioId, StageName = 'Ganho'), false);
            System.assert(!saltou.isSuccess(), 'Uma frota nao passa da Negociacao a Ganho sem o CPCV');
            System.assert(
                algumErroDiz(saltou.getErrors(), 'depois do CPCV'),
                'A mensagem tem de mandar passar primeiro pelo CPCV: ' + saltou.getErrors()
            );

            Date dataDoCpcv = Date.today();
            update prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));
            update new Opportunity(Id = negocioId, StageName = 'Ganho');
            System.assertEquals(
                'Ganho',
                [SELECT StageName FROM Opportunity WHERE Id = :negocioId].StageName,
                'Vindo do CPCV, o negocio e ganho'
            );
        }
    }

    @IsTest
    static void umaFrotaGanhaExigeViaturaEmTodasAsLinhas() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - ganho com todas as viaturas');
            PricebookEntry modelo = modeloComStock(catalogoDoNegocio(negocioId));
            propostaAceite(negocioId, modelo, 2);
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, 2);
            Date dataDoCpcv = Date.today();
            update prontoParaCpcv(negocioId, dataDoCpcv, dataDoCpcv.addDays(45));

            // Entre o CPCV e o Ganho o comercial desmarca uma viatura para escolher outra, e esquece-se.
            tirarAViaturaDeUmaLinha(negocioId);

            Database.SaveResult semTodas = Database.update(new Opportunity(Id = negocioId, StageName = 'Ganho'), false);
            System.assert(!semTodas.isSuccess(), 'Com uma linha sem viatura a frota nao pode ser ganha');
            System.assert(
                algumErroDiz(semTodas.getErrors(), 'cada linha de viatura'),
                'A mensagem tem de pedir a viatura em cada linha: ' + semTodas.getErrors()
            );

            escolherViaturas(negocioId, modelo.Product2Id, 2);
            update new Opportunity(Id = negocioId, StageName = 'Ganho');
            System.assertEquals(
                'Ganho',
                [SELECT StageName FROM Opportunity WHERE Id = :negocioId].StageName,
                'Com a viatura em todas as linhas, o negocio e ganho'
            );
        }
    }

    @IsTest
    static void naoAceitaUmaPropostaDeUmNegocioFechado() {
        System.runAs(comercialB2B()) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - proposta de negocio perdido');
            Quote cotacao = novaCotacao(negocioId);
            linhaNaCotacao(cotacao.Id, modeloComStock(catalogoDoNegocio(negocioId)), 1);
            update new Quote(Id = cotacao.Id, Status = 'Presented');
            update new Opportunity(Id = negocioId, StageName = 'Perdido', MotivoDePerda__c = 'Preco');

            Database.SaveResult aceitar = Database.update(new Quote(Id = cotacao.Id, Status = 'Accepted'), false);

            System.assert(!aceitar.isSuccess(), 'Uma proposta de um negocio perdido ja nao pode ser aceite');
            System.assert(
                algumErroDiz(aceitar.getErrors(), 'já está fechado'),
                'A mensagem tem de dizer que o negocio esta fechado: ' + aceitar.getErrors()
            );
            System.assertEquals(
                0,
                [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :negocioId AND Viatura__c != NULL],
                'E nenhuma viatura fica reservada para um negocio perdido'
            );
        }
    }

    @IsTest
    static void aContaDoFornecedorNaoEUmClienteDoComercial() {
        Id catalogo = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' LIMIT 1].Id;
        PricebookEntry modelo = modeloComStock(catalogo);
        Integer livres = viaturasLivres(modelo.Product2Id);
        User comercial = comercialB2B();
        System.runAs(comercial) {
            Id negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - conta do fornecedor');
            // Mais uma viatura do que as livres: a que falta encomenda-se a Mercedes-Benz.
            propostaAceite(negocioId, modelo, livres + 1);
        }

        Account fornecedor = [SELECT Id, Type FROM Account WHERE Name = 'Mercedes-Benz Portugal' LIMIT 1];
        System.assertEquals(
            'Other',
            fornecedor.Type,
            'A conta do fornecedor nao e um cliente: fica fora da regra de partilha das contas de empresa'
        );
        UserRecordAccess acesso = [
            SELECT RecordId, HasEditAccess
            FROM UserRecordAccess
            WHERE UserId = :comercial.Id AND RecordId = :fornecedor.Id
        ];
        System.assert(!acesso.HasEditAccess, 'O comercial nao edita a conta do fornecedor');
    }

    /**
     * Uma frota em leasing ou renting levada ate Ganho pelo comercial: proposta,
     * aprovacao da direccao, aceitacao sem banco, viaturas escolhidas, contrato
     * assinado e negocio ganho. O renting leva o plano de manutencao do prazo.
     */
    private static Id frotaAlugadaGanha(String modalidade, Integer meses, Boolean comPlano, Integer viaturas) {
        Id negocioId;
        Id cotacaoId;
        PricebookEntry modelo;
        System.runAs(comercialB2B()) {
            negocioId = converterUmaLead(contaDeEmpresa(), 'Teste - frota em ' + modalidade);
            Id catalogo = catalogoDoNegocio(negocioId);
            modelo = modeloComStock(catalogo);
            PricebookEntry plano = comPlano ? planoDeMeses(catalogo, meses) : null;
            cotacaoId = propostaDeLocacao(negocioId, modalidade, meses, modelo, viaturas, plano).Id;
            System.assertEquals(null, submeterAAprovacao(cotacaoId), 'A proposta completa vai a aprovacao');
        }
        aprovarComoDireccao(cotacaoId);
        System.runAs(comercialB2B()) {
            update new Quote(Id = cotacaoId, Status = 'Accepted');
            update new Opportunity(Id = negocioId, StageName = 'Negociação');
            escolherViaturas(negocioId, modelo.Product2Id, viaturas);
            update new Opportunity(
                Id = negocioId,
                StageName = 'CPCV',
                DataPrevistaDeEntrega__c = Date.today().addDays(30)
            );
            update new Opportunity(Id = negocioId, StageName = 'Ganho');
        }
        return negocioId;
    }

    private static PricebookEntry planoDeMeses(Id catalogoId, Integer meses) {
        return [
            SELECT Id, UnitPrice, Product2Id
            FROM PricebookEntry
            WHERE
                Pricebook2Id = :catalogoId
                AND IsActive = TRUE
                AND Product2.Family = 'Planos de Manutenção'
                AND Product2.DuracaoDoPlanoMeses__c = :meses
            LIMIT 1
        ];
    }

    /**
     * Uma proposta de leasing ou renting em memoria, sem gravar nada. O total e
     * o total dos planos sao calculados pela plataforma, por isso escrevem-se
     * por JSON; depois Formula.recalculateFormulas calcula a mensalidade.
     */
    private static Quote propostaEmMemoria(
        String modalidade,
        Decimal total,
        Decimal planos,
        Integer meses,
        Decimal residual,
        Decimal entrada
    ) {
        Map<String, Object> campos = new Map<String, Object>{
            'attributes' => new Map<String, Object>{ 'type' => 'Quote' },
            'TotalPrice' => total,
            'TotalDosPlanos__c' => planos,
            'Modalidade__c' => modalidade,
            'PrazoMeses__c' => meses,
            'PercentagemResidual__c' => residual,
            'ValorDeEntrada__c' => entrada,
            'TaxaAnual__c' => 6
        };
        return (Quote) JSON.deserialize(JSON.serialize(campos), Quote.class);
    }

    /** Uma proposta de leasing ou renting com residual de 30%, viaturas do modelo e, se vier, o plano para cada uma. */
    private static Quote propostaDeLocacao(
        Id negocioId,
        String modalidade,
        Integer meses,
        PricebookEntry modelo,
        Integer viaturas,
        PricebookEntry plano
    ) {
        Quote cotacao = novaCotacao(negocioId);
        update new Quote(
            Id = cotacao.Id,
            Modalidade__c = modalidade,
            PrazoMeses__c = meses,
            PercentagemResidual__c = 30
        );
        linhaNaCotacao(cotacao.Id, modelo, viaturas);
        if (plano != null) {
            linhaNaCotacao(cotacao.Id, plano, viaturas);
        }
        return cotacao;
    }

    /** Envia a cotacao para aprovacao; devolve a mensagem de erro, ou null se foi. */
    private static String submeterAAprovacao(Id cotacaoId) {
        Approval.ProcessSubmitRequest pedido = new Approval.ProcessSubmitRequest();
        pedido.setObjectId(cotacaoId);
        try {
            Approval.process(pedido);
            return null;
        } catch (Exception erro) {
            return erro.getMessage();
        }
    }

    /** A direccao comercial aprova a cotacao que esta a sua espera. */
    private static void aprovarComoDireccao(Id cotacaoId) {
        Approval.ProcessWorkitemRequest decisao = new Approval.ProcessWorkitemRequest();
        decisao.setWorkitemId(
            [SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId = :cotacaoId LIMIT 1].Id
        );
        decisao.setAction('Approve');
        Approval.process(decisao);
    }

    /**
     * Uma cotacao nova do negocio, no catalogo do negocio, a pronto pagamento.
     * O negocio passa primeiro a Proposta / Cotacao, a unica etapa (com a
     * Negociacao) em que se pode criar uma cotacao.
     */
    private static Quote novaCotacao(Id negocioId) {
        update new Opportunity(Id = negocioId, StageName = 'Proposta / Cotação');
        Quote cotacao = new Quote(
            Name = 'Teste - cotacao',
            OpportunityId = negocioId,
            Pricebook2Id = catalogoDoNegocio(negocioId),
            Modalidade__c = 'Pronto pagamento'
        );
        insert cotacao;
        return cotacao;
    }

    /** Uma linha da cotacao, ao preco de catalogo. */
    private static QuoteLineItem linhaNaCotacao(Id cotacaoId, PricebookEntry entrada, Integer quantidade) {
        QuoteLineItem linha = new QuoteLineItem(
            QuoteId = cotacaoId,
            PricebookEntryId = entrada.Id,
            Quantity = quantidade,
            UnitPrice = entrada.UnitPrice
        );
        insert linha;
        return linha;
    }

    /** Uma proposta de N viaturas, a pronto pagamento, apresentada e aceite pelo cliente. */
    private static Quote propostaAceite(Id negocioId, PricebookEntry modelo, Integer viaturas) {
        Quote cotacao = novaCotacao(negocioId);
        linhaNaCotacao(cotacao.Id, modelo, viaturas);
        update new Quote(Id = cotacao.Id, Status = 'Presented');
        update new Quote(Id = cotacao.Id, Status = 'Accepted');
        return cotacao;
    }

    /** Uma proposta de N viaturas com o plano de manutencao para cada uma, a pronto pagamento, aceite. */
    private static Quote propostaAceiteComPlano(
        Id negocioId,
        PricebookEntry modelo,
        PricebookEntry plano,
        Integer viaturas
    ) {
        Quote cotacao = novaCotacao(negocioId);
        linhaNaCotacao(cotacao.Id, modelo, viaturas);
        linhaNaCotacao(cotacao.Id, plano, viaturas);
        update new Quote(Id = cotacao.Id, Status = 'Presented');
        update new Quote(Id = cotacao.Id, Status = 'Accepted');
        return cotacao;
    }

    /**
     * O comercial recebe os acessos pelo grupo Comercial B2B, que a Salesforce recalcula em segundo plano quando um
     * dos seus permission sets muda. Num teste nao ha segundo plano: sem isto, o acesso a um campo acabado de chegar
     * ao permission set ainda nao tinha chegado ao comercial, e o teste falhava no proprio deploy que traz o campo.
     */
    private static void recalcularOsAcessosDoComercial() {
        for (PermissionSetGroup grupo : [SELECT Id FROM PermissionSetGroup WHERE DeveloperName = 'Comercial_B2B']) {
            Test.calculatePermissionSetGroup(grupo.Id);
        }
    }

    /** O que a cotacao diz ao comercial sobre a aprovacao, lido como ele (WITH USER_MODE prova o acesso aos campos). */
    private static Quote oQueACotacaoDiz(Id cotacaoId) {
        return [
            SELECT PrecisaDeAprovacao__c, FaltaParaApresentar__c
            FROM Quote
            WHERE Id = :cotacaoId
            WITH USER_MODE
        ];
    }

    /** Uma gravacao pode ser recusada por mais de uma regra: procura a frase em todas as mensagens. */
    private static Boolean algumErroDiz(List<Database.Error> erros, String frase) {
        for (Database.Error erro : erros) {
            if (erro.getMessage().contains(frase)) {
                return true;
            }
        }
        return false;
    }

    private static String estadoDaProposta(Id negocioId) {
        return [SELECT EstadoDaProposta__c FROM Opportunity WHERE Id = :negocioId].EstadoDaProposta__c;
    }

    /**
     * As viaturas do modelo nas linhas do negocio. A aceitacao ja as escolhe;
     * uma linha que ainda esteja vazia leva uma viatura livre em stock.
     */
    private static List<Id> escolherViaturas(Id negocioId, Id modeloId, Integer quantas) {
        List<OpportunityLineItem> vazias = [
            SELECT Id
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId AND Product2Id = :modeloId AND Viatura__c = NULL
            LIMIT :quantas
        ];
        if (!vazias.isEmpty()) {
            Integer quantasVazias = vazias.size();
            List<Asset> emStock = [
                SELECT Id
                FROM Asset
                WHERE
                    Product2Id = :modeloId
                    AND EstadoDeStock__c = 'Em Stock'
                    AND Id NOT IN (
                        SELECT Viatura__c
                        FROM OpportunityLineItem
                        WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL
                    )
                LIMIT :quantasVazias
            ];
            for (Integer i = 0; i < vazias.size(); i++) {
                vazias[i].Viatura__c = emStock[i].Id;
            }
            update vazias;
        }
        List<Id> escolhidas = new List<Id>();
        for (OpportunityLineItem linha : [
            SELECT Viatura__c
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId AND Product2Id = :modeloId AND Viatura__c != NULL
            ORDER BY CreatedDate, Id
            LIMIT :quantas
        ]) {
            escolhidas.add(linha.Viatura__c);
        }
        return escolhidas;
    }

    /** Tira a viatura de uma linha do negocio, como quando o comercial a desmarca para escolher outra. */
    private static void tirarAViaturaDeUmaLinha(Id negocioId) {
        List<OpportunityLineItem> comViatura = [
            SELECT Id
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId AND Viatura__c != NULL
            LIMIT 1
        ];
        if (!comViatura.isEmpty()) {
            update new OpportunityLineItem(Id = comViatura[0].Id, Viatura__c = null);
        }
    }

    /** As viaturas do modelo em stock que nenhum negocio aberto tem. Conta-se como administrador, que os ve todos. */
    private static Integer viaturasLivres(Id modeloId) {
        return [
            SELECT COUNT()
            FROM Asset
            WHERE
                Product2Id = :modeloId
                AND EstadoDeStock__c = 'Em Stock'
                AND Id NOT IN (
                    SELECT Viatura__c
                    FROM OpportunityLineItem
                    WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL
                )
        ];
    }

    private static Id catalogoDoNegocio(Id negocioId) {
        return [SELECT Pricebook2Id FROM Opportunity WHERE Id = :negocioId].Pricebook2Id;
    }

    private static PricebookEntry planoDoCatalogo(Id catalogoId) {
        return [
            SELECT Id, UnitPrice, Product2Id
            FROM PricebookEntry
            WHERE Pricebook2Id = :catalogoId AND IsActive = TRUE AND Product2.Family = 'Planos de Manutenção'
            LIMIT 1
        ];
    }

    /** A cotacao ja apresentada tem de recusar a mudanca, e a mensagem tem de mandar fazer uma nova. */
    private static void confirmaQueFicaIgual(Boolean gravou, List<Database.Error> erros, String oQue) {
        System.assert(!gravou, oQue + ' numa proposta ja apresentada');
        System.assert(erros[0].getMessage().contains('cotação nova'), oQue + ': ' + erros);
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
