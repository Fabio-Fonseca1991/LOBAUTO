/**
 * Testa a accao "Enviar o CPCV ao cliente" (botao Enviar CPCV do negocio):
 * envia o email do CPCV com o PDF do contrato mais recente em anexo, ou diz
 * porque nao o pode enviar. Num particular vai para o email da conta; numa
 * frota, para o contacto principal do negocio.
 *
 * Corre como o comercial do negocio, que e quem carrega no botao. Num teste
 * nenhum email sai de facto: conta-se o envio com Limits.
 */
@IsTest
private class EnviarCpcvTest {
    private static User comercialB2C() {
        return [SELECT Id FROM User WHERE Profile.Name = 'Comercial B2C Lobauto' AND IsActive = TRUE LIMIT 1];
    }

    private static User comercialB2B() {
        return [SELECT Id FROM User WHERE Profile.Name = 'Comercial B2B Lobauto' AND IsActive = TRUE LIMIT 1];
    }

    private static Id tipo(SObjectType objeto, String nome) {
        return objeto.getDescribe().getRecordTypeInfosByDeveloperName().get(nome).getRecordTypeId();
    }

    /** Um negocio de particular da comercial, com cliente que tem (ou nao) email. */
    private static Opportunity negocio(String nome, String emailDoCliente) {
        Account cliente = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'PersonAccount'),
            LastName = 'Cliente ' + nome,
            PersonEmail = emailDoCliente,
            OwnerId = comercialB2C().Id
        );
        insert cliente;
        Opportunity novo = new Opportunity(
            RecordTypeId = tipo(Opportunity.SObjectType, 'Venda_B2C'),
            AccountId = cliente.Id,
            Name = nome,
            StageName = 'Negociação',
            CloseDate = Date.today().addDays(10),
            OwnerId = cliente.OwnerId
        );
        insert novo;
        return novo;
    }

    /**
     * Um negocio de frota do comercial B2B, com a modalidade de pagamento dada e,
     * se houver email, um contacto principal da empresa com esse email.
     */
    private static Opportunity negocioDeFrota(String nome, String modalidade, String emailDoContacto) {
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
        if (emailDoContacto != null) {
            Contact contacto = new Contact(
                AccountId = empresa.Id,
                FirstName = 'Gestor',
                LastName = 'de Frota',
                Email = emailDoContacto,
                OwnerId = ricardo
            );
            insert contacto;
            insert new OpportunityContactRole(OpportunityId = novo.Id, ContactId = contacto.Id, IsPrimary = true);
        }
        return novo;
    }

    /** Um PDF no negocio, com o nome que o CPCV automatico lhe da. */
    private static void ficheiro(Opportunity negocio, String titulo) {
        insert new ContentVersion(
            Title = titulo,
            PathOnClient = titulo + '.pdf',
            VersionData = Blob.valueOf('PDF de teste'),
            FirstPublishLocationId = negocio.Id
        );
    }

    private static List<EnviarCpcv.Pedido> pedido(Id negocio) {
        EnviarCpcv.Pedido pedido = new EnviarCpcv.Pedido();
        pedido.negocio = negocio;
        return new List<EnviarCpcv.Pedido>{ pedido };
    }

    private static String enviarComoOComercialB2B(Opportunity negocio) {
        String resultado;
        System.runAs(comercialB2B()) {
            resultado = EnviarCpcv.enviar(pedido(negocio.Id))[0].resultado;
        }
        return resultado;
    }

    private static String enviarComoAComercial(Opportunity negocio) {
        String resultado;
        System.runAs(comercialB2C()) {
            resultado = EnviarCpcv.enviar(pedido(negocio.Id))[0].resultado;
        }
        return resultado;
    }

    @IsTest
    static void enviaOEmailComOCpcv() {
        Opportunity venda = negocio('Teste Envio', 'cliente.teste@exemplo-lobauto.pt');
        ficheiro(venda, 'CPCV — Teste Envio — 2026-10-07');

        String resultado;
        Integer emailsEnviados;
        System.runAs(comercialB2C()) {
            resultado = EnviarCpcv.enviar(pedido(venda.Id))[0].resultado;
            emailsEnviados = Limits.getEmailInvocations();
        }

        System.assertEquals(1, emailsEnviados, 'Envia um email. Resultado: ' + resultado);
        System.assert(resultado.startsWith('Enviado para cliente.teste@exemplo-lobauto.pt'), resultado);
        System.assert(resultado.contains('CPCV — Teste Envio — 2026-10-07'), 'Diz que PDF foi: ' + resultado);
    }

    @IsTest
    static void anexaOCpcvMaisRecente() {
        Opportunity venda = negocio('Teste Recente', 'cliente.recente@exemplo-lobauto.pt');
        ficheiro(venda, 'CPCV — Teste Recente — 2026-10-01');
        ficheiro(venda, 'CPCV — Teste Recente — 2026-10-07');

        String resultado = enviarComoAComercial(venda);

        System.assert(resultado.contains('2026-10-07'), 'Vai o CPCV mais recente. Resultado: ' + resultado);
    }

    @IsTest
    static void semCpcvNaoEnvia() {
        Opportunity venda = negocio('Teste Sem CPCV', 'cliente.sem@exemplo-lobauto.pt');
        ficheiro(venda, 'Outro documento');

        System.assertEquals(
            'Ainda não há CPCV neste negócio: o PDF é gerado quando o negócio passa a CPCV.',
            enviarComoAComercial(venda)
        );
    }

    @IsTest
    static void semEmailDoClienteNaoEnvia() {
        Opportunity venda = negocio('Teste Sem Email', null);
        ficheiro(venda, 'CPCV — Teste Sem Email — 2026-10-07');

        System.assertEquals(
            'O cliente não tem email na conta: acrescente-o e volte a enviar.',
            enviarComoAComercial(venda)
        );
    }

    @IsTest
    static void numaFrotaEnviaAoContactoPrincipal() {
        Opportunity frota = negocioDeFrota('Teste Frota Compra', 'Pronto pagamento', 'gestor@exemplo-lobauto.pt');
        ficheiro(frota, 'CPCV — Teste Frota Compra — 2026-10-07');

        String resultado;
        Integer emailsEnviados;
        System.runAs(comercialB2B()) {
            resultado = EnviarCpcv.enviar(pedido(frota.Id))[0].resultado;
            emailsEnviados = Limits.getEmailInvocations();
        }

        System.assertEquals(1, emailsEnviados, 'Envia um email. Resultado: ' + resultado);
        System.assert(resultado.startsWith('Enviado para gestor@exemplo-lobauto.pt'), resultado);
        System.assert(resultado.contains('CPCV — Teste Frota Compra'), resultado);
    }

    @IsTest
    static void numaFrotaEmLeasingEnviaOContratoDeLeasing() {
        Opportunity frota = negocioDeFrota('Teste Frota Leasing', 'Leasing', 'leasing@exemplo-lobauto.pt');
        // Um CPCV antigo, de quando a frota ainda era a pronto, nao e o que vai.
        ficheiro(frota, 'CPCV — Teste Frota Leasing — 2026-10-01');
        ficheiro(frota, 'Contrato de Leasing — Teste Frota Leasing — 2026-10-07');

        String resultado = enviarComoOComercialB2B(frota);

        System.assert(resultado.contains('Contrato de Leasing — Teste Frota Leasing'), resultado);
    }

    @IsTest
    static void numaFrotaEmLeasingSemContratoDizQualFalta() {
        Opportunity frota = negocioDeFrota('Teste Frota Sem Contrato', 'Leasing', 'sem@exemplo-lobauto.pt');
        ficheiro(frota, 'CPCV — Teste Frota Sem Contrato — 2026-10-01');

        System.assertEquals(
            'Ainda não há Contrato de Leasing neste negócio: o PDF é gerado quando o negócio passa a CPCV.',
            enviarComoOComercialB2B(frota)
        );
    }

    @IsTest
    static void numaFrotaSemContactoPrincipalNaoEnvia() {
        Opportunity frota = negocioDeFrota('Teste Frota Sem Contacto', 'Pronto pagamento', null);
        ficheiro(frota, 'CPCV — Teste Frota Sem Contacto — 2026-10-07');

        System.assertEquals(
            'O negócio não tem contacto principal: acrescente-o em Contact Roles (marcado como Primary) e volte a enviar.',
            enviarComoOComercialB2B(frota)
        );
    }
}
