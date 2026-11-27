/**
 * PERCURSO DAS PROPOSTAS, parte 1 de 5: o que corre em MODO DE SISTEMA.
 *
 * Esta classe e so de montagem e de diagnostico, nunca do percurso em si:
 * escolher os dois utilizadores, uma conta de cliente, criar o negocio de
 * frota (por conversao de uma lead, como faz PercursoComercialB2BTest), ver
 * que modelos tem stock livre, achar o pedido de aprovacao pendente e contar
 * registos que o utilizador pode nao ver. E "without sharing" de proposito:
 * ve tudo. Nada do que ela faz e prova de que um passo funciona para um
 * utilizador; essa prova esta na PercursoPropostasBase (modo de utilizador).
 *
 * UM TESTE DESFAZ TUDO: nada do que isto cria fica no org, e um deploy so de
 * validacao (--dry-run) nao grava nada.
 */
@IsTest
public without sharing class PercursoPropostasSistema {
    public static final String FAMILIA_PLANOS = 'Planos de Manutenção';
    public static final String CONTA_DO_STOCK = 'Lobauto — Stock';
    public static final String FORNECEDOR = 'Mercedes-Benz Portugal';

    /** O motivo do ultimo erro de montagem, para o relatorio o dizer. */
    public static String erro;

    public class Modelos {
        public PricebookEntry modelo;
        public PricebookEntry plano;
        public Integer livres = 0;
    }

    public class Pendente {
        public Id id;
        public Id atorId;
    }

    /** Um utilizador activo pelo nome de utilizador (o campo estavel: Username, unico no org). */
    public static User utilizador(String nomeDeUtilizador) {
        List<User> lista = [
            SELECT Id, Name, Username
            FROM User
            WHERE Username = :nomeDeUtilizador AND IsActive = TRUE
            LIMIT 1
        ];
        if (lista.isEmpty()) {
            Assert.fail('Falta o utilizador activo com Username ' + nomeDeUtilizador + ': o percurso nao pode correr.');
        }
        return lista[0];
    }

    /** Uma empresa cliente com NIF e morada de facturacao (o CPCV exige-os); nunca a conta de stock nem o fornecedor. */
    public static Account contaCliente() {
        List<Account> lista = [
            SELECT Id, Name, NIF__c, BillingStreet, BillingCity
            FROM Account
            WHERE
                RecordType.DeveloperName = 'Business_Account'
                AND Name NOT IN (:CONTA_DO_STOCK, :FORNECEDOR)
                AND NIF__c != NULL
                AND BillingStreet != NULL
                AND BillingCity != NULL
            ORDER BY Name
            LIMIT 1
        ];
        if (lista.isEmpty()) {
            Assert.fail('Nao ha nenhuma conta de empresa com NIF e morada para servir de cliente.');
        }
        return lista[0];
    }

    /** A lead de empresa convertida para a conta: devolve o negocio de frota, ou null (e o motivo em erro). */
    public static Id negocioDeFrota(Account conta, String nomeDoNegocio) {
        erro = null;
        List<RecordType> tipos = [
            SELECT Id
            FROM RecordType
            WHERE SobjectType = 'Lead' AND DeveloperName = 'Empresa_B2B'
            LIMIT 1
        ];
        if (tipos.isEmpty()) {
            erro = 'Falta o tipo de registo Empresa_B2B da lead.';
            return null;
        }
        Lead lead = new Lead(
            RecordTypeId = tipos[0].Id,
            LastName = 'Percurso',
            FirstName = 'Propostas',
            Company = conta.Name,
            Email = 'percurso.propostas.' + Math.abs(Crypto.getRandomInteger()) + '@exemplo-lobauto.pt',
            LeadSource = 'Partner Referral'
        );
        Database.DMLOptions semDuplicados = new Database.DMLOptions();
        semDuplicados.DuplicateRuleHeader.AllowSave = true;
        Database.SaveResult gravou = Database.insert(lead, semDuplicados);
        if (!gravou.isSuccess()) {
            erro = 'Lead: ' + gravou.getErrors()[0].getMessage();
            return null;
        }
        Database.LeadConvert conversao = new Database.LeadConvert();
        conversao.setLeadId(lead.Id);
        conversao.setConvertedStatus([SELECT ApiName FROM LeadStatus WHERE IsConverted = TRUE LIMIT 1].ApiName);
        conversao.setAccountId(conta.Id);
        conversao.setOpportunityName(nomeDoNegocio);
        Database.LeadConvertResult resultado = Database.convertLead(conversao, false);
        if (!resultado.isSuccess()) {
            erro = 'Conversao: ' + resultado.getErrors()[0].getMessage();
            return null;
        }
        return resultado.getOpportunityId();
    }

    /** Montagem (sistema): entrega o negocio a outro dono. Se a org recusar, o motivo fica em erro. */
    public static void entregarA(Id negocioId, Id donoId) {
        erro = null;
        Database.SaveResult mudou = Database.update(new Opportunity(Id = negocioId, OwnerId = donoId), false);
        if (!mudou.isSuccess()) {
            erro = 'Entrega do negocio ao dono: ' + mudou.getErrors()[0].getMessage();
        }
    }

    /** O catalogo que o negocio recebeu da automatizacao (Definir_Price_Book_por_Funil). */
    public static Id catalogoDe(Id negocioId) {
        return [SELECT Pricebook2Id FROM Opportunity WHERE Id = :negocioId].Pricebook2Id;
    }

    public static String tipoDoNegocio(Id negocioId) {
        Opportunity negocio = [SELECT RecordType.DeveloperName, StageName FROM Opportunity WHERE Id = :negocioId];
        return negocio.RecordType.DeveloperName + '/' + negocio.StageName;
    }

    /**
     * O modelo e o plano de manutencao do catalogo. "Abundante": o modelo com
     * mais viaturas livres em stock (quantas ha, nao reservadas a negocios
     * abertos). "Escasso": o que tem menos livres mas pelo menos uma, para a
     * proposta poder pedir mais do que ha e obrigar a encomendar a fabrica.
     */
    public static Modelos modelos(Id catalogoId, Boolean escasso) {
        Map<Id, Integer> livres = new Map<Id, Integer>();
        for (AggregateResult linha : [
            SELECT Product2Id prod, COUNT(Id) qtd
            FROM Asset
            WHERE
                EstadoDeStock__c = 'Em Stock'
                AND Id NOT IN (
                    SELECT Viatura__c
                    FROM OpportunityLineItem
                    WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL
                )
            GROUP BY Product2Id
        ]) {
            livres.put((Id) linha.get('prod'), (Integer) linha.get('qtd'));
        }
        Modelos resultado = new Modelos();
        Set<Id> comLivres = livres.keySet();
        for (PricebookEntry entrada : [
            SELECT Id, UnitPrice, Product2Id, Product2.Name
            FROM PricebookEntry
            WHERE
                Pricebook2Id = :catalogoId
                AND IsActive = TRUE
                AND Product2.Family != :FAMILIA_PLANOS
                AND Product2Id IN :comLivres
            ORDER BY Product2.Name
        ]) {
            Integer quantas = livres.get(entrada.Product2Id);
            Boolean melhor = resultado.modelo == null || (escasso ? quantas < resultado.livres : quantas > resultado.livres);
            if (melhor) {
                resultado.modelo = entrada;
                resultado.livres = quantas;
            }
        }
        List<PricebookEntry> planos = [
            SELECT Id, UnitPrice, Product2Id, Product2.Name
            FROM PricebookEntry
            WHERE Pricebook2Id = :catalogoId AND IsActive = TRUE AND Product2.Family = :FAMILIA_PLANOS
            ORDER BY Product2.Name
            LIMIT 1
        ];
        resultado.plano = planos.isEmpty() ? null : planos[0];
        return resultado;
    }

    /** Os pedidos de aprovacao pendentes de um registo, e a quem esperam. Preparacao do passo, nao e leitura do percurso. */
    public static List<Pendente> pendentes(Id registoId) {
        List<Pendente> lista = new List<Pendente>();
        for (ProcessInstanceWorkitem trabalho : [
            SELECT Id, ActorId
            FROM ProcessInstanceWorkitem
            WHERE ProcessInstance.TargetObjectId = :registoId AND ProcessInstance.Status = 'Pending'
            ORDER BY CreatedDate
        ]) {
            Pendente pendente = new Pendente();
            pendente.id = trabalho.Id;
            pendente.atorId = trabalho.ActorId;
            lista.add(pendente);
        }
        return lista;
    }

    /** Contagem em modo de sistema, so para comparar com o que o utilizador ve (diagnostico). */
    public static Integer contar(String objeto, String filtro, Map<String, Object> variaveis) {
        return Database.countQueryWithBinds(
            'SELECT COUNT() FROM ' + objeto + ' WHERE ' + filtro,
            variaveis,
            AccessLevel.SYSTEM_MODE
        );
    }

    /** O fornecedor das encomendas: se existe, de que tipo e de quem e (diagnostico). */
    public static String fornecedor() {
        List<Account> lista = [
            SELECT Id, RecordType.DeveloperName, Owner.Name
            FROM Account
            WHERE Name = :FORNECEDOR
            LIMIT 1
        ];
        if (lista.isEmpty()) {
            return 'SIS ' + FORNECEDOR + ' nao existe';
        }
        return 'SIS ' + FORNECEDOR + ' existe, tipo=' + lista[0].RecordType.DeveloperName + ', dono=' + lista[0].Owner.Name;
    }
}
