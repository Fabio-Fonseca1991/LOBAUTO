/**
 * Accao "Estado do Negocio" do Assistente Comercial: responde a "o que falta
 * para fechar este negocio?".
 *
 * Procura os negocios abertos cujo nome, ou o nome do cliente, contem o que o
 * utilizador escreveu. Com um so negocio (ou um com esse nome exato), diz a
 * etapa, o valor, o fecho previsto e o que falta para o CPCV: o texto do campo
 * Falta para o CPCV, que segue as mesmas condicoes da regra que impede o
 * negocio de passar ao CPCV. Com varios, devolve a lista para o utilizador
 * escolher.
 *
 * A consulta corre WITH USER_MODE: o agente corre como quem lhe fala e so
 * encontra os negocios que essa pessoa ve.
 */
public with sharing class EstadoDoNegocio {
    private static final Integer CANDIDATOS_MOSTRADOS = 5;

    @InvocableMethod(
        label='Estado do Negócio'
        description='Procura um negócio aberto pelo nome do negócio ou do cliente e diz a etapa, o valor, o fecho previsto e o que falta para passar ao CPCV. Se houver vários, devolve a lista para o utilizador escolher.'
    )
    public static List<Resposta> consultar(List<Pedido> pedidos) {
        // O agente pergunta por um negocio de cada vez, mas uma accao invocavel
        // pode receber varios pedidos: uma so consulta serve todos.
        List<String> padroes = new List<String>();
        for (Pedido pedido : pedidos) {
            if (String.isNotBlank(pedido.negocio)) {
                padroes.add('%' + pedido.negocio.trim() + '%');
            }
        }
        List<Opportunity> abertos = new List<Opportunity>();
        if (!padroes.isEmpty()) {
            abertos = [
                SELECT
                    Name,
                    Account.Name,
                    RecordType.DeveloperName,
                    StageName,
                    Amount,
                    Probability,
                    CloseDate,
                    toLabel(ModalidadeDeFinanciamento__c),
                    FaltaParaCPCV__c,
                    Owner.Name
                FROM Opportunity
                WHERE IsClosed = FALSE AND (Name LIKE :padroes OR Account.Name LIKE :padroes)
                WITH USER_MODE
                ORDER BY ExpectedRevenue DESC NULLS LAST
                LIMIT 1000
            ];
        }

        List<Resposta> respostas = new List<Resposta>();
        for (Pedido pedido : pedidos) {
            Resposta resposta = new Resposta();
            resposta.estado = estado(pedido.negocio, abertos);
            respostas.add(resposta);
        }
        return respostas;
    }

    private static String estado(String procura, List<Opportunity> abertos) {
        if (String.isBlank(procura)) {
            return 'Diz-me o nome do negócio ou do cliente.';
        }
        String termo = procura.trim();
        List<Opportunity> candidatos = new List<Opportunity>();
        for (Opportunity negocio : abertos) {
            if (combina(negocio, termo)) {
                candidatos.add(negocio);
            }
        }
        if (candidatos.isEmpty()) {
            return 'Não encontrei nenhum negócio aberto com "' + termo + '".';
        }
        Opportunity escolhido = escolher(candidatos, termo);
        if (escolhido == null) {
            return listaDeCandidatos(candidatos, termo);
        }
        return detalhe(escolhido);
    }

    /** O nome do negocio ou o do cliente contem o termo, sem olhar a maiusculas. */
    private static Boolean combina(Opportunity negocio, String termo) {
        Boolean noNome = negocio.Name.containsIgnoreCase(termo);
        Boolean noCliente = negocio.Account?.Name != null && negocio.Account.Name.containsIgnoreCase(termo);
        return noNome || noCliente;
    }

    /** O unico candidato, ou o que tem exatamente o nome procurado; senao, nenhum. */
    private static Opportunity escolher(List<Opportunity> candidatos, String termo) {
        if (candidatos.size() == 1) {
            return candidatos[0];
        }
        for (Opportunity negocio : candidatos) {
            if (negocio.Name.equalsIgnoreCase(termo)) {
                return negocio;
            }
        }
        return null;
    }

    private static String listaDeCandidatos(List<Opportunity> candidatos, String termo) {
        List<String> linhas = new List<String>();
        for (Integer i = 0; i < candidatos.size() && i < CANDIDATOS_MOSTRADOS; i++) {
            Opportunity negocio = candidatos[i];
            linhas.add(
                negocio.Name +
                    ' | cliente: ' +
                    FormatoDoAssistente.ouSeVazio(negocio.Account?.Name, 'sem cliente') +
                    ' | etapa: ' +
                    negocio.StageName
            );
        }
        String texto = FormatoDoAssistente.lista(
            'Encontrei ' + candidatos.size() + ' negócios abertos com "' + termo + '". Pergunta qual deles:',
            linhas
        );
        if (candidatos.size() > CANDIDATOS_MOSTRADOS) {
            texto += '\nHá mais ' + (candidatos.size() - CANDIDATOS_MOSTRADOS) + '. Pede um nome mais exato.';
        }
        return texto;
    }

    private static String detalhe(Opportunity negocio) {
        String probabilidade = negocio.Probability == null ? 'por definir' : negocio.Probability.setScale(0) + '%';
        List<String> linhas = new List<String>{
            'Negócio: ' + negocio.Name,
            'Cliente: ' + FormatoDoAssistente.ouSeVazio(negocio.Account?.Name, 'sem cliente'),
            'Funil: ' + FormatoDoAssistente.funil(negocio.RecordType.DeveloperName),
            'Etapa: ' + negocio.StageName,
            'Valor: ' +
            FormatoDoAssistente.euros(negocio.Amount) +
            ' | probabilidade: ' +
            probabilidade,
            'Fecho previsto (assinatura do CPCV): ' + FormatoDoAssistente.data(negocio.CloseDate),
            'Modalidade de financiamento: ' +
            FormatoDoAssistente.ouSeVazio(negocio.ModalidadeDeFinanciamento__c, 'por definir'),
            'Comercial: ' + negocio.Owner.Name,
            'Falta para o CPCV: ' + explicarOQueFalta(negocio.FaltaParaCPCV__c)
        };
        return String.join(linhas, '\n');
    }

    /**
     * O campo Falta para o CPCV mostra um traco quando o negocio ja esta em
     * CPCV: aqui troca-se o traco por uma frase. O resto passa tal como o
     * campo o diz.
     */
    @TestVisible
    private static String explicarOQueFalta(String falta) {
        if (falta == '—') {
            return 'nada, o negócio já está em CPCV: o contrato foi gerado e, depois de assinado, o negócio passa a Ganho.';
        }
        return FormatoDoAssistente.ouSeVazio(falta, 'sem informação');
    }

    public class Pedido {
        @InvocableVariable(
            label='Negócio'
            description='O nome do negócio ou do cliente, ou uma parte dele.'
            required=true
        )
        public String negocio;
    }

    public class Resposta {
        @InvocableVariable(
            label='Estado'
            description='O estado do negócio e o que falta para o CPCV, ou a lista de negócios encontrados para o utilizador escolher.'
        )
        public String estado;
    }
}
