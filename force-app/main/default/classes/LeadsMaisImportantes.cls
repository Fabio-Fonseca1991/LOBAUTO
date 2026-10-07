/**
 * Accao "Leads Mais Importantes" do Assistente Comercial: as leads abertas
 * que se devem trabalhar primeiro.
 *
 * A ordem e a temperatura da lead (Hot, Warm, Cold e, no fim, as que nao tem
 * classificacao), depois o prazo de decisao (Imediato primeiro) e por fim o
 * orcamento, do maior para o menor. Num campo de lista de escolha, o ORDER BY
 * segue a ordem dos valores definida no Setup (Hot, Warm, Cold; Imediato,
 * 1 a 3 meses, 3 a 6 meses, Mais de 6 meses), por isso a ordem cabe toda na
 * consulta.
 *
 * Uma lead aberta e uma lead nao convertida e nao perdida. A consulta corre
 * WITH USER_MODE: o agente corre como quem lhe fala e so ve as leads que essa
 * pessoa ve. Por isso so le campos que todos os comerciais podem ler.
 */
public with sharing class LeadsMaisImportantes {
    public static final Integer QUANTIDADE_POR_DEFEITO = 10;
    private static final String PERDIDA = 'Closed - Not Converted';

    @InvocableMethod(
        label='Leads Mais Importantes'
        description='Devolve as leads abertas mais importantes, por ordem: temperatura (Hot, Warm, Cold), prazo de decisão e orçamento. Cada linha diz porque está nessa posição.'
    )
    public static List<Resposta> listar(List<Pedido> pedidos) {
        // Uma so consulta serve todos os pedidos: chega a do pedido maior.
        Integer maiorPedido = 0;
        for (Pedido pedido : pedidos) {
            maiorPedido = Math.max(maiorPedido, quantidadePedida(pedido));
        }
        List<Lead> leads = [
            SELECT
                Name,
                Company,
                RecordType.DeveloperName,
                toLabel(Status),
                Rating,
                PrazoDeDecisao__c,
                OrcamentoEstimado__c,
                InteresseComercial__c,
                Owner.Name
            FROM Lead
            WHERE IsConverted = FALSE AND Status != :PERDIDA
            WITH USER_MODE
            ORDER BY
                Rating ASC NULLS LAST,
                PrazoDeDecisao__c ASC NULLS LAST,
                OrcamentoEstimado__c DESC NULLS LAST,
                CreatedDate DESC
            LIMIT :maiorPedido
        ];

        List<Resposta> respostas = new List<Resposta>();
        for (Pedido pedido : pedidos) {
            Resposta resposta = new Resposta();
            resposta.leads = texto(leads, quantidadePedida(pedido));
            respostas.add(resposta);
        }
        return respostas;
    }

    private static Integer quantidadePedida(Pedido pedido) {
        return FormatoDoAssistente.quantidade(pedido.quantidade, QUANTIDADE_POR_DEFEITO);
    }

    private static String texto(List<Lead> leads, Integer quantidade) {
        if (leads.isEmpty()) {
            return 'Não há leads abertas.';
        }
        List<String> linhas = new List<String>();
        for (Integer i = 0; i < leads.size() && i < quantidade; i++) {
            linhas.add(linha(leads[i]));
        }
        return FormatoDoAssistente.lista(
            'Leads abertas, das mais importantes para as menos (temperatura, depois prazo de decisão, depois orçamento):',
            linhas
        );
    }

    private static String linha(Lead lead) {
        String quem = lead.Name;
        if (String.isNotBlank(lead.Company)) {
            quem += ' (' + lead.Company + ')';
        }
        return quem +
            ' | ' +
            FormatoDoAssistente.funil(lead.RecordType.DeveloperName) +
            ' | ' +
            FormatoDoAssistente.ouSeVazio(lead.Rating, 'sem classificação') +
            ' | decide: ' +
            FormatoDoAssistente.ouSeVazio(lead.PrazoDeDecisao__c, 'prazo por definir') +
            ' | orçamento: ' +
            FormatoDoAssistente.euros(lead.OrcamentoEstimado__c) +
            ' | interesse: ' +
            FormatoDoAssistente.ouSeVazio(lead.InteresseComercial__c, 'por definir') +
            ' | estado: ' +
            lead.Status +
            ' | comercial: ' +
            lead.Owner.Name;
    }

    public class Pedido {
        @InvocableVariable(label='Quantidade' description='Opcional. Quantas leads mostrar. Vazio mostra 10.')
        public Integer quantidade;
    }

    public class Resposta {
        @InvocableVariable(
            label='Leads'
            description='As leads abertas por ordem de importância, uma por linha, com o que explica a posição.'
        )
        public String leads;
    }
}
