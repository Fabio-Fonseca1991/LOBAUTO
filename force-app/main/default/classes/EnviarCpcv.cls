/**
 * Accao "Enviar o CPCV ao cliente", chamada pelo fluxo Enviar_CPCV (botao
 * Enviar CPCV do negocio de particular).
 *
 * Envia ao cliente o email CPCV Particular, com o PDF do CPCV mais recente do
 * negocio em anexo, e guarda o email nas actividades do negocio. O PDF e o
 * que o CpcvAutomatico gera quando o negocio passa a CPCV: o nome dele comeca
 * por "CPCV" e acaba na data do contrato (aaaa-mm-dd), por isso o nome mais
 * alto e o mais recente.
 *
 * Quando nao pode enviar (o cliente nao tem email, ou ainda nao ha CPCV), diz
 * porque, para o comercial resolver e voltar a carregar no botao.
 */
public with sharing class EnviarCpcv {
    private static final String MODELO = 'CPCV_Particular';

    @InvocableMethod(
        label='Enviar o CPCV ao cliente'
        description='Envia ao cliente o email CPCV Particular com o PDF do CPCV mais recente do negócio em anexo. Devolve o que aconteceu.'
    )
    public static List<Resposta> enviar(List<Pedido> pedidos) {
        List<Id> negocios = new List<Id>();
        for (Pedido pedido : pedidos) {
            negocios.add(pedido.negocio);
        }
        Id modelo = [SELECT Id FROM EmailTemplate WHERE DeveloperName = :MODELO LIMIT 1].Id;
        Map<Id, Opportunity> dados = new Map<Id, Opportunity>(
            [
                SELECT Id, Account.PersonContactId, Account.PersonEmail
                FROM Opportunity
                WHERE Id IN :negocios
                WITH USER_MODE
            ]
        );
        Map<Id, ContentDocumentLink> cpcvPorNegocio = cpcvMaisRecente(negocios);

        List<Resposta> respostas = new List<Resposta>();
        for (Id negocio : negocios) {
            Resposta resposta = new Resposta();
            resposta.resultado = enviarUm(dados.get(negocio), cpcvPorNegocio.get(negocio), modelo);
            respostas.add(resposta);
        }
        return respostas;
    }

    private static String enviarUm(Opportunity negocio, ContentDocumentLink cpcv, Id modelo) {
        if (negocio == null || negocio.Account?.PersonContactId == null) {
            return 'Este negócio não é de um cliente particular.';
        }
        if (String.isBlank(negocio.Account.PersonEmail)) {
            return 'O cliente não tem email na conta: acrescente-o e volte a enviar.';
        }
        if (cpcv == null) {
            return 'Ainda não há CPCV neste negócio: o PDF é gerado quando o negócio passa a CPCV.';
        }

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTemplateId(modelo);
        email.setTargetObjectId(negocio.Account.PersonContactId);
        email.setWhatId(negocio.Id);
        email.setEntityAttachments(new List<String>{ cpcv.ContentDocument.LatestPublishedVersionId });
        email.setSaveAsActivity(true);

        Messaging.SendEmailResult enviado = Messaging.sendEmail(
            new List<Messaging.SingleEmailMessage>{ email },
            false
        )[0];
        if (!enviado.isSuccess()) {
            return 'O email não foi enviado: ' + enviado.getErrors()[0].getMessage();
        }
        return 'Enviado para ' +
            negocio.Account.PersonEmail +
            ', com o ficheiro ' +
            cpcv.ContentDocument.Title +
            '. O email fica nas actividades do negócio.';
    }

    /** Para cada negocio, o ficheiro do CPCV com o nome mais alto, que e o da data mais recente. */
    private static Map<Id, ContentDocumentLink> cpcvMaisRecente(List<Id> negocios) {
        Map<Id, ContentDocumentLink> cpcvPorNegocio = new Map<Id, ContentDocumentLink>();
        for (ContentDocumentLink ligacao : [
            SELECT LinkedEntityId, ContentDocument.Title, ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :negocios AND ContentDocument.Title LIKE 'CPCV%'
            WITH USER_MODE
            ORDER BY ContentDocument.Title DESC
        ]) {
            if (!cpcvPorNegocio.containsKey(ligacao.LinkedEntityId)) {
                cpcvPorNegocio.put(ligacao.LinkedEntityId, ligacao);
            }
        }
        return cpcvPorNegocio;
    }

    public class Pedido {
        @InvocableVariable(label='Negócio' description='O negócio de particular cujo CPCV se envia.' required=true)
        public Id negocio;
    }

    public class Resposta {
        @InvocableVariable(label='Resultado' description='O que aconteceu: para quem foi enviado, ou porque não foi.')
        public String resultado;
    }
}
