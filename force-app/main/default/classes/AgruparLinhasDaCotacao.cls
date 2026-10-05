/**
 * Numa proposta, o mesmo modelo ao mesmo desconto fica numa so linha, com a
 * soma das viaturas. Chamada pelo fluxo Agrupar_Linhas_da_Cotacao sempre que
 * entram linhas numa cotacao.
 *
 * O caso que motivou isto: o New Quote, num negocio que ja tem linhas, copia
 * as linhas do negocio para a cotacao nova. Como o negocio tem uma linha por
 * viatura, uma frota de nove Sprinter dava nove linhas iguais no PDF. Juntar
 * as linhas iguais deixa "Sprinter x 9", como numa proposta feita de raiz.
 *
 * O mesmo modelo com descontos diferentes continua em linhas separadas. So
 * mexe em cotacoes que ainda se podem mudar (Rascunho ou Nao Aprovada).
 *
 * Escreve em modo de sistema ("as system"): o comercial que acrescenta as
 * linhas e quem as ve juntar-se, e nao precisa de poder apagar linhas a mao.
 */
public without sharing class AgruparLinhasDaCotacao {
    @InvocableMethod(
        label='Agrupar as linhas da cotação'
        description='Junta numa só linha as linhas do mesmo modelo e do mesmo desconto, somando as quantidades.'
    )
    public static void agrupar(List<Id> linhaIds) {
        Set<Id> cotacaoIds = new Set<Id>();
        for (QuoteLineItem linha : [SELECT QuoteId FROM QuoteLineItem WHERE Id IN :linhaIds]) {
            cotacaoIds.add(linha.QuoteId);
        }

        // A primeira linha de cada modelo e desconto fica e soma as quantidades das outras.
        Map<String, QuoteLineItem> primeiraDeCada = new Map<String, QuoteLineItem>();
        Map<Id, QuoteLineItem> somadas = new Map<Id, QuoteLineItem>();
        List<QuoteLineItem> aApagar = new List<QuoteLineItem>();
        for (QuoteLineItem linha : [
            SELECT Id, QuoteId, PricebookEntryId, Discount, Quantity
            FROM QuoteLineItem
            WHERE QuoteId IN :cotacaoIds AND Quote.Status IN ('Draft', 'Rejected')
            ORDER BY CreatedDate, Id
        ]) {
            String chave = linha.QuoteId + '|' + linha.PricebookEntryId + '|' + desconto(linha);
            QuoteLineItem primeira = primeiraDeCada.get(chave);
            if (primeira == null) {
                primeiraDeCada.put(chave, linha);
            } else {
                primeira.Quantity += linha.Quantity;
                somadas.put(primeira.Id, primeira);
                aApagar.add(linha);
            }
        }
        if (aApagar.isEmpty()) {
            return;
        }
        update as system somadas.values();
        delete as system aApagar;
    }

    /** O desconto da linha, com sem desconto e 0% contados como iguais. */
    private static String desconto(QuoteLineItem linha) {
        Decimal valor = linha.Discount == null ? 0 : linha.Discount;
        return String.valueOf(valor.setScale(2));
    }
}
