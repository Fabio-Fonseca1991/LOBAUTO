/**
 * Da ao cartao "Ja e cliente?" da lead de frota (LWC lobautoLeadCliente) a conta
 * da empresa da lead, se ela ja for cliente da Lobauto, e o que essa conta ja
 * tem: os negocios, as viaturas (com o fim do contrato de cada uma) e os
 * contratos de manutencao.
 *
 * A empresa encontra-se pelo nome: a conta de empresa com o mesmo nome que o
 * campo Empresa da lead. Sem essa conta devolve null, e o cartao diz que e uma
 * empresa nova. As consultas correm WITH USER_MODE: o cartao so mostra o que o
 * utilizador pode ver.
 */
public with sharing class LobautoClienteDaLeadController {
    private static final String CONTA_DE_EMPRESA = 'Business_Account';

    @AuraEnabled(cacheable=true)
    public static Cliente getCliente(String empresa) {
        if (String.isBlank(empresa)) {
            return null;
        }

        List<Account> contas = [
            SELECT Id, Name
            FROM Account
            WHERE Name = :empresa AND RecordType.DeveloperName = :CONTA_DE_EMPRESA
            WITH USER_MODE
            ORDER BY CreatedDate
            LIMIT 1
        ];
        if (contas.isEmpty()) {
            return null;
        }
        Account conta = contas[0];

        Cliente cliente = new Cliente();
        cliente.contaId = conta.Id;
        cliente.nomeDaConta = conta.Name;
        // Os negocios mais recentes primeiro. toLabel devolve o nome da fase
        // como o utilizador o ve, e nao o valor interno.
        cliente.negocios = [
            SELECT Id, Name, toLabel(StageName), Amount, CloseDate
            FROM Opportunity
            WHERE AccountId = :conta.Id
            WITH USER_MODE
            ORDER BY CloseDate DESC
            LIMIT 10
        ];
        cliente.viaturas = [
            SELECT Id, Name, Matricula__c, Product2.Name, ContratoFrota__r.EndDate
            FROM Asset
            WHERE AccountId = :conta.Id
            WITH USER_MODE
            ORDER BY Name
            LIMIT 50
        ];
        // Os contratos que acabam primeiro vem primeiro: sao as renovacoes mais proximas.
        cliente.contratos = [
            SELECT Id, Name, StartDate, EndDate
            FROM ServiceContract
            WHERE AccountId = :conta.Id
            WITH USER_MODE
            ORDER BY EndDate
            LIMIT 10
        ];
        return cliente;
    }

    /** A conta da empresa e o que ela ja tem na Lobauto. */
    public class Cliente {
        @AuraEnabled
        public Id contaId;
        @AuraEnabled
        public String nomeDaConta;
        @AuraEnabled
        public List<Opportunity> negocios = new List<Opportunity>();
        @AuraEnabled
        public List<Asset> viaturas = new List<Asset>();
        @AuraEnabled
        public List<ServiceContract> contratos = new List<ServiceContract>();
    }
}
