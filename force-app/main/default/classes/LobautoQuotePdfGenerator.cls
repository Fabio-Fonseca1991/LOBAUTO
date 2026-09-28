/**
 * Renders the Lobauto_Quote page to PDF and attaches it as a File on the
 * Quote. Called from the "Gerar_PDF_da_Proposta_em_Needs_Review" flow when a
 * Quote's Status changes to Needs Review.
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
        description='Renders the Lobauto quote PDF and attaches it as a File on the Quote.'
    )
    public static void generatePdfs(List<Id> quoteIds) {
        if (!quoteIds.isEmpty()) {
            System.enqueueJob(new LobautoQuotePdfGenerator(quoteIds));
        }
    }

    public void execute(QueueableContext ctx) {
        List<Quote> quotes = [SELECT Id, Name, QuoteNumber FROM Quote WHERE Id IN :quoteIds];
        List<ContentVersion> files = new List<ContentVersion>();

        for (Quote q : quotes) {
            PageReference pr = Page.Lobauto_Quote;
            pr.getParameters().put('id', q.Id);

            Blob pdf;
            try {
                pdf = pr.getContentAsPDF();
            } catch (Exception e) {
                // One bad quote (deleted mid-flight, render error) shouldn't
                // stop the rest of the batch from getting their PDF.
                continue;
            }

            files.add(buildContentVersion(q, pdf));
        }

        if (!files.isEmpty()) {
            // allOrNone=false: one quote's file failing to save (e.g. a
            // render that came back empty) shouldn't cost the rest of the
            // batch their PDF.
            Database.insert(files, false);
        }
    }

    @TestVisible
    private static ContentVersion buildContentVersion(Quote q, Blob pdf) {
        String label = String.isNotBlank(q.QuoteNumber) ? q.QuoteNumber : q.Name;
        return new ContentVersion(
            Title = 'Proposta ' + label,
            PathOnClient = 'Proposta-' + label + '.pdf',
            VersionData = pdf,
            FirstPublishLocationId = q.Id
        );
    }
}
