@IsTest
private class LobautoQuotePdfGeneratorTest {
    private static Id tipoDeRegisto(SObjectType objecto, String nomeApi) {
        return objecto.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    // Uma cotacao so se cria num negocio de frota em Proposta / Cotacao
    // (regra Cotacao_so_na_proposta_da_frota), por isso o teste monta um.
    private static Quote propostaDeTeste() {
        Account empresa = new Account(
            Name = 'Teste Proposta - empresa',
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );
        insert empresa;

        Opportunity negocio = new Opportunity(
            Name = 'Teste Proposta - frota',
            AccountId = empresa.Id,
            RecordTypeId = tipoDeRegisto(Opportunity.SObjectType, 'Frota_B2B'),
            StageName = 'Proposta / Cotação',
            CloseDate = Date.today().addDays(30)
        );
        insert negocio;

        Quote proposta = new Quote(Name = 'Teste Proposta', OpportunityId = negocio.Id);
        insert proposta;
        return proposta;
    }

    @IsTest
    static void naoRebentaAoGerarOPdf() {
        Quote proposta = propostaDeTeste();

        Test.startTest();
        LobautoQuotePdfGenerator.generatePdfs(new List<Id>{ proposta.Id });
        Test.stopTest();

        // getContentAsPDF nao renderiza a serio em contexto de teste, mas o
        // job tem de correr e terminar sem excepcao por apanhar.
        List<AsyncApexJob> jobs = [
            SELECT Status
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'LobautoQuotePdfGenerator'
        ];
        System.assertEquals(1, jobs.size(), 'Devia ter corrido exactamente um job');
        System.assertEquals('Completed', jobs[0].Status, 'O job tem de terminar sem excepcao por apanhar');
    }

    @IsTest
    static void constroiEGravaOFicheiroDaProposta() {
        Quote proposta = propostaDeTeste();
        Blob pdfDeMentira = Blob.valueOf('%PDF-1.4 conteudo de teste');

        Test.startTest();
        ContentVersion versao = LobautoQuotePdfGenerator.buildContentVersion(proposta, pdfDeMentira);
        insert versao;
        Test.stopTest();

        ContentVersion gravada = [
            SELECT Title, FirstPublishLocationId
            FROM ContentVersion
            WHERE Id = :versao.Id
        ];
        System.assertEquals(proposta.Id, gravada.FirstPublishLocationId, 'O ficheiro tem de ficar preso a Quote');
        System.assert(gravada.Title.startsWith('Proposta'), 'O titulo tem de identificar que e uma proposta');
    }

    @IsTest
    static void naoEnfileiraNadaComUmaListaVazia() {
        Test.startTest();
        LobautoQuotePdfGenerator.generatePdfs(new List<Id>());
        Test.stopTest();

        List<AsyncApexJob> jobs = [
            SELECT Status
            FROM AsyncApexJob
            WHERE ApexClass.Name = 'LobautoQuotePdfGenerator'
        ];
        System.assertEquals(0, jobs.size(), 'Uma lista vazia nao deve enfileirar trabalho nenhum');
    }
}
