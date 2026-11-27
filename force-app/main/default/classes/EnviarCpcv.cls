/**
 * Accao "Enviar o CPCV ao cliente", chamada pelo fluxo Enviar_CPCV (botao
 * Enviar CPCV do negocio, de particular e de frota).
 *
 * Envia ao cliente o email do contrato, com o PDF mais recente do contrato do
 * negocio em anexo, e guarda o email nas actividades do negocio:
 *   - particular: email CPCV Particular, para o email da conta do cliente;
 *   - frota: email CPCV Empresa, para o contacto principal do negocio (Contact
 *     Roles), porque uma empresa nao tem email proprio.
 *
 * O PDF e o que o CpcvAutomatico gera quando o negocio passa a CPCV. Numa
 * compra chama-se "CPCV — ..."; numa frota em leasing ou renting e o
 * "Contrato de Leasing — ..." ou "Contrato de Renting — ...". O nome acaba na
 * data do contrato (aaaa-mm-dd), por isso o nome mais alto e o mais recente.
 *
 * Quando nao pode enviar (falta o email, o contacto ou o contrato), diz
 * porque, para o comercial resolver e voltar a carregar no botao.
 */
public with sharing class EnviarCpcv {
    private static final String MODELO_PARTICULAR = 'CPCV_Particular';
    private static final String MODELO_EMPRESA = 'CPCV_Empresa';
    private static final String FROTA = 'Frota_B2B';

    @InvocableMethod(
        label='Enviar o CPCV ao cliente'
        description='Envia ao cliente o email do CPCV (ou do contrato de leasing/renting de uma frota) com o PDF mais recente do negócio em anexo. Devolve o que aconteceu.'
    )
    public static List<Resposta> enviar(List<Pedido> pedidos) {
        List<Id> negocios = new List<Id>();
        for (Pedido pedido : pedidos) {
            negocios.add(pedido.negocio);
        }
        Map<String, Id> modelos = new Map<String, Id>();
        for (EmailTemplate modelo : [
            SELECT Id, DeveloperName
            FROM EmailTemplate
            WHERE DeveloperName IN (:MODELO_PARTICULAR, :MODELO_EMPRESA)
        ]) {
            modelos.put(modelo.DeveloperName, modelo.Id);
        }
        Map<Id, Opportunity> dados = new Map<Id, Opportunity>(
            [
                SELECT
                    Id,
                    RecordType.DeveloperName,
                    ModalidadeDeFinanciamento__c,
                    Account.PersonContactId,
                    Account.PersonEmail,
                    (
                        SELECT ContactId, Contact.Email
                        FROM OpportunityContactRoles
                        WHERE IsPrimary = TRUE
                        LIMIT 1
                    )
                FROM Opportunity
                WHERE Id IN :negocios
                WITH USER_MODE
            ]
        );
        Map<Id, ContentDocumentLink> contratoPorNegocio = contratoMaisRecente(dados.values());

        List<Resposta> respostas = new List<Resposta>();
        for (Id negocio : negocios) {
            Opportunity dadosDoNegocio = dados.get(negocio);
            Resposta resposta = new Resposta();
            if (dadosDoNegocio == null) {
                resposta.resultado = 'Não foi encontrado o negócio.';
            } else if (dadosDoNegocio.RecordType.DeveloperName == FROTA) {
                resposta.resultado = enviarAEmpresa(
                    dadosDoNegocio,
                    contratoPorNegocio.get(negocio),
                    modelos.get(MODELO_EMPRESA)
                );
            } else {
                resposta.resultado = enviarAoParticular(
                    dadosDoNegocio,
                    contratoPorNegocio.get(negocio),
                    modelos.get(MODELO_PARTICULAR)
                );
            }
            respostas.add(resposta);
        }
        return respostas;
    }

    private static String enviarAoParticular(Opportunity negocio, ContentDocumentLink cpcv, Id modelo) {
        if (negocio.Account?.PersonContactId == null) {
            return 'Este negócio não é de um cliente particular.';
        }
        if (String.isBlank(negocio.Account.PersonEmail)) {
            return 'O cliente não tem email na conta: acrescente-o e volte a enviar.';
        }
        if (cpcv == null) {
            return semContrato(negocio);
        }
        return enviarUm(negocio, cpcv, modelo, negocio.Account.PersonContactId, negocio.Account.PersonEmail);
    }

    private static String enviarAEmpresa(Opportunity negocio, ContentDocumentLink contrato, Id modelo) {
        if (negocio.OpportunityContactRoles.isEmpty()) {
            return 'O negócio não tem contacto principal: acrescente-o em Contact Roles (marcado como Primary) e volte a enviar.';
        }
        OpportunityContactRole principal = negocio.OpportunityContactRoles[0];
        if (String.isBlank(principal.Contact.Email)) {
            return 'O contacto principal do negócio não tem email: acrescente-o no contacto e volte a enviar.';
        }
        if (contrato == null) {
            return semContrato(negocio);
        }
        return enviarUm(negocio, contrato, modelo, principal.ContactId, principal.Contact.Email);
    }

    private static String semContrato(Opportunity negocio) {
        return 'Ainda não há ' + documento(negocio) + ' neste negócio: o PDF é gerado quando o negócio passa a CPCV.';
    }

    private static String enviarUm(
        Opportunity negocio,
        ContentDocumentLink contrato,
        Id modelo,
        Id destinatario,
        String emailDoDestinatario
    ) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setTemplateId(modelo);
        email.setTargetObjectId(destinatario);
        email.setWhatId(negocio.Id);
        email.setEntityAttachments(new List<String>{ contrato.ContentDocument.LatestPublishedVersionId });
        email.setSaveAsActivity(true);

        Messaging.SendEmailResult enviado = Messaging.sendEmail(
            new List<Messaging.SingleEmailMessage>{ email },
            false
        )[0];
        if (!enviado.isSuccess()) {
            return 'O email não foi enviado: ' + enviado.getErrors()[0].getMessage();
        }
        return 'Enviado para ' +
            emailDoDestinatario +
            ', com o ficheiro ' +
            contrato.ContentDocument.Title +
            '. O email fica nas actividades do negócio.';
    }

    /** "CPCV", ou "Contrato de Leasing"/"Contrato de Renting" numa frota em locacao: o comeco do nome do PDF. */
    private static String documento(Opportunity negocio) {
        return CpcvAutomatico.nomeDoDocumento(negocio.RecordType.DeveloperName, negocio.ModalidadeDeFinanciamento__c);
    }

    /**
     * Para cada negocio, o PDF do contrato que lhe corresponde hoje (o CPCV numa
     * compra, o contrato de leasing ou renting numa locacao) com o nome mais
     * alto, que e o da data mais recente.
     */
    private static Map<Id, ContentDocumentLink> contratoMaisRecente(List<Opportunity> negocios) {
        Map<Id, String> documentoPorNegocio = new Map<Id, String>();
        for (Opportunity negocio : negocios) {
            documentoPorNegocio.put(negocio.Id, documento(negocio));
        }
        Map<Id, ContentDocumentLink> contratoPorNegocio = new Map<Id, ContentDocumentLink>();
        for (ContentDocumentLink ligacao : [
            SELECT LinkedEntityId, ContentDocument.Title, ContentDocument.LatestPublishedVersionId
            FROM ContentDocumentLink
            WHERE
                LinkedEntityId IN :documentoPorNegocio.keySet()
                AND (ContentDocument.Title LIKE 'CPCV%'
                OR ContentDocument.Title LIKE 'Contrato de %')
            WITH USER_MODE
            ORDER BY ContentDocument.Title DESC
        ]) {
            Id negocio = ligacao.LinkedEntityId;
            Boolean eDoDocumentoCerto = ligacao.ContentDocument.Title.startsWith(documentoPorNegocio.get(negocio));
            if (eDoDocumentoCerto && !contratoPorNegocio.containsKey(negocio)) {
                contratoPorNegocio.put(negocio, ligacao);
            }
        }
        return contratoPorNegocio;
    }

    public class Pedido {
        @InvocableVariable(label='Negócio' description='O negócio cujo CPCV (ou contrato) se envia.' required=true)
        public Id negocio;
    }

    public class Resposta {
        @InvocableVariable(label='Resultado' description='O que aconteceu: para quem foi enviado, ou porque não foi.')
        public String resultado;
    }
}
