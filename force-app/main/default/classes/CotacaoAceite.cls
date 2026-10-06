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
 * (o CPCV de uma frota exige que o negocio continue a valer isto), o desconto
 * da proposta inteira (que o CPCV imprime) e as condicoes de pagamento da
 * proposta: modalidade e, num leasing ou renting, prazo, residual, entrada e
 * mensalidade. A modalidade so muda junto com o valor aceite: a regra
 * Modalidade_da_frota_vem_da_proposta nao deixa muda-la a mao.
 *
 * As linhas novas entram antes de as antigas sairem. Pela ordem inversa o
 * negocio ficava um instante sem linhas, a valer 0, e se ja tivesse um sinal a
 * regra Sinal_nao_superior_ao_valor recusava apagar as linhas antigas.
 *
 * Apagar as linhas antigas devolve ao stock as viaturas que elas tinham: quem o
 * faz e o fluxo Libertar_Viatura_ao_Apagar_a_Linha. Mas uma viatura ja
 * escolhida cujo modelo continua na proposta passa logo para uma linha nova
 * desse modelo, onde o fluxo Reservar_Viatura_ao_Entrar_na_Linha a volta a
 * reservar: numa proposta revista o comercial nao escolhe tudo outra vez.
 *
 * No fim, as linhas de viatura que ficaram vazias levam uma viatura livre em
 * stock, a mesma regra do botao Escolher Viaturas (EscolherViaturas), e o que
 * nao houver em stock encomenda-se a Mercedes-Benz (EncomendaAFabrica): depois
 * de aceitar, todas as linhas tem uma viatura, em stock ou a caminho.
 *
 * Quem aceita a cotacao e o comercial, que so pode ler o valor aceite, o
 * desconto do negocio e o desconto das linhas: nao os pode escrever a mao.
 * E a aceitacao que os escreve por ele, por isso as leituras e as escritas
 * desta classe correm em modo de sistema ("WITH SYSTEM_MODE", "as system").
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
                Modalidade__c,
                PrazoMeses__c,
                PercentagemResidual__c,
                ValorDeEntrada__c,
                Mensalidade__c,
                (SELECT PricebookEntryId, Quantity, UnitPrice, Discount, Product2.Family FROM QuoteLineItems)
            FROM Quote
            WHERE Id IN :cotacaoIds
            WITH SYSTEM_MODE
        ];

        Set<Id> negocioIds = new Set<Id>();
        for (Quote cotacao : cotacoes) {
            negocioIds.add(cotacao.OpportunityId);
        }

        // As linhas que o negocio tem agora. Saem no fim, mas as viaturas delas
        // ficam guardadas para passarem para as linhas novas.
        List<OpportunityLineItem> linhasAntigas = [
            SELECT Id, OpportunityId, Product2Id, Viatura__c
            FROM OpportunityLineItem
            WHERE OpportunityId IN :negocioIds
            WITH SYSTEM_MODE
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

        // 3. As viaturas ja escolhidas voltam a entrar, nas linhas novas do mesmo modelo.
        update as system viaturasNasLinhasNovas(linhasAntigas, linhasNovas);

        // 4. O negocio guarda o valor que o cliente aceitou, o desconto e a modalidade.
        //    As condicoes da proposta (prazo, residual, entrada, mensalidade) so contam
        //    num leasing ou renting, os unicos em que a proposta as calcula. Num credito
        //    quem as decide e o banco: o prazo e o residual ficam os que o comercial tem
        //    no negocio. Numa compra a pronto nao ha condicoes nenhumas.
        Map<Id, Opportunity> negocios = new Map<Id, Opportunity>(
            [SELECT Id, Amount FROM Opportunity WHERE Id IN :negocioIds WITH SYSTEM_MODE]
        );
        List<Opportunity> aceites = new List<Opportunity>();
        for (Quote cotacao : cotacoes) {
            Opportunity aceite = new Opportunity(
                Id = cotacao.OpportunityId,
                ValorAceite__c = negocios.get(cotacao.OpportunityId).Amount,
                DescontoDeVolume__c = cotacao.Discount,
                ModalidadeDeFinanciamento__c = cotacao.Modalidade__c,
                ValorDeEntrada__c = null,
                Mensalidade__c = null
            );
            if (cotacao.Modalidade__c == 'Leasing' || cotacao.Modalidade__c == 'Renting') {
                aceite.PrazoContratoMeses__c = cotacao.PrazoMeses__c;
                aceite.ValorResidual__c = cotacao.PercentagemResidual__c;
                aceite.ValorDeEntrada__c = cotacao.ValorDeEntrada__c;
                aceite.Mensalidade__c = cotacao.Mensalidade__c;
            } else if (cotacao.Modalidade__c == 'Pronto pagamento') {
                aceite.PrazoContratoMeses__c = null;
                aceite.ValorResidual__c = null;
            }
            aceites.add(aceite);
        }
        update as system aceites;

        // 5. As linhas ainda vazias levam stock livre; o que faltar encomenda-se.
        for (Id negocioId : negocioIds) {
            EscolherViaturas.escolherNoNegocio(negocioId);
        }
        EncomendaAFabrica.encomendarOQueFalta(negocioIds);
    }

    /**
     * Poe as viaturas das linhas antigas nas linhas novas do mesmo negocio e
     * do mesmo modelo, uma por linha. Se a proposta nova tiver menos viaturas
     * de um modelo, as que sobram ficam de fora e voltam ao stock.
     */
    private static List<OpportunityLineItem> viaturasNasLinhasNovas(
        List<OpportunityLineItem> linhasAntigas,
        List<OpportunityLineItem> linhasNovas
    ) {
        // As viaturas que ja estavam escolhidas, por negocio e modelo.
        Map<String, List<Id>> viaturasPorModelo = new Map<String, List<Id>>();
        for (OpportunityLineItem antiga : linhasAntigas) {
            if (antiga.Viatura__c == null) {
                continue;
            }
            String modelo = antiga.OpportunityId + '-' + antiga.Product2Id;
            if (!viaturasPorModelo.containsKey(modelo)) {
                viaturasPorModelo.put(modelo, new List<Id>());
            }
            viaturasPorModelo.get(modelo).add(antiga.Viatura__c);
        }

        // As linhas novas so sabem o modelo depois de gravadas.
        List<OpportunityLineItem> preenchidas = new List<OpportunityLineItem>();
        for (OpportunityLineItem nova : [
            SELECT Id, OpportunityId, Product2Id
            FROM OpportunityLineItem
            WHERE Id IN :linhasNovas
            WITH SYSTEM_MODE
        ]) {
            List<Id> porUsar = viaturasPorModelo.get(nova.OpportunityId + '-' + nova.Product2Id);
            if (porUsar != null && !porUsar.isEmpty()) {
                preenchidas.add(new OpportunityLineItem(Id = nova.Id, Viatura__c = porUsar.remove(0)));
            }
        }
        return preenchidas;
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
