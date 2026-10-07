/**
 * Accao "Proximos Test Drives" do Assistente Comercial: os test drives
 * marcados a partir de hoje, o mais proximo primeiro.
 *
 * Junta os test drives de duas origens: as leads ainda abertas (nao
 * convertidas e nao perdidas) e os negocios ainda abertos. Uma lead
 * convertida ja nao conta, porque o test drive dela passou para o negocio.
 *
 * Os test drives sao dos particulares: so os le quem pode ler a data do test
 * drive. Quem nao pode (o comercial de frotas) recebe uma frase a dizer porque,
 * em vez de um erro. As consultas correm WITH USER_MODE: o agente corre como
 * quem lhe fala e so ve o que essa pessoa ve.
 */
public with sharing class ProximosTestDrives {
    public static final Integer QUANTIDADE_POR_DEFEITO = 5;
    private static final String PERDIDA = 'Closed - Not Converted';

    /** Um test drive: o dia, quem vem, o modelo e o comercial. */
    public class TestDrive implements Comparable {
        public Date dia;
        public String quem;
        public String modelo;
        public String comercial;

        /** Primeiro o dia mais proximo; no mesmo dia, por ordem alfabetica. */
        public Integer compareTo(Object outro) {
            TestDrive outroTestDrive = (TestDrive) outro;
            if (dia != outroTestDrive.dia) {
                return dia < outroTestDrive.dia ? -1 : 1;
            }
            return quem.compareTo(outroTestDrive.quem);
        }
    }

    @InvocableMethod(
        label='Próximos Test Drives'
        description='Devolve os próximos test drives marcados, a partir de hoje e pela data, de leads e de negócios abertos, com quem vem, o modelo e o comercial.'
    )
    public static List<Resposta> listar(List<Pedido> pedidos) {
        // Uma so consulta por origem serve todos os pedidos: chega a do pedido maior.
        Integer maiorPedido = 0;
        for (Pedido pedido : pedidos) {
            maiorPedido = Math.max(maiorPedido, quantidadePedida(pedido));
        }

        Boolean leLeads =
            podeLer(Lead.SObjectType, Lead.DataTestDrive__c) && podeLer(Lead.SObjectType, Lead.ModeloDeInteresse__c);
        Boolean leNegocios =
            podeLer(Opportunity.SObjectType, Opportunity.DataTestDrive__c) &&
            podeLer(Opportunity.SObjectType, Opportunity.ModeloDeInteresse__c);

        List<TestDrive> testDrives = new List<TestDrive>();
        if (leLeads) {
            testDrives.addAll(dasLeads(maiorPedido));
        }
        if (leNegocios) {
            testDrives.addAll(dosNegocios(maiorPedido));
        }
        testDrives.sort();

        List<Resposta> respostas = new List<Resposta>();
        for (Pedido pedido : pedidos) {
            Resposta resposta = new Resposta();
            if (!leLeads && !leNegocios) {
                resposta.testDrives = 'Os test drives são marcados pelos comerciais de particulares e não tens acesso a eles.';
            } else {
                resposta.testDrives = texto(testDrives, quantidadePedida(pedido));
            }
            respostas.add(resposta);
        }
        return respostas;
    }

    private static Integer quantidadePedida(Pedido pedido) {
        return FormatoDoAssistente.quantidade(pedido.quantidade, QUANTIDADE_POR_DEFEITO);
    }

    private static List<TestDrive> dasLeads(Integer quantos) {
        List<TestDrive> testDrives = new List<TestDrive>();
        for (Lead lead : [
            SELECT Name, DataTestDrive__c, ModeloDeInteresse__r.Name, Owner.Name
            FROM Lead
            WHERE IsConverted = FALSE AND Status != :PERDIDA AND DataTestDrive__c >= TODAY
            WITH USER_MODE
            ORDER BY DataTestDrive__c ASC
            LIMIT :quantos
        ]) {
            testDrives.add(
                novoTestDrive(
                    lead.DataTestDrive__c,
                    lead.Name + ' (lead)',
                    lead.ModeloDeInteresse__r?.Name,
                    lead.Owner.Name
                )
            );
        }
        return testDrives;
    }

    private static List<TestDrive> dosNegocios(Integer quantos) {
        List<TestDrive> testDrives = new List<TestDrive>();
        for (Opportunity negocio : [
            SELECT Name, Account.Name, DataTestDrive__c, ModeloDeInteresse__r.Name, Owner.Name
            FROM Opportunity
            WHERE IsClosed = FALSE AND DataTestDrive__c >= TODAY
            WITH USER_MODE
            ORDER BY DataTestDrive__c ASC
            LIMIT :quantos
        ]) {
            String quem = negocio.Account.Name + ' (negócio "' + negocio.Name + '")';
            testDrives.add(
                novoTestDrive(negocio.DataTestDrive__c, quem, negocio.ModeloDeInteresse__r?.Name, negocio.Owner.Name)
            );
        }
        return testDrives;
    }

    private static TestDrive novoTestDrive(Date dia, String quem, String modelo, String comercial) {
        TestDrive testDrive = new TestDrive();
        testDrive.dia = dia;
        testDrive.quem = quem;
        testDrive.modelo = modelo;
        testDrive.comercial = comercial;
        return testDrive;
    }

    private static String texto(List<TestDrive> testDrives, Integer quantidade) {
        if (testDrives.isEmpty()) {
            return 'Não há test drives marcados a partir de hoje.';
        }
        List<String> linhas = new List<String>();
        for (Integer i = 0; i < testDrives.size() && i < quantidade; i++) {
            TestDrive testDrive = testDrives[i];
            linhas.add(
                AgendaComercial.tituloDoDia(testDrive.dia) +
                    ' | ' +
                    testDrive.quem +
                    ' | modelo: ' +
                    FormatoDoAssistente.ouSeVazio(testDrive.modelo, 'por definir') +
                    ' | comercial: ' +
                    testDrive.comercial
            );
        }
        return FormatoDoAssistente.lista('Próximos test drives, pela data:', linhas);
    }

    /** O utilizador so ve uma origem se puder ler o objeto e os campos dela. */
    private static Boolean podeLer(SObjectType objeto, SObjectField campo) {
        return objeto.getDescribe().isAccessible() && campo.getDescribe().isAccessible();
    }

    public class Pedido {
        @InvocableVariable(label='Quantidade' description='Opcional. Quantos test drives mostrar. Vazio mostra 5.')
        public Integer quantidade;
    }

    public class Resposta {
        @InvocableVariable(label='Test Drives' description='Os próximos test drives, um por linha, pela data.')
        public String testDrives;
    }
}
