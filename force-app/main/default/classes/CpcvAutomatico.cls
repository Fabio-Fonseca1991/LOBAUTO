/**
 * Gera o contrato do negocio em PDF e guarda-o nos ficheiros do negocio (Notas
 * e Anexos).
 *
 * E chamado pelo fluxo Gerar CPCV ao Entrar no CPCV, no momento em que o
 * negocio passa para essa fase. Numa compra o contrato e o CPCV (pagina
 * Lobauto_CPCV, a mesma que o botao "Gerar CPCV (PDF)" abre); numa frota em
 * leasing ou renting e o Contrato de Leasing ou de Renting (pagina
 * Lobauto_Contrato_Locacao), porque as viaturas ficam da Lobauto.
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
            Opportunity dados = [
                SELECT Name, DataCPCV__c, RecordType.DeveloperName, ModalidadeDeFinanciamento__c
                FROM Opportunity
                WHERE Id = :negocio
            ];
            Date dataDoContrato = dados.DataCPCV__c == null ? Date.today() : dados.DataCPCV__c;
            String documento = nomeDoDocumento(dados.RecordType.DeveloperName, dados.ModalidadeDeFinanciamento__c);
            String titulo = documento + ' — ' + dados.Name + ' — ' + String.valueOf(dataDoContrato);

            ContentVersion pdf = new ContentVersion(
                Title = titulo,
                PathOnClient = titulo + '.pdf',
                VersionData = renderizar(
                    paginaDoDocumento(dados.RecordType.DeveloperName, dados.ModalidadeDeFinanciamento__c)
                )
            );
            // Voltar a entrar no CPCV no mesmo dia nao deixa dois ficheiros iguais nem o contrato antigo: o
            // PDF novo fica como versao nova do mesmo ficheiro, e a anterior fica no historico de versoes.
            Id ficheiro = ficheiroComOTitulo(titulo);
            if (ficheiro == null) {
                pdf.FirstPublishLocationId = negocio;
            } else {
                pdf.ContentDocumentId = ficheiro;
                pdf.ReasonForChange = 'O negócio voltou a entrar no CPCV';
            }
            insert pdf;
        }

        /** O ficheiro do negocio que ja tem este titulo, ou null. */
        private Id ficheiroComOTitulo(String titulo) {
            List<ContentDocumentLink> ligacoes = [
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :negocio AND ContentDocument.Title = :titulo
                ORDER BY ContentDocument.CreatedDate DESC
                LIMIT 1
            ];
            return ligacoes.isEmpty() ? null : ligacoes[0].ContentDocumentId;
        }

        private Blob renderizar(PageReference pagina) {
            pagina.getParameters().put('id', negocio);
            // Nos testes a plataforma nao renderiza paginas em PDF; fica um
            // ficheiro de texto so para o resto do caminho poder ser testado.
            if (Test.isRunningTest()) {
                return Blob.valueOf('CPCV de teste');
            }
            return pagina.getContentAsPDF();
        }
    }

    /** O nome do documento: CPCV numa compra, Contrato de Leasing ou de Renting numa frota alugada. */
    public static String nomeDoDocumento(String tipoDeRegisto, String modalidade) {
        if (LobautoContratoLocacaoController.eLocacaoDeFrota(tipoDeRegisto, modalidade)) {
            return 'Contrato de ' + modalidade;
        }
        return 'CPCV';
    }

    /** A pagina que desenha o documento. */
    public static PageReference paginaDoDocumento(String tipoDeRegisto, String modalidade) {
        if (LobautoContratoLocacaoController.eLocacaoDeFrota(tipoDeRegisto, modalidade)) {
            return Page.Lobauto_Contrato_Locacao;
        }
        return Page.Lobauto_CPCV;
    }
}