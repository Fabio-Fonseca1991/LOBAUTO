/**
 * Gera o CPCV em PDF e guarda-o nos ficheiros do negocio (Notas e Anexos).
 *
 * E chamado pelo fluxo Gerar CPCV ao Entrar no CPCV, no momento em que o
 * negocio passa para essa fase. O PDF e a pagina Lobauto_CPCV, a mesma que o
 * botao "Gerar CPCV (PDF)" abre; aqui e transformada em ficheiro.
 *
 * A pagina nao pode ser transformada em PDF dentro da gravacao do negocio (a
 * plataforma trata isso como uma chamada externa e proibe-a em triggers e
 * fluxos). Por isso o fluxo so pede o trabalho, e o trabalho corre logo a
 * seguir, em fila, ja fora da gravacao.
 */
public with sharing class CpcvAutomatico {
    @InvocableMethod(
        label='Gerar o CPCV em ficheiro'
        description='Poe em fila a geracao do CPCV em PDF do negocio e guarda-o nas Notas e Anexos.'
    )
    public static void gerar(List<Id> negocios) {
        for (Id negocio : negocios) {
            System.enqueueJob(new Gerador(negocio));
        }
    }

    /** O trabalho em fila: um negocio, um PDF. */
    public class Gerador implements Queueable, Database.AllowsCallouts {
        private final Id negocio;

        public Gerador(Id negocio) {
            this.negocio = negocio;
        }

        public void execute(QueueableContext contexto) {
            Opportunity dados = [SELECT Name, DataCPCV__c FROM Opportunity WHERE Id = :negocio];
            Date dataDoContrato = dados.DataCPCV__c == null ? Date.today() : dados.DataCPCV__c;
            String titulo = 'CPCV — ' + dados.Name + ' — ' + String.valueOf(dataDoContrato);

            // Voltar a entrar no CPCV no mesmo dia nao deixa dois ficheiros iguais.
            if (jaExiste(titulo)) {
                return;
            }

            insert new ContentVersion(
                Title = titulo,
                PathOnClient = titulo + '.pdf',
                VersionData = renderizar(),
                FirstPublishLocationId = negocio
            );
        }

        private Boolean jaExiste(String titulo) {
            return [
                    SELECT COUNT()
                    FROM ContentDocumentLink
                    WHERE LinkedEntityId = :negocio AND ContentDocument.Title = :titulo
                ] > 0;
        }

        private Blob renderizar() {
            PageReference pagina = Page.Lobauto_CPCV;
            pagina.getParameters().put('id', negocio);
            // Nos testes a plataforma nao renderiza paginas em PDF; fica um
            // ficheiro de texto so para o resto do caminho poder ser testado.
            if (Test.isRunningTest()) {
                return Blob.valueOf('CPCV de teste');
            }
            return pagina.getContentAsPDF();
        }
    }
}
