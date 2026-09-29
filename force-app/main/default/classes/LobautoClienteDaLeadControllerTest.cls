/**
 * Testa o cartao "Ja e cliente?" da lead de frota: pela empresa da lead
 * encontra a conta da Lobauto e o que ela ja tem (negocios, viaturas e
 * contratos de manutencao), ou nada quando a empresa ainda nao e cliente.
 */
@IsTest
private class LobautoClienteDaLeadControllerTest {
    private static final String EMPRESA = 'Teste Cliente de Frota, Lda.';

    private static Id tipoDeRegisto(SObjectType objecto, String nomeApi) {
        return objecto.getDescribe().getRecordTypeInfosByDeveloperName().get(nomeApi).getRecordTypeId();
    }

    @TestSetup
    static void criarCliente() {
        Account conta = new Account(
            Name = EMPRESA,
            RecordTypeId = tipoDeRegisto(Account.SObjectType, 'Business_Account')
        );
        insert conta;

        insert new Opportunity(
            Name = 'Teste - frota de carrinhas',
            AccountId = conta.Id,
            RecordTypeId = tipoDeRegisto(Opportunity.SObjectType, 'Frota_B2B'),
            StageName = 'Análise de Necessidades',
            CloseDate = Date.today().addDays(30)
        );

        ServiceContract contrato = new ServiceContract(
            Name = 'Teste - manutencao da frota',
            AccountId = conta.Id,
            StartDate = Date.today().addYears(-1),
            Term = 48
        );
        insert contrato;

        insert new Asset(
            Name = 'Teste Vito - TC-00-01',
            AccountId = conta.Id,
            Matricula__c = 'TC-00-01',
            EstadoDeStock__c = 'Vendido',
            PurchaseDate = Date.today().addYears(-1),
            ContratoFrota__c = contrato.Id
        );
    }

    @IsTest
    static void encontraAContaComONegocioAViaturaEOContrato() {
        LobautoClienteDaLeadController.Cliente cliente = LobautoClienteDaLeadController.getCliente(EMPRESA);

        System.assertEquals(EMPRESA, cliente.nomeDaConta, 'A conta e a da empresa da lead');
        System.assertEquals(1, cliente.negocios.size(), 'Mostra o negocio que a empresa ja tem');
        System.assertEquals(1, cliente.contratos.size(), 'Mostra o contrato de manutencao');
        System.assertEquals('TC-00-01', cliente.viaturas[0].Matricula__c, 'Mostra a viatura que a empresa ja tem');
        System.assertEquals(
            cliente.contratos[0].EndDate,
            cliente.viaturas[0].ContratoFrota__r.EndDate,
            'A viatura mostra quando acaba o contrato dela'
        );
    }

    @IsTest
    static void umaEmpresaNovaNaoTemConta() {
        System.assertEquals(
            null,
            LobautoClienteDaLeadController.getCliente('Empresa Que Ainda Nao E Cliente, Lda.'),
            'Sem conta com o nome da empresa, o cartao diz que e uma empresa nova'
        );
    }

    @IsTest
    static void semEmpresaNaoProcuraNada() {
        System.assertEquals(null, LobautoClienteDaLeadController.getCliente(null));
        System.assertEquals(null, LobautoClienteDaLeadController.getCliente('   '));
    }
}
