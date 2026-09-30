/**
 * Quando o cliente aceita uma cotacao de frota, o negocio passa a ser essa
 * proposta: as linhas do negocio sao substituidas pelas linhas da cotacao.
 * Chamada pelo fluxo Passar_a_Cotacao_Aceite_ao_Negocio.
 *
 * Cada viatura fica numa linha sua, com quantidade 1, porque e em cada linha
 * que o comercial escolhe depois a viatura concreta (matricula e VIN), e e ai
 * que ela fica reservada. Um plano de manutencao nao tem viatura, por isso fica
 * numa so linha com a quantidade da cotacao.
 *
 * Cada linha leva o preco de catalogo e o desconto da linha da cotacao, para o
 * CPCV mostrar o preco, o desconto e o total. O negocio guarda o valor aceite
 * (o CPCV de uma frota exige que o negocio continue a valer isto) e o desconto
 * da proposta inteira (que o CPCV imprime).
 *
 * As linhas novas entram antes de as antigas sairem. Pela ordem inversa o
 * negocio ficava um instante sem linhas, a valer 0, e se ja tivesse um sinal a
 * regra Sinal_nao_superior_ao_valor recusava apagar as linhas antigas.
 *
 * Apagar as linhas antigas devolve ao stock as viaturas que elas tinham: quem o
 * faz e o fluxo Libertar_Viatura_ao_Apagar_a_Linha.
 *
 * Quem aceita a cotacao e o comercial, que so pode ler o valor aceite, o
 * desconto do negocio e o desconto das linhas: nao os pode escrever a mao.
 * E a aceitacao que os escreve por ele, por isso as escritas desta classe
 * correm em modo de sistema ("as system").
 */
public with sharing class CotacaoAceite {
    private static final String PLANOS_DE_MANUTENCAO = 'Planos de Manutenção';

    @InvocableMethod(
        label='Passar a cotação aceite para o negócio'
        description='Substitui as linhas do negócio pelas da cotação aceite: uma linha por viatura.'
    )
    public static void passarParaONegocio(List<Id> cotacaoIds) {
        List<Quote> cotacoes = [
            SELECT
                Id,
                OpportunityId,
                Discount,
                (SELECT PricebookEntryId, Quantity, UnitPrice, Discount, Product2.Family FROM QuoteLineItems)
            FROM Quote
            WHERE Id IN :cotacaoIds
        ];

        Set<Id> negocioIds = new Set<Id>();
        for (Quote cotacao : cotacoes) {
            negocioIds.add(cotacao.OpportunityId);
        }

        // As linhas que o negocio tem agora. Saem no fim.
        List<OpportunityLineItem> linhasAntigas = [
            SELECT Id
            FROM OpportunityLineItem
            WHERE OpportunityId IN :negocioIds
        ];

        // 1. As linhas da cotacao entram: uma por viatura, o plano numa so.
        List<OpportunityLineItem> linhasNovas = new List<OpportunityLineItem>();
        for (Quote cotacao : cotacoes) {
            for (QuoteLineItem linha : cotacao.QuoteLineItems) {
                if (linha.Product2.Family == PLANOS_DE_MANUTENCAO) {
                    linhasNovas.add(linhaDoNegocio(cotacao.OpportunityId, linha, linha.Quantity));
                } else {
                    for (Integer viatura = 0; viatura < linha.Quantity; viatura++) {
                        linhasNovas.add(linhaDoNegocio(cotacao.OpportunityId, linha, 1));
                    }
                }
            }
        }
        insert as system linhasNovas;

        // 2. So agora saem as linhas antigas, para o negocio nunca ficar sem linhas.
        delete as system linhasAntigas;

        // 3. O negocio guarda o valor que o cliente aceitou e o desconto da proposta.
        Map<Id, Opportunity> negocios = new Map<Id, Opportunity>(
            [SELECT Id, Amount FROM Opportunity WHERE Id IN :negocioIds]
        );
        List<Opportunity> aceites = new List<Opportunity>();
        for (Quote cotacao : cotacoes) {
            aceites.add(
                new Opportunity(
                    Id = cotacao.OpportunityId,
                    ValorAceite__c = negocios.get(cotacao.OpportunityId).Amount,
                    DescontoDeVolume__c = cotacao.Discount
                )
            );
        }
        update as system aceites;
    }

    private static OpportunityLineItem linhaDoNegocio(Id negocioId, QuoteLineItem linha, Decimal quantidade) {
        return new OpportunityLineItem(
            OpportunityId = negocioId,
            PricebookEntryId = linha.PricebookEntryId,
            Quantity = quantidade,
            UnitPrice = linha.UnitPrice,
            Discount = linha.Discount
        );
    }
}
