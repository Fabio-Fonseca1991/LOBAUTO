/**
 * Testa a accao "Negocios Mais Importantes" do Assistente Comercial: os
 * negocios abertos pelo valor ponderado (valor vezes probabilidade), quantos
 * vem, os que ficam de fora e o que cada linha mostra.
 *
 * Corre como a comercial de particulares, porque o agente corre como quem lhe
 * fala. Num teste, as regras de partilha por criterio nao se aplicam aos
 * registos criados no teste: por isso cada negocio e criado em nome de quem o
 * deve ver.
 */
@IsTest
private class NegociosMaisImportantesTest {
    private static User comercial(String perfil) {
        return [SELECT Id FROM User WHERE Profile.Name = :perfil AND IsActive = TRUE LIMIT 1];
    }

    private static Id tipo(SObjectType objeto, String nome) {
        return objeto.getDescribe().getRecordTypeInfosByDeveloperName().get(nome).getRecordTypeId();
    }

    /** Um negocio de particular, em Qualificacao, da comercial de particulares. */
    private static Opportunity negocio(Account cliente, String nome, Decimal valor, Decimal probabilidade) {
        return new Opportunity(
            RecordTypeId = tipo(Opportunity.SObjectType, 'Venda_B2C'),
            AccountId = cliente.Id,
            Name = nome,
            StageName = 'Qualificação',
            CloseDate = Date.today().addDays(30),
            Amount = valor,
            Probability = probabilidade,
            OwnerId = cliente.OwnerId
        );
    }

    @TestSetup
    static void criarNegocios() {
        User flavia = comercial('Comercial B2C Lobauto');
        User ricardo = comercial('Comercial B2B Lobauto');

        Account particular = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'PersonAccount'),
            LastName = 'Teste Cliente Particular',
            OwnerId = flavia.Id
        );
        Account empresa = new Account(
            RecordTypeId = tipo(Account.SObjectType, 'Business_Account'),
            Name = 'Teste Empresa do Ricardo',
            OwnerId = ricardo.Id
        );
        insert new List<Account>{ particular, empresa };

        Opportunity perdido = negocio(particular, 'Teste Perdido', 900000, 0);
        perdido.StageName = 'Perdido';
        perdido.MotivoDePerda__c = 'Preco';

        Opportunity doRicardo = new Opportunity(
            RecordTypeId = tipo(Opportunity.SObjectType, 'Frota_B2B'),
            AccountId = empresa.Id,
            Name = 'Teste Frota do Ricardo',
            StageName = 'Prospeção',
            CloseDate = Date.today().addDays(60),
            Amount = 5000000,
            Probability = 90,
            OwnerId = ricardo.Id
        );

        insert new List<Opportunity>{
            negocio(particular, 'Teste Grande Improvavel', 100000, 10),
            negocio(particular, 'Teste Medio Provavel', 50000, 90),
            negocio(particular, 'Teste Pequeno Quase Certo', 30000, 95),
            negocio(particular, 'Teste Sem Valor', null, 50),
            perdido,
            doRicardo
        };
    }

    /** A lista que a comercial de particulares recebe. Sem quantidade, vem a do agente por defeito. */
    private static String negociosVistosPelaComercial(Integer quantidade) {
        NegociosMaisImportantes.Pedido pedido = new NegociosMaisImportantes.Pedido();
        pedido.quantidade = quantidade;
        String negocios;
        System.runAs(comercial('Comercial B2C Lobauto')) {
            negocios = NegociosMaisImportantes.listar(new List<NegociosMaisImportantes.Pedido>{ pedido })[0].negocios;
        }
        return negocios;
    }

    /** Quantas linhas numeradas ("1. ...") tem a lista. */
    private static Integer linhasNumeradas(String lista) {
        Integer linhas = 0;
        for (String linha : lista.split('\n')) {
            if (linha.substringBefore('. ').isNumeric()) {
                linhas++;
            }
        }
        return linhas;
    }

    @IsTest
    static void ordenaPeloValorPonderado() {
        String negocios = negociosVistosPelaComercial(null);

        // 50 000 x 90% = 45 000; 30 000 x 95% = 28 500; 100 000 x 10% = 10 000; sem valor no fim.
        List<String> ordemEsperada = new List<String>{
            'Teste Medio Provavel',
            'Teste Pequeno Quase Certo',
            'Teste Grande Improvavel',
            'Teste Sem Valor'
        };
        Integer anterior = -1;
        for (String nome : ordemEsperada) {
            Integer posicao = negocios.indexOf(nome);
            System.assert(posicao > anterior, nome + ' esta fora de ordem ou falta. Veio: ' + negocios);
            anterior = posicao;
        }
    }

    @IsTest
    static void respeitaAQuantidadePedida() {
        String negocios = negociosVistosPelaComercial(2);

        System.assertEquals(2, linhasNumeradas(negocios), 'Pediram-se dois negocios. Veio: ' + negocios);
        System.assert(!negocios.contains('Teste Grande Improvavel'), 'O terceiro ja nao cabe. Veio: ' + negocios);
    }

    @IsTest
    static void deixaDeForaOsNegociosFechados() {
        String negocios = negociosVistosPelaComercial(null);

        System.assert(!negocios.contains('Teste Perdido'), 'Um negocio perdido ja esta fechado. Veio: ' + negocios);
    }

    @IsTest
    static void soMostraOsNegociosQueOUtilizadorVe() {
        String negocios = negociosVistosPelaComercial(null);

        System.assert(
            !negocios.contains('Teste Frota do Ricardo'),
            'O negocio do comercial de frotas nao e visivel para a comercial de particulares. Veio: ' + negocios
        );
    }

    @IsTest
    static void cadaLinhaMostraEtapaEProbabilidade() {
        String negocios = negociosVistosPelaComercial(null);

        String linha = negocios.substringAfter('Teste Medio Provavel').substringBefore('\n');
        System.assert(linha.contains('Qualificação'), 'A linha diz a etapa. Veio: ' + linha);
        System.assert(linha.contains('90%'), 'A linha diz a probabilidade. Veio: ' + linha);
        System.assert(linha.contains('Teste Cliente Particular'), 'A linha diz o cliente. Veio: ' + linha);
    }

    @IsTest
    static void semNegociosDizQueNaoHa() {
        delete [SELECT Id FROM Opportunity];

        System.assertEquals('Não há negócios abertos.', negociosVistosPelaComercial(null));
    }
}
