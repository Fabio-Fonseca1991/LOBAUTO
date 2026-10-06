/**
 * Botao Escolher viaturas do negocio de frota: em cada linha ainda sem
 * viatura poe uma viatura em stock do mesmo modelo, primeiro as fabricadas ha
 * mais tempo, para o stock mais antigo sair primeiro. O comercial pode depois
 * trocar qualquer uma (Edit na linha, campo Viatura). Chamada pelo fluxo
 * Escolher_Viaturas, para um negocio de cada vez, e pela CotacaoAceite quando o
 * cliente aceita a proposta: o que nao houver em stock encomenda-se a fabrica
 * (EncomendaAFabrica).
 *
 * Ao entrar na linha, cada viatura fica reservada: quem o faz e o fluxo
 * Reservar_Viatura_ao_Entrar_na_Linha. Uma viatura que ja esta numa linha de
 * outro negocio aberto nao e escolhida, porque o fluxo
 * Impedir_Viatura_em_Dois_Negocios a recusaria.
 *
 * A procura no stock ve todos os negocios abertos, tambem os que o comercial
 * nao ve, para nunca escolher uma viatura ja prometida noutro negocio: por
 * isso a classe e "without sharing" e le em modo de sistema ("WITH
 * SYSTEM_MODE"). Mas grava como o proprio comercial ("as user"), que e o
 * mesmo que ele faria a mao, linha a linha.
 */
public without sharing class EscolherViaturas {
    private static final String EM_STOCK = 'Em Stock';

    public class Resultado {
        @InvocableVariable(label='Mensagem' description='O que ficou escolhido e o que falta.')
        public String mensagem;
    }

    @InvocableMethod(
        label='Escolher viaturas em stock'
        description='Poe em cada linha do negocio ainda sem viatura uma viatura em stock do mesmo modelo.'
    )
    public static List<Resultado> escolher(List<Id> negocioIds) {
        List<Resultado> resultados = new List<Resultado>();
        for (Id negocioId : negocioIds) {
            resultados.add(escolherNoNegocio(negocioId));
        }
        return resultados;
    }

    public static Resultado escolherNoNegocio(Id negocioId) {
        // 1. As linhas de viatura ainda sem viatura, por modelo. Os planos de
        //    manutencao nao levam viatura.
        Map<Id, List<OpportunityLineItem>> linhasPorModelo = new Map<Id, List<OpportunityLineItem>>();
        Map<Id, String> nomeDoModelo = new Map<Id, String>();
        for (OpportunityLineItem linha : [
            SELECT Id, Product2Id, Product2.Name
            FROM OpportunityLineItem
            WHERE OpportunityId = :negocioId AND Viatura__c = NULL AND EhPlanoDeManutencao__c = FALSE
            WITH SYSTEM_MODE
        ]) {
            if (!linhasPorModelo.containsKey(linha.Product2Id)) {
                linhasPorModelo.put(linha.Product2Id, new List<OpportunityLineItem>());
            }
            linhasPorModelo.get(linha.Product2Id).add(linha);
            nomeDoModelo.put(linha.Product2Id, linha.Product2.Name);
        }

        Resultado resultado = new Resultado();
        if (linhasPorModelo.isEmpty()) {
            resultado.mensagem = 'Todas as linhas de viatura já têm viatura.';
            return resultado;
        }

        // 2. As viaturas em stock desses modelos que nao estao em nenhum
        //    negocio aberto, as fabricadas ha mais tempo primeiro.
        Set<Id> modelos = linhasPorModelo.keySet();
        Map<Id, List<Asset>> stockPorModelo = new Map<Id, List<Asset>>();
        for (Asset viatura : [
            SELECT Id, Product2Id
            FROM Asset
            WHERE
                Product2Id IN :modelos
                AND EstadoDeStock__c = :EM_STOCK
                AND Id NOT IN (
                    SELECT Viatura__c
                    FROM OpportunityLineItem
                    WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL
                )
            WITH SYSTEM_MODE
            ORDER BY DataDeFabrico__c ASC NULLS LAST, CreatedDate ASC
        ]) {
            if (!stockPorModelo.containsKey(viatura.Product2Id)) {
                stockPorModelo.put(viatura.Product2Id, new List<Asset>());
            }
            stockPorModelo.get(viatura.Product2Id).add(viatura);
        }

        // 3. Uma viatura por linha, enquanto houver stock desse modelo.
        List<OpportunityLineItem> preenchidas = new List<OpportunityLineItem>();
        List<String> semStock = new List<String>();
        for (Id modelo : linhasPorModelo.keySet()) {
            List<Asset> stock = stockPorModelo.get(modelo);
            if (stock == null) {
                stock = new List<Asset>();
            }
            Integer emFalta = 0;
            for (OpportunityLineItem linha : linhasPorModelo.get(modelo)) {
                if (stock.isEmpty()) {
                    emFalta++;
                } else {
                    preenchidas.add(new OpportunityLineItem(Id = linha.Id, Viatura__c = stock.remove(0).Id));
                }
            }
            if (emFalta > 0) {
                semStock.add(emFalta + ' de ' + nomeDoModelo.get(modelo));
            }
        }
        update as user preenchidas;

        resultado.mensagem = 'Ficaram escolhidas ' + preenchidas.size() + ' viaturas.';
        if (!semStock.isEmpty()) {
            resultado.mensagem += ' Sem stock para: ' + String.join(semStock, '; ') + '.';
        }
        return resultado;
    }
}
