/**
 * Extensao da pagina Lobauto_Contrato_Locacao: o Contrato de Leasing ou de
 * Renting de uma frota, o documento que o cliente assina na fase CPCV quando
 * nao compra as viaturas.
 *
 * Num leasing ou renting de frota as viaturas sao da Lobauto, que cede o uso
 * ao cliente durante o prazo, contra uma mensalidade. Por isso o documento nao
 * e um CPCV (uma promessa de compra e venda): diz as viaturas, o prazo, a
 * mensalidade, a entrada, o valor residual e o que acontece no fim. No renting
 * a manutencao esta incluida na mensalidade.
 *
 * As contas que o documento mostra e que nao estao no negocio fazem-se aqui:
 * o valor das viaturas (o negocio sem os planos), o valor residual em euros e
 * o fim do contrato.
 */
public with sharing class LobautoContratoLocacaoController {
    private static final String FROTA = 'Frota_B2B';
    private static final String LEASING = 'Leasing';
    private static final String RENTING = 'Renting';

    public List<OpportunityLineItem> viaturas { get; private set; }
    public List<OpportunityLineItem> planos { get; private set; }
    public Decimal valorDasViaturas { get; private set; }
    public Decimal valorResidual { get; private set; }
    public Decimal totalDasMensalidades { get; private set; }
    public Date inicioDoContrato { get; private set; }
    public Date fimDoContrato { get; private set; }
    private final Opportunity negocio;

    public LobautoContratoLocacaoController(ApexPages.StandardController controller) {
        negocio = [
            SELECT
                ModalidadeDeFinanciamento__c,
                PrazoContratoMeses__c,
                ValorResidual__c,
                Mensalidade__c,
                DataCPCV__c,
                DataPrevistaDeEntrega__c,
                (
                    SELECT
                        Product2.Name,
                        Viatura__r.Matricula__c,
                        Viatura__r.VIN__c,
                        Viatura__r.Encomenda__c,
                        Viatura__r.CorExterior__c,
                        Quantity,
                        TotalPrice,
                        EhPlanoDeManutencao__c
                    FROM OpportunityLineItems
                    ORDER BY CreatedDate, Id
                )
            FROM Opportunity
            WHERE Id = :controller.getId()
            WITH SYSTEM_MODE
        ];

        viaturas = new List<OpportunityLineItem>();
        planos = new List<OpportunityLineItem>();
        valorDasViaturas = 0;
        for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
            if (linha.EhPlanoDeManutencao__c) {
                planos.add(linha);
            } else {
                viaturas.add(linha);
                valorDasViaturas += linha.TotalPrice;
            }
        }

        // O residual e uma percentagem: 30 quer dizer 30%.
        Decimal percentagem = negocio.ValorResidual__c == null ? 0 : negocio.ValorResidual__c;
        valorResidual = (valorDasViaturas * percentagem / 100).setScale(2);

        Integer meses = negocio.PrazoContratoMeses__c == null ? 0 : negocio.PrazoContratoMeses__c.intValue();
        totalDasMensalidades = negocio.Mensalidade__c == null ? 0 : negocio.Mensalidade__c * meses;

        // O contrato comeca na entrega das viaturas; sem ela, na assinatura.
        inicioDoContrato = negocio.DataPrevistaDeEntrega__c != null
            ? negocio.DataPrevistaDeEntrega__c
            : negocio.DataCPCV__c;
        fimDoContrato = inicioDoContrato == null ? null : inicioDoContrato.addMonths(meses).addDays(-1);
    }

    public Boolean getRenting() {
        return negocio.ModalidadeDeFinanciamento__c == RENTING;
    }

    /** Contrato de Leasing ou Contrato de Renting. */
    public String getTitulo() {
        return getRenting() ? 'Contrato de Renting' : 'Contrato de Leasing';
    }

    public String getValorDasViaturasEmEuros() {
        return emEuros(valorDasViaturas);
    }

    public String getValorResidualEmEuros() {
        return emEuros(valorResidual);
    }

    public String getTotalDasMensalidadesEmEuros() {
        return emEuros(totalDasMensalidades);
    }

    /**
     * Escreve um valor como os campos de moeda do PDF o mostram: "249 900,00 €".
     * Estes valores sao calculados aqui e nao sao campos, por isso a pagina nao
     * os sabe formatar sozinha.
     */
    private static String emEuros(Decimal valor) {
        String texto = String.valueOf(valor.setScale(2).abs());
        String inteiros = texto.substringBefore('.');
        String agrupados = '';
        while (inteiros.length() > 3) {
            agrupados = ' ' + inteiros.right(3) + agrupados;
            inteiros = inteiros.left(inteiros.length() - 3);
        }
        String sinal = valor < 0 ? '-' : '';
        return sinal + inteiros + agrupados + ',' + texto.substringAfter('.') + ' €';
    }

    /**
     * Um negocio leva este contrato, e nao o CPCV, quando e uma frota em
     * leasing ou renting. Numa venda a particular o leasing e pago por inteiro a
     * Lobauto por um banco: e uma venda, e o documento e o CPCV.
     */
    public static Boolean eLocacaoDeFrota(String tipoDeRegisto, String modalidade) {
        return tipoDeRegisto == FROTA && (modalidade == LEASING || modalidade == RENTING);
    }
}
