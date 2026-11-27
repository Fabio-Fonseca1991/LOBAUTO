/**
 * A encomenda a fabrica. Quando o cliente aceita uma proposta de frota e o
 * stock livre nao chega, as viaturas que faltam encomendam-se a Mercedes-Benz.
 * A CotacaoAceite chama encomendarOQueFalta() depois de ter posto nas linhas
 * as viaturas livres em stock.
 *
 * - Uma encomenda (Order) por negocio, a conta Mercedes-Benz Portugal e ligada
 *   ao negocio, com uma linha por modelo em falta: a quantidade que falta, ao
 *   preco de custo do modelo. Fica logo Encomendada, porque e feita quando o
 *   cliente aceita.
 * - Cada viatura encomendada e ja uma viatura (Asset): nova, Em Transito, na
 *   conta do stock, sem matricula nem VIN, que se preenchem quando chegar. Fica
 *   logo na linha vazia do negocio, que e o que a promete ao cliente. Assim o
 *   negocio pode ir ao CPCV e ser ganho com viaturas ainda a caminho.
 *
 * Quando as compras marcam a encomenda como Recebida, o fluxo
 * Receber_Encomenda chama receber(): a viatura que um negocio aberto espera
 * fica Reservada para ele; a que nenhum negocio espera fica Em Stock. A de um
 * negocio ja ganho ja nao esta Em Transito (ficou Vendido ou Em Contrato) e
 * fica como esta.
 *
 * E "without sharing" e escreve em modo de sistema: quem aceita a proposta e o
 * comercial, que nao cria encomendas nem viaturas, e o stock e de uma conta
 * que ele so le.
 */
