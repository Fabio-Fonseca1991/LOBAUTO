/**
 * Testa a accao "Leads Mais Importantes" do Assistente Comercial: a ordem
 * (temperatura, prazo de decisao, orcamento), quantas vem, as que ficam de
 * fora e o que cada linha explica.
 *
 * Corre como a comercial de particulares, porque o agente corre como quem lhe
 * fala. Num teste, as regras de partilha por criterio nao se aplicam aos
 * registos criados no teste: por isso cada lead e criada em nome de quem a
 * deve ver.
 */
@IsTest
private class LeadsMaisImportantesTest {
    private static User comercial(String perfil) {
        return [SELECT Id FROM User WHERE Profile.Name = :perfil AND IsActive = TRUE LIMIT 1];
    }

    private static Id tipoDeLead(String nome) {
        return Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName().get(nome).getRecordTypeId();
    }

    /** Uma lead de particular da comercial de particulares. */
    private static Lead lead(String nome, String temperatura, String prazo, Decimal orcamento) {
        return new Lead(
            RecordTypeId = tipoDeLead('Particular_B2C'),
            LastName = nome,
            Rating = temperatura,
            PrazoDeDecisao__c = prazo,
            OrcamentoEstimado__c = orcamento,
            LeadSource = 'Phone Inquiry',
            OwnerId = comercial('Comercial B2C Lobauto').Id
        );
    }

    /** Leads de teste parecidas entre si: as regras de duplicados avisam, mas nao impedem de as criar. */
    private static void gravar(List<Lead> leads) {
        Database.DMLOptions semDuplicados = new Database.DMLOptions();
        semDuplicados.DuplicateRuleHeader.AllowSave = true;
        for (Database.SaveResult gravou : Database.insert(leads, semDuplicados)) {
            System.assert(gravou.isSuccess(), 'Nao foi possivel criar as leads de teste: ' + gravou.getErrors());
        }
    }

    @TestSetup
    static void criarLeads() {
        Lead perdida = lead('Teste Perdida', 'Hot', 'Imediato', 2000000);
        perdida.Status = 'Closed - Not Converted';

        Lead doRicardo = new Lead(
            RecordTypeId = tipoDeLead('Empresa_B2B'),
            LastName = 'Teste Do Ricardo',
            Company = 'Teste Empresa do Ricardo',
            Rating = 'Hot',
            PrazoDeDecisao__c = 'Imediato',
            OrcamentoEstimado__c = 1000000,
            LeadSource = 'Partner Referral',
            OwnerId = comercial('Comercial B2B Lobauto').Id
        );

        gravar(
            new List<Lead>{
                lead('Teste Morna Imediata Pequena', 'Warm', 'Imediato', 90000),
                lead('Teste Quente Tres Meses', 'Hot', '1 a 3 meses', 50000),
                lead('Teste Morna Imediata Grande', 'Warm', 'Imediato', 120000),
                lead('Teste Fria Imediata', 'Cold', 'Imediato', 500000),
                lead('Teste Sem Classificacao', null, 'Imediato', 900000),
                perdida,
                doRicardo
            }
        );
    }

    /** A lista que a comercial de particulares recebe. Sem quantidade, vem a do agente por defeito. */
    private static String leadsVistasPelaComercial(Integer quantidade) {
        LeadsMaisImportantes.Pedido pedido = new LeadsMaisImportantes.Pedido();
        pedido.quantidade = quantidade;
        String leads;
        System.runAs(comercial('Comercial B2C Lobauto')) {
            leads = LeadsMaisImportantes.listar(new List<LeadsMaisImportantes.Pedido>{ pedido })[0].leads;
        }
        return leads;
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
    static void ordenaPorTemperaturaDepoisPrazoDepoisOrcamento() {
        String leads = leadsVistasPelaComercial(null);

        List<String> ordemEsperada = new List<String>{
            'Teste Quente Tres Meses',
            'Teste Morna Imediata Grande',
            'Teste Morna Imediata Pequena',
            'Teste Fria Imediata',
            'Teste Sem Classificacao'
        };
        Integer anterior = -1;
        for (String nome : ordemEsperada) {
            Integer posicao = leads.indexOf(nome);
            System.assert(posicao > anterior, nome + ' esta fora de ordem ou falta. Veio: ' + leads);
            anterior = posicao;
        }
    }

    @IsTest
    static void mostraDezPorDefeito() {
        List<Lead> maisLeads = new List<Lead>();
        for (Integer i = 1; i <= 8; i++) {
            maisLeads.add(lead('Teste Extra ' + i, 'Cold', 'Mais de 6 meses', 1000 * i));
        }
        gravar(maisLeads);

        String leads = leadsVistasPelaComercial(null);

        System.assertEquals(10, linhasNumeradas(leads), 'Sem quantidade pedida vem dez leads. Veio: ' + leads);
    }

    @IsTest
    static void respeitaAQuantidadePedida() {
        String leads = leadsVistasPelaComercial(2);

        System.assertEquals(2, linhasNumeradas(leads), 'Pediram-se duas leads. Veio: ' + leads);
        System.assert(leads.contains('Teste Quente Tres Meses'), 'A primeira e a quente. Veio: ' + leads);
        System.assert(!leads.contains('Teste Morna Imediata Pequena'), 'A terceira ja nao cabe. Veio: ' + leads);
    }

    @IsTest
    static void deixaDeForaAsLeadsPerdidas() {
        String leads = leadsVistasPelaComercial(null);

        System.assert(!leads.contains('Teste Perdida'), 'Uma lead perdida ja nao e para trabalhar. Veio: ' + leads);
    }

    @IsTest
    static void soMostraAsLeadsQueOUtilizadorVe() {
        String leads = leadsVistasPelaComercial(null);

        System.assert(
            !leads.contains('Teste Do Ricardo'),
            'A lead do comercial de frotas nao e visivel para a comercial de particulares. Veio: ' + leads
        );
    }

    @IsTest
    static void cadaLinhaExplicaAPosicao() {
        String leads = leadsVistasPelaComercial(null);

        String linha = leads.substringAfter('Teste Quente Tres Meses').substringBefore('\n');
        System.assert(linha.contains('Hot'), 'A linha diz a temperatura. Veio: ' + linha);
        System.assert(linha.contains('1 a 3 meses'), 'A linha diz o prazo de decisao. Veio: ' + linha);
        System.assert(linha.contains('particular'), 'A linha diz se e particular ou frota. Veio: ' + linha);
    }

    @IsTest
    static void semLeadsDizQueNaoHa() {
        delete [SELECT Id FROM Lead];

        System.assertEquals('Não há leads abertas.', leadsVistasPelaComercial(null));
    }
}
