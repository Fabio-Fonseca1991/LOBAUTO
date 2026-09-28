/**
 * Testa a leitura da resposta de um agente chamado a partir de um fluxo. A
 * accao "AI Agent" do fluxo devolve a resposta embrulhada em JSON, por exemplo
 * {"type":"Text","value":"Resumo: ..."}, e o ecra so deve mostrar o texto.
 */
@IsTest
private class TextoDaRespostaDoAgenteTest {
    private static String ler(String resposta) {
        TextoDaRespostaDoAgente.Pedido pedido = new TextoDaRespostaDoAgente.Pedido();
        pedido.resposta = resposta;
        return TextoDaRespostaDoAgente.ler(new List<TextoDaRespostaDoAgente.Pedido>{ pedido })[0].texto;
    }

    @IsTest
    static void tiraOTextoDoEmbrulho() {
        String texto = ler('{"type":"Text","value":"Resumo:\\n\\nEmpresa de logística."}');

        System.assertEquals('Resumo:\n\nEmpresa de logística.', texto, 'O ecra mostra so o texto, com as linhas');
    }

    @IsTest
    static void umaRespostaSemEmbrulhoVemTalComoEsta() {
        System.assertEquals(
            'Não foi encontrada informação sobre a empresa.',
            ler('Não foi encontrada informação sobre a empresa.'),
            'Se a resposta ja vier em texto simples, nada se perde'
        );
    }

    @IsTest
    static void umEmbrulhoSemTextoVemTalComoEsta() {
        System.assertEquals(
            '{"type":"Text"}',
            ler('{"type":"Text"}'),
            'Sem o campo do texto, o comercial ve a resposta toda em vez de nada'
        );
    }

    @IsTest
    static void semRespostaDevolveVazio() {
        System.assertEquals(null, ler(null), 'Sem resposta nao ha texto');
    }
}
