/**
 * Renders the Lobauto_Quote page to PDF and saves it as a Quote PDF
 * (QuoteDocument), the standard list of proposal PDFs on the quote. From there
 * the salesperson sends it with Email PDF. Called from the
 * "Gerar_PDF_da_Proposta_ao_Apresentar" flow when a Quote's Status changes to
 * Presented.
 *
 * getContentAsPDF() makes an internal callout, which is why this only runs
 * inside a Queueable (with Database.AllowsCallouts) and never inline in the
 * flow's own save transaction: a future method can't make the callout at
 * all, and doing the rendering synchronously in the triggering transaction
 * would let a bad render roll back the Quote save itself. Queueable moves it
 * to its own transaction, after the save has already committed.
 */
public class LobautoQuotePdfGenerator implements Queueable, Database.AllowsCallouts {
    private List<Id> quoteIds;

    public LobautoQuotePdfGenerator(List<Id> quoteIds) {
        this.quoteIds = quoteIds;
    }

    @InvocableMethod(
        label='Generate Quote PDF'
        description='Renders the Lobauto quote PDF and saves it in the Quote PDFs of the Quote.'
    )
    public static void generatePdfs(List<Id> quoteIds) {
        if (!quoteIds.isEmpty()) {
            System.enqueueJob(new LobautoQuotePdfGenerator(quoteIds));
        }
    }

    public void execute(QueueableContext ctx) {
        List<QuoteDocument> pdfs = new List<QuoteDocument>();

        for (Id quoteId : quoteIds) {
            PageReference pr = Page.Lobauto_Quote;
            pr.getParameters().put('id', quoteId);

            Blob pdf;
            try {
                pdf = pr.getContentAsPDF();
            } catch (Exception e) {
                // One bad quote (deleted mid-flight, render error) shouldn't
                // stop the rest of the batch from getting their PDF.
                continue;
            }

            pdfs.add(buildQuoteDocument(quoteId, pdf));
        }

        if (!pdfs.isEmpty()) {
            // allOrNone=false: one quote's PDF failing to save shouldn't cost
            // the rest of the batch theirs.
            Database.insert(pdfs, false);
        }
    }

    @TestVisible
    private static QuoteDocument buildQuoteDocument(Id quoteId, Blob pdf) {
        return new QuoteDocument(QuoteId = quoteId, Document = pdf);
    }
}
