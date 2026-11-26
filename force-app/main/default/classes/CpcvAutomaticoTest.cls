/**
 * Testa o trabalho em fila que guarda o CPCV (ou o Contrato de Leasing ou de
 * Renting) em PDF nos ficheiros do negocio.
 *
 * Corre como o comercial do negocio, que e quem o passa para a fase CPCV. Num
 * teste a plataforma nao desenha paginas em PDF: o ficheiro leva um texto no
 * lugar do contrato, e o que se testa e onde ele fica guardado.
 */
@IsTest
private class CpcvAutomaticoTest {
    private static User comercialB2B() {
        return UtilizadoresDeTeste.comPerfil('Comercial B2B Lobauto');
    }

    private static Id tipo(SObjectType objeto, String nome) {
        return objeto.getDescribe().getRecordTypeInfosByDeveloperName().get(nome).getRecordTypeId();
    }

    /** Um negocio de frota do comercial B2B, com a modalidade de pagamento dada. */
    private static Opportunity negocioDeFrota(String nome, String modalidade) {
        Id ricardo = comercialB2B().Id;
        Account empresa = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'Business_Account'),
            Name = 'Empresa ' + nome,
            OwnerId = ricardo
        );
        insert empresa;
        Opportunity novo = new Opportunity(
            RecordTypeId = tipo(Opportunity.SObjectType, 'Frota_B2B'),
            AccountId = empresa.Id,
            Name = nome,
            StageName = 'Negociação',
            ModalidadeDeFinanciamento__c = modalidade,
            CloseDate = Date.today().addDays(10),
            OwnerId = ricardo
        );
        insert novo;
        return novo;
    }

    private static void gerarComoOComercial(Opportunity negocio) {
        System.runAs(comercialB2B()) {
            new CpcvAutomatico.Gerador(negocio.Id).execute(null);
        }
    }

    private static List<ContentDocumentLink> ficheirosDe(Opportunity negocio) {
        return [
            SELECT ContentDocumentId, ContentDocument.Title, ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :negocio.Id
        ];
    }

    @IsTest
    static void guardaOCpcvNosFicheirosDoNegocio() {
        Opportunity negocio = negocioDeFrota('Frota a pronto', 'Pronto pagamento');

        Test.startTest();
        gerarComoOComercial(negocio);
        Test.stopTest();

        List<ContentDocumentLink> ficheiros = ficheirosDe(negocio);
        Assert.areEqual(1, ficheiros.size(), 'O negócio fica com um ficheiro.');
        Assert.isTrue(ficheiros[0].ContentDocument.Title.startsWith('CPCV — Frota a pronto — '), ficheiros[0].ContentDocument.Title);
    }

    @IsTest
    static void voltarAEntrarNoMesmoDiaGuardaUmaVersaoNovaDoMesmoFicheiro() {
        Opportunity negocio = negocioDeFrota('Frota que volta atras', 'Pronto pagamento');
        gerarComoOComercial(negocio);
        Id primeiraVersao = ficheirosDe(negocio)[0].ContentDocument.LatestPublishedVersionId;

        Test.startTest();
        gerarComoOComercial(negocio);
        Test.stopTest();

        List<ContentDocumentLink> ficheiros = ficheirosDe(negocio);
        Assert.areEqual(1, ficheiros.size(), 'Continua a haver um só ficheiro.');
        List<ContentVersion> versoes = [
            SELECT Id, IsLatest
            FROM ContentVersion
            WHERE ContentDocumentId = :ficheiros[0].ContentDocumentId
        ];
        Assert.areEqual(2, versoes.size(), 'O ficheiro tem duas versões.');
        Assert.areNotEqual(
            primeiraVersao,
            ficheiros[0].ContentDocument.LatestPublishedVersionId,
            'A versão mais recente é a nova: é a que o botão Enviar CPCV anexa.'
        );
    }

    @IsTest
    static void numLeasingOFicheiroEOContratoDeLeasing() {
        Opportunity negocio = negocioDeFrota('Frota em leasing', 'Leasing');

        Test.startTest();
        gerarComoOComercial(negocio);
        Test.stopTest();

        List<ContentDocumentLink> ficheiros = ficheirosDe(negocio);
        Assert.areEqual(1, ficheiros.size(), 'O negócio fica com um ficheiro.');
        Assert.isTrue(
            ficheiros[0].ContentDocument.Title.startsWith('Contrato de Leasing — Frota em leasing — '),
            ficheiros[0].ContentDocument.Title
        );
    }
}
