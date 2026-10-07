/**
 * Testa a accao "Estado do Negocio" do Assistente Comercial, que responde a
 * "o que falta para fechar este negocio?": procura o negocio aberto pelo nome
 * do negocio ou do cliente e diz a etapa e o que falta para o CPCV.
 *
 * Corre como a comercial de particulares, porque o agente corre como quem lhe
 * fala. Num teste, as regras de partilha por criterio nao se aplicam aos
 * registos criados no teste: por isso cada negocio e criado em nome de quem o
 * deve ver.
 */
@IsTest
private class EstadoDoNegocioTest {
    private static User comercial(String perfil) {
        return [SELECT Id FROM User WHERE Profile.Name = :perfil AND IsActive = TRUE LIMIT 1];
    }

    private static Id tipo(SObjectType objeto, String nome) {
        return objeto.getDescribe().getRecordTypeInfosByDeveloperName().get(nome).getRecordTypeId();
    }

    private static Opportunity negocio(Account cliente, String nome) {
        return new Opportunity(
            RecordTypeId = tipo(Opportunity.SObjectType, 'Venda_B2C'),
            AccountId = cliente.Id,
            Name = nome,
            StageName = 'Qualificação',
            CloseDate = Date.today().addDays(30),
            Amount = 45000,
            OwnerId = cliente.OwnerId
        );
    }

    @TestSetup
    static void criarNegocios() {
        User flavia = comercial('Comercial B2C Lobauto');
        User ricardo = comercial('Comercial B2B Lobauto');

        Account particular = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'PersonAccount'),
            LastName = 'Teste Cliente Unico',
            OwnerId = flavia.Id
        );
        Account empresa = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'Business_Account'),
            Name = 'Teste Empresa do Ricardo',
            OwnerId = ricardo.Id
        );
        insert new List<Account>{ particular, empresa };

        Opportunity perdido = negocio(particular, 'Teste Perdido Antigo');
        perdido.StageName = 'Perdido';
        perdido.MotivoDePerda__c = 'Preco';

        insert new List<Opportunity>{
            negocio(particular, 'Teste GLE Unico'),
            negocio(particular, 'Teste Frescos Classe B'),
            negocio(particular, 'Teste Frescos Classe C'),
            negocio(particular, 'Teste Viana'),
            negocio(particular, 'Teste Viana Norte'),
            perdido,
            new Opportunity(
                RecordTypeId = tipo(Opportunity.SObjectType, 'Frota_B2B'),
                AccountId = empresa.Id,
                Name = 'Teste Segredo do Ricardo',
                StageName = 'Prospeção',
                CloseDate = Date.today().addDays(60),
                OwnerId = ricardo.Id
            )
        };
    }

    /** O que a comercial de particulares recebe quando pergunta pelo negocio. */
    private static String estadoVistoPelaComercial(String negocio) {
        EstadoDoNegocio.Pedido pedido = new EstadoDoNegocio.Pedido();
        pedido.negocio = negocio;
        String estado;
        System.runAs(comercial('Comercial B2C Lobauto')) {
            estado = EstadoDoNegocio.consultar(new List<EstadoDoNegocio.Pedido>{ pedido })[0].estado;
        }
        return estado;
    }

    @IsTest
    static void umNegocioDizAEtapaEOQueFaltaParaOCpcv() {
        String estado = estadoVistoPelaComercial('GLE Unico');

        System.assert(estado.contains('Teste GLE Unico'), 'Diz de que negocio fala. Veio: ' + estado);
        System.assert(estado.contains('Etapa: Qualificação'), 'Diz a etapa. Veio: ' + estado);
        System.assert(
            estado.contains('Falta para o CPCV: Escolher a viatura'),
            'Diz o que falta, como o campo Falta para o CPCV. Veio: ' + estado
        );
    }

    @IsTest
    static void procuraTambemPeloNomeDoCliente() {
        String estado = estadoVistoPelaComercial('Teste Cliente Unico');

        System.assert(
            estado.contains('Encontrei'),
            'O cliente tem varios negocios: lista-os para o utilizador escolher. Veio: ' + estado
        );
        System.assert(estado.contains('Teste GLE Unico'), 'Os negocios do cliente aparecem. Veio: ' + estado);
    }

    @IsTest
    static void variosNegociosListaOsCandidatos() {
        String estado = estadoVistoPelaComercial('Frescos');

        System.assert(estado.contains('Encontrei 2 negócios abertos'), 'Diz quantos encontrou. Veio: ' + estado);
        System.assert(estado.contains('Teste Frescos Classe B'), 'Lista o primeiro. Veio: ' + estado);
        System.assert(estado.contains('Teste Frescos Classe C'), 'Lista o segundo. Veio: ' + estado);
        System.assert(!estado.contains('Falta para o CPCV'), 'Ainda nao escolheu: nao da o detalhe. Veio: ' + estado);
    }

    @IsTest
    static void oNomeExatoGanhaAosParecidos() {
        String estado = estadoVistoPelaComercial('teste viana');

        System.assert(estado.contains('Etapa:'), 'O nome exato chega para escolher o negocio. Veio: ' + estado);
        System.assert(!estado.contains('Teste Viana Norte'), 'O parecido fica de fora. Veio: ' + estado);
    }

    @IsTest
    static void semResultadoDizQueNaoEncontrou() {
        System.assertEquals(
            'Não encontrei nenhum negócio aberto com "Inexistente".',
            estadoVistoPelaComercial('Inexistente')
        );
    }

    @IsTest
    static void naoEncontraNegociosFechados() {
        System.assertEquals(
            'Não encontrei nenhum negócio aberto com "Perdido Antigo".',
            estadoVistoPelaComercial('Perdido Antigo')
        );
    }

    @IsTest
    static void naoEncontraNegociosQueOUtilizadorNaoVe() {
        System.assertEquals(
            'Não encontrei nenhum negócio aberto com "Segredo do Ricardo".',
            estadoVistoPelaComercial('Segredo do Ricardo')
        );
    }

    @IsTest
    static void semNomePedeONome() {
        System.assertEquals('Diz-me o nome do negócio ou do cliente.', estadoVistoPelaComercial('  '));
    }

    @IsTest
    static void umNegocioJaEmCpcvSoFaltaAssinar() {
        String explicacao = EstadoDoNegocio.explicarOQueFalta('—');

        System.assert(
            explicacao.contains('já está em CPCV'),
            'O campo mostra um traco quando o negocio ja esta em CPCV: explica-se. Veio: ' + explicacao
        );
    }

    @IsTest
    static void oQueFaltaPassaTalComoOCampoODiz() {
        System.assertEquals('Valor do sinal.', EstadoDoNegocio.explicarOQueFalta('Valor do sinal.'));
    }
}
