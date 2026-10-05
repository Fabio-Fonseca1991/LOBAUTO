/**
 * Extension for the Lobauto_CPCV Visualforce page (the "Gerar CPCV (PDF)"
 * button on the Opportunity). A CPCV is a promise to buy: once it is handed
 * to the client, an unapproved financing is the exact classic mistake that
 * makes the deal fall through after being contracted, which is precisely
 * what FinanciamentoAprovado__c exists to catch. The
 * Financiamento_aprovado_no_fecho validation rule already blocks that at
 * Ganho (and at CPCV on a fleet deal); this blocks it earlier, at the point
 * the document itself would
 * be produced, since printing the CPCV is the actual commitment moment.
 */
public with sharing class LobautoCPCVController {
    private static final String PRONTO_PAGAMENTO = 'Pronto pagamento';

    private final Opportunity opp;

    // A propria query, em vez de StandardController.addFields: addFields so
    // funciona quando a plataforma constroi o controller a partir do Id na
    // URL, e rebenta em qualquer teste que construa o controller directamente
    // - mesmo simulando a URL com Test.setCurrentPageReference.
    public LobautoCPCVController(ApexPages.StandardController controller) {
        this.opp = [
            SELECT Id, RecordType.DeveloperName, ModalidadeDeFinanciamento__c, FinanciamentoAprovado__c
            FROM Opportunity
            WHERE Id = :controller.getId()
        ];
    }

    /**
     * Numa frota em leasing ou renting as viaturas nao sao vendidas, por isso o
     * documento e o Contrato de Leasing ou de Renting e nao o CPCV. O botao
     * Gerar CPCV (PDF) abre esta pagina; para esses negocios ela passa para a
     * pagina do contrato. Nos outros fica aqui (devolve null).
     */
    public PageReference contratoDeLocacao() {
        if (
            !LobautoContratoLocacaoController.eLocacaoDeFrota(
                opp.RecordType.DeveloperName,
                opp.ModalidadeDeFinanciamento__c
            )
        ) {
            return null;
        }
        PageReference contrato = Page.Lobauto_Contrato_Locacao;
        contrato.getParameters().put('id', opp.Id);
        contrato.setRedirect(true);
        return contrato;
    }

    /** True when the deal is financed and the bank has not approved it yet. */
    public Boolean getFinancingBlocked() {
        String modalidade = opp.ModalidadeDeFinanciamento__c;
        return String.isNotBlank(modalidade) && modalidade != PRONTO_PAGAMENTO && !opp.FinanciamentoAprovado__c;
    }
}
