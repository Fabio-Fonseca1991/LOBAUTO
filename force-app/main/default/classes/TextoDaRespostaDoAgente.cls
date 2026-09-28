/**
 * Accao dos fluxos Pesquisar Empresa e Sugerir Frota: tira o texto da resposta
 * do agente.
 *
 * A accao "AI Agent" do fluxo devolve a resposta embrulhada em JSON, por
 * exemplo {"type":"Text","value":"Resumo: ..."}. O ecra de resultado so deve
 * mostrar o texto, por isso le-se o campo "value". Se a resposta nao vier nesse
 * formato, devolve-se tal como veio: o comercial ve sempre o que o agente
 * respondeu.
 */
public with sharing class TextoDaRespostaDoAgente {
    @InvocableMethod(
        label='Ler a resposta do agente'
        description='Tira o texto da resposta de um agente chamado a partir de um fluxo.'
    )
    public static List<Resposta> ler(List<Pedido> pedidos) {
        List<Resposta> respostas = new List<Resposta>();
        for (Pedido pedido : pedidos) {
            Resposta resposta = new Resposta();
            resposta.texto = textoDe(pedido.resposta);
            respostas.add(resposta);
        }
        return respostas;
    }

    private static String textoDe(String resposta) {
        if (String.isBlank(resposta) || !resposta.trim().startsWith('{')) {
            return resposta;
        }
        try {
            Map<String, Object> embrulho = (Map<String, Object>) JSON.deserializeUntyped(resposta);
            Object texto = embrulho.get('value');
            if (texto instanceof String) {
                return (String) texto;
            }
        } catch (JSONException erro) {
            // Comecava por { mas nao era JSON: fica a resposta como veio.
        }
        return resposta;
    }

    public class Pedido {
        @InvocableVariable(label='Resposta do agente')
        public String resposta;
    }

    public class Resposta {
        @InvocableVariable(label='Texto')
        public String texto;
    }
}