public without sharing class EncomendaAFabrica {
    public static final String FORNECEDOR = 'Mercedes-Benz Portugal';
    private static final String CONTA_DO_STOCK = 'Lobauto — Stock';
    private static final String ENCOMENDADA = 'Encomendada';
    private static final String EM_TRANSITO = 'Em Trânsito';

    /** Encomenda uma viatura para cada linha de viatura ainda vazia dos negocios. */
    public static void encomendarOQueFalta(Set<Id> negocioIds) {
        // 1. As linhas de viatura que ficaram sem viatura, por negocio.
        Map<Id, List<OpportunityLineItem>> vaziasDoNegocio = new Map<Id, List<OpportunityLineItem>>();
        for (OpportunityLineItem linha : [
            SELECT
                Id,
                OpportunityId,
                Opportunity.Name,
                Opportunity.Pricebook2Id,
                PricebookEntryId,
                Product2Id,
                Product2.Name,
                Product2.PrecoDeCusto__c,
                Product2.RecordType.DeveloperName
            FROM OpportunityLineItem
            WHERE OpportunityId IN :negocioIds AND Viatura__c = NULL AND EhPlanoDeManutencao__c = FALSE
            WITH SYSTEM_MODE
            ORDER BY CreatedDate, Id
        ]) {
            if (!vaziasDoNegocio.containsKey(linha.OpportunityId)) {
                vaziasDoNegocio.put(linha.OpportunityId, new List<OpportunityLineItem>());
            }
            vaziasDoNegocio.get(linha.OpportunityId).add(linha);
        }
        if (vaziasDoNegocio.isEmpty()) {
            return;
        }

        // 2. Uma encomenda por negocio, a Mercedes-Benz.
        Account stock = contaDoStock();
        Id fornecedor = contaDoFornecedor(stock.OwnerId);
        Map<Id, Order> encomendaDoNegocio = new Map<Id, Order>();
        for (Id negocioId : vaziasDoNegocio.keySet()) {
            OpportunityLineItem primeira = vaziasDoNegocio.get(negocioId)[0];
            encomendaDoNegocio.put(
                negocioId,
                new Order(
                    AccountId = fornecedor,
                    OpportunityId = negocioId,
                    Pricebook2Id = primeira.Opportunity.Pricebook2Id,
                    EffectiveDate = Date.today(),
                    Status = ENCOMENDADA,
                    Description = ('Viaturas em falta no stock para o negócio ' +
                        primeira.Opportunity.Name +
                        '.')
                        .left(32000)
                )
            );
        }
        insert as system encomendaDoNegocio.values();

        // 3. Uma linha da encomenda por modelo, com a quantidade que falta, ao custo do modelo.
        List<OrderItem> linhasDaEncomenda = new List<OrderItem>();
        for (Id negocioId : vaziasDoNegocio.keySet()) {
            Map<Id, OrderItem> linhaDoModelo = new Map<Id, OrderItem>();
            for (OpportunityLineItem vazia : vaziasDoNegocio.get(negocioId)) {
                OrderItem linha = linhaDoModelo.get(vazia.Product2Id);
                if (linha == null) {
                    Decimal custo = vazia.Product2.PrecoDeCusto__c;
                    linha = new OrderItem(
                        OrderId = encomendaDoNegocio.get(negocioId).Id,
                        PricebookEntryId = vazia.PricebookEntryId,
                        Quantity = 0,
                        UnitPrice = custo == null ? 0 : custo
                    );
                    linhaDoModelo.put(vazia.Product2Id, linha);
                }
                linha.Quantity += 1;
            }
            linhasDaEncomenda.addAll(linhaDoModelo.values());
        }
        insert as system linhasDaEncomenda;

        // 4. Uma viatura Em Transito por linha vazia, posta logo nessa linha.
        Map<String, Id> tipoDeViatura = new Map<String, Id>();
        for (RecordType tipo : [
            SELECT Id, DeveloperName
            FROM RecordType
            WHERE SobjectType = 'Asset'
            WITH SYSTEM_MODE
        ]) {
            tipoDeViatura.put(tipo.DeveloperName, tipo.Id);
        }
        List<Asset> encomendadas = new List<Asset>();
        List<OpportunityLineItem> linhasAPreencher = new List<OpportunityLineItem>();
        for (Id negocioId : vaziasDoNegocio.keySet()) {
            for (OpportunityLineItem vazia : vaziasDoNegocio.get(negocioId)) {
                encomendadas.add(
                    new Asset(
                        Name = (vazia.Product2.Name.removeStart('Mercedes-Benz ') + ' — em encomenda').left(255),
                        AccountId = stock.Id,
                        Product2Id = vazia.Product2Id,
                        RecordTypeId = tipoDeViatura.get(vazia.Product2.RecordType.DeveloperName),
                        Status = 'Purchased',
                        Price = vazia.Product2.PrecoDeCusto__c,
                        Quantity = 1,
                        Condicao__c = 'Novo',
                        EstadoDeStock__c = EM_TRANSITO,
                        Encomenda__c = encomendaDoNegocio.get(negocioId).Id,
                        Description = ('Encomendada à Mercedes-Benz para o negócio ' +
                            vazia.Opportunity.Name +
                            '.')
                            .left(32000)
                    )
                );
                linhasAPreencher.add(vazia);
            }
        }
        insert as system encomendadas;

        List<OpportunityLineItem> preenchidas = new List<OpportunityLineItem>();
        for (Integer i = 0; i < linhasAPreencher.size(); i++) {
            preenchidas.add(new OpportunityLineItem(Id = linhasAPreencher[i].Id, Viatura__c = encomendadas[i].Id));
        }
        update as system preenchidas;
    }

    @InvocableMethod(
        label='Receber a encomenda'
        description='Quando a encomenda chega, cada viatura fica reservada para o negócio que a espera, ou em stock.'
    )
    public static void receber(List<Id> encomendaIds) {
        List<Asset> aCaminho = [
            SELECT Id
            FROM Asset
            WHERE Encomenda__c IN :encomendaIds AND EstadoDeStock__c = :EM_TRANSITO
            WITH SYSTEM_MODE
        ];
        List<Id> aCaminhoIds = new List<Id>(new Map<Id, Asset>(aCaminho).keySet());

        // As viaturas que um negocio ainda aberto tem numa linha.
        Set<Id> esperadas = new Set<Id>();
        for (OpportunityLineItem linha : [
            SELECT Viatura__c
            FROM OpportunityLineItem
            WHERE Viatura__c IN :aCaminhoIds AND Opportunity.IsClosed = FALSE
            WITH SYSTEM_MODE
        ]) {
            esperadas.add(linha.Viatura__c);
        }

        List<Asset> chegadas = new List<Asset>();
        for (Asset viatura : aCaminho) {
            if (esperadas.contains(viatura.Id)) {
                // Se o negocio se perder, o fluxo da perda devolve-a ao stock.
                chegadas.add(
                    new Asset(Id = viatura.Id, EstadoDeStock__c = 'Reservado', EstadoAntesReserva__c = 'Em Stock')
                );
            } else {
                chegadas.add(new Asset(Id = viatura.Id, EstadoDeStock__c = 'Em Stock'));
            }
        }
        update as system chegadas;
    }

    /**
     * A conta Lobauto — Stock, que detem as viaturas da Lobauto: e la que ficam
     * as viaturas encomendadas. Sem ela nao se encomenda, e o erro diz porque.
     */
    private static Account contaDoStock() {
        List<Account> contas = [SELECT Id, OwnerId FROM Account WHERE Name = :CONTA_DO_STOCK WITH SYSTEM_MODE LIMIT 1];
        if (contas.isEmpty()) {
            throw new EncomendaException(
                'Falta a conta ' + CONTA_DO_STOCK + ', onde ficam as viaturas encomendadas à Mercedes-Benz.'
            );
        }
        return contas[0];
    }

    /** A conta da Mercedes-Benz; criada na primeira encomenda, com o mesmo dono da conta do stock. */
    private static Id contaDoFornecedor(Id dono) {
        List<Account> fornecedores = [SELECT Id FROM Account WHERE Name = :FORNECEDOR WITH SYSTEM_MODE LIMIT 1];
        if (!fornecedores.isEmpty()) {
            return fornecedores[0].Id;
        }
        Account fornecedor = new Account(
            Name = FORNECEDOR,
            // Nao e um cliente: Type = Other fica fora da regra de partilha das contas de empresa, por isso o
            // comercial ve a conta (e a encomenda) mas nao a edita, como a conta do stock.
            Type = 'Other',
            OwnerId = dono,
            RecordTypeId = Account.SObjectType.getDescribe()
                .getRecordTypeInfosByDeveloperName()
                .get('Business_Account')
                .getRecordTypeId(),
            Description = 'A Mercedes-Benz, a quem a Lobauto encomenda as viaturas que faltam no stock.'
        );
        insert as system fornecedor;
        return fornecedor.Id;
    }

    public class EncomendaException extends Exception {
    }
}
