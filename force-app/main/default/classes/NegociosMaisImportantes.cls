/**
 * Accao "Negocios Mais Importantes" do Assistente Comercial: os negocios
 * abertos que valem mais.
 *
 * A ordem e o valor ponderado, o campo standard Expected Revenue: o valor do
 * negocio vezes a probabilidade da etapa. Assim um negocio grande mas ainda
 * no inicio nao passa a frente de um mais pequeno que esta quase fechado. Em
 * caso de empate vem primeiro o que fecha mais cedo; os negocios sem valor
 * ficam no fim.
 *
 * A consulta corre WITH USER_MODE: o agente corre como quem lhe fala e so ve
 * os negocios que essa pessoa ve. Por isso so le campos que todos os
 * comerciais podem ler.
 */
public with sharing class NegociosMaisImportantes {
    public static final Integer QUANTIDADE_POR_DEFEITO = 10;

    @InvocableMethod(
        label='Negócios Mais Importantes'
        description='Devolve os negócios abertos mais importantes, por valor ponderado (valor do negócio vezes a probabilidade da etapa), com a etapa, o valor e o fecho previsto.'
    )
    public static List<Resposta> listar(List<Pedido> pedidos) {
        // Uma so consulta serve todos os pedidos: chega a do pedido maior.
        Integer maiorPedido = 0;
        for (Pedido pedido : pedidos) {
            maiorPedido = Math.max(maiorPedido, quantidadePedida(pedido));
        }
        List<Opportunity> negocios = [
            SELECT
                Name,
                Account.Name,
                RecordType.DeveloperName,
                StageName,
                Amount,
                Probability,
                ExpectedRevenue,
                CloseDate,
                Owner.Name
            FROM Opportunity
            WHERE IsClosed = FALSE
            WITH USER_MODE
            ORDER BY ExpectedRevenue DESC NULLS LAST, CloseDate ASC
            LIMIT :maiorPedido
        ];

        List<Resposta> respostas = new List<Resposta>();
        for (Pedido pedido : pedidos) {
            Resposta resposta = new Resposta();
            resposta.negocios = texto(negocios, quantidadePedida(pedido));
            respostas.add(resposta);
        }
        return respostas;
    }

    private static Integer quantidadePedida(Pedido pedido) {
        return FormatoDoAssistente.quantidade(pedido.quantidade, QUANTIDADE_POR_DEFEITO);
    }

    private static String texto(List<Opportunity> negocios, Integer quantidade) {
        if (negocios.isEmpty()) {
            return 'Não há negócios abertos.';
        }
        List<String> linhas = new List<String>();
        for (Integer i = 0; i < negocios.size() && i < quantidade; i++) {
            linhas.add(linha(negocios[i]));
        }
        return FormatoDoAssistente.lista(
            'Negócios abertos, dos mais importantes para os menos (valor ponderado = valor × probabilidade):',
            linhas
        );
    }

    private static String linha(Opportunity negocio) {
        return negocio.Name +
            ' | cliente: ' +
            FormatoDoAssistente.ouSeVazio(negocio.Account.Name, 'sem cliente') +
            ' | ' +
            FormatoDoAssistente.funil(negocio.RecordType.DeveloperName) +
            ' | etapa: ' +
            negocio.StageName +
            ' | valor: ' +
            FormatoDoAssistente.euros(negocio.Amount) +
            ' | probabilidade: ' +
            probabilidade(negocio.Probability) +
            ' | valor ponderado: ' +
            FormatoDoAssistente.euros(negocio.ExpectedRevenue) +
            ' | fecho previsto: ' +
            FormatoDoAssistente.data(negocio.CloseDate) +
            ' | comercial: ' +
            negocio.Owner.Name;
    }

    private static String probabilidade(Decimal percentagem) {
        if (percentagem == null) {
            return 'por definir';
        }
        return percentagem.setScale(0) + '%';
    }

    public class Pedido {
        @InvocableVariable(label='Quantidade' description='Opcional. Quantos negócios mostrar. Vazio mostra 10.')
        public Integer quantidade;
    }

    public class Resposta {
        @InvocableVariable(
            label='Negócios'
            description='Os negócios abertos por ordem de valor ponderado, um por linha.'
        )
        public String negocios;
    }
}
