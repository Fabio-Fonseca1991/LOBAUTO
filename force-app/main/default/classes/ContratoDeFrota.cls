/**
 * Ao ganhar um negocio de frota com um plano de manutencao, poe cada viatura
 * vendida no contrato de servico da frota, ao preco do plano.
 * Chamada pelo fluxo Criar_Contrato_de_Frota_em_Ganho.
 *
 * O contrato de servico e a manutencao que a Lobauto se compromete a fazer.
 * Por isso:
 * - sem plano de manutencao vendido nao ha contrato nenhum;
 * - cada viatura coberta e uma linha do contrato com o produto do plano, ao
 *   preco e ao desconto da linha do plano no negocio (nunca ao preco da
 *   viatura), e tem o seu entitlement, como nas vendas a particulares;
 * - o plano cobre tantas viaturas quantas a quantidade da sua linha;
 * - cada viatura fica coberta o tempo do seu plano, a contar da entrega (sem
 *   data de entrega, da data do CPCV).
 *
 * Se o comercial escolheu um contrato que o cliente ja tem, as viaturas entram
 * nesse (saltando as que ja la estao). Senao cria-se um contrato novo:
 * - comeca na entrega das viaturas; sem data de entrega, na data do CPCV;
 * - dura o plano mais longo vendido;
 * - tem o tipo de frota das viaturas, ou Mista quando sao de varios tipos.
 *
 * O contrato novo so fica ligado ao negocio no fim, depois de ter as linhas.
 *
 * Le e escreve em modo de sistema ("WITH SYSTEM_MODE", "as system"): quem
 * ganha o negocio e o comercial, que nao ve todos os campos que o contrato
 * precisa, como a marca de plano de manutencao nas linhas.
 *
 * E "without sharing" porque mexe nas viaturas depois de elas passarem para o
 * cliente: a partilha de uma viatura segue a da conta, e o comercial pode nao
 * poder editar a conta do cliente. Corre so a partir do fluxo, ao ganhar.
 */
public without sharing class ContratoDeFrota {
    private static final Set<String> TIPOS_DE_FROTA = new Set<String>{ 'Ligeiros', 'Comerciais Ligeiros', 'Pesados' };
    private static final String TIPO_DE_ENTITLEMENT = 'Plano de Manutenção';

    @InvocableMethod(
        label='Pôr as viaturas no contrato de manutenção'
        description='Ao ganhar uma frota com plano de manutenção, cobre cada viatura no contrato de serviço, ao preço do plano.'
    )
    public static void cobrirAoGanhar(List<Id> negocioIds) {
        List<Opportunity> negocios = [
            SELECT
                Id,
                Name,
                AccountId,
                Account.Name,
                OwnerId,
                Pricebook2Id,
                DataCPCV__c,
                CloseDate,
                DataPrevistaDeEntrega__c,
                ContratoDeServico__c,
                (
                    SELECT
                        EhPlanoDeManutencao__c,
                        Product2.DuracaoDoPlanoMeses__c,
                        Viatura__c,
                        Viatura__r.Name,
                        Viatura__r.Segmento__c,
                        PricebookEntryId,
                        Quantity,
                        UnitPrice,
                        Discount
                    FROM OpportunityLineItems
                    ORDER BY CreatedDate, Id
                )
            FROM Opportunity
            WHERE Id IN :negocioIds
            WITH SYSTEM_MODE
        ];

        // 1. Os contratos novos, so para quem vendeu um plano e nao escolheu contrato.
        Map<Id, ServiceContract> contratoNovo = new Map<Id, ServiceContract>();
        for (Opportunity negocio : negocios) {
            if (!linhasDePlano(negocio).isEmpty() && negocio.ContratoDeServico__c == null) {
                contratoNovo.put(negocio.Id, novoContrato(negocio));
            }
        }
        insert as system contratoNovo.values();

        // O contrato onde cada negocio poe as viaturas, e as viaturas que ele ja cobre.
        Map<Id, Id> contratoDoNegocio = new Map<Id, Id>();
        for (Opportunity negocio : negocios) {
            if (contratoNovo.containsKey(negocio.Id)) {
                contratoDoNegocio.put(negocio.Id, contratoNovo.get(negocio.Id).Id);
            } else if (!linhasDePlano(negocio).isEmpty()) {
                contratoDoNegocio.put(negocio.Id, negocio.ContratoDeServico__c);
            }
        }
        // Numa consulta com sub-consulta so se pode usar uma variavel simples.
        List<Id> contratoIds = contratoDoNegocio.values();
        Map<Id, ServiceContract> contratos = new Map<Id, ServiceContract>(
            [
                SELECT Id, (SELECT AssetId FROM ContractLineItems)
                FROM ServiceContract
                WHERE Id IN :contratoIds
                WITH SYSTEM_MODE
            ]
        );

        // 2. Uma linha de contrato e um entitlement por viatura coberta.
        List<ContractLineItem> linhasDoContrato = new List<ContractLineItem>();
        List<Entitlement> entitlements = new List<Entitlement>();
        List<Asset> viaturasCobertas = new List<Asset>();
        for (Opportunity negocio : negocios) {
            if (!contratoDoNegocio.containsKey(negocio.Id)) {
                continue;
            }
            ServiceContract contrato = contratos.get(contratoDoNegocio.get(negocio.Id));
            Date inicio = inicioDaCobertura(negocio);
            Set<Id> jaCobertas = new Set<Id>();
            for (ContractLineItem existente : contrato.ContractLineItems) {
                jaCobertas.add(existente.AssetId);
            }
            List<OpportunityLineItem> porCobrir = new List<OpportunityLineItem>();
            for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
                if (linha.Viatura__c != null && !jaCobertas.contains(linha.Viatura__c)) {
                    porCobrir.add(linha);
                }
            }
            for (OpportunityLineItem plano : linhasDePlano(negocio)) {
                // Um contrato de 36 meses acaba na vespera do aniversario.
                Date fim = inicio.addMonths(mesesDoPlano(plano)).addDays(-1);
                for (Integer i = 0; i < plano.Quantity && !porCobrir.isEmpty(); i++) {
                    OpportunityLineItem viatura = porCobrir.remove(0);
                    ContractLineItem linhaDoContrato = new ContractLineItem(
                        ServiceContractId = contrato.Id,
                        AssetId = viatura.Viatura__c,
                        PricebookEntryId = plano.PricebookEntryId,
                        Quantity = 1,
                        UnitPrice = plano.UnitPrice,
                        Discount = plano.Discount
                    );
                    linhasDoContrato.add(linhaDoContrato);
                    entitlements.add(
                        new Entitlement(
                            Name = ('Plano de Manutenção — ' + viatura.Viatura__r.Name).left(80),
                            Type = TIPO_DE_ENTITLEMENT,
                            AccountId = negocio.AccountId,
                            AssetId = viatura.Viatura__c,
                            ServiceContractId = contrato.Id,
                            StartDate = inicio,
                            EndDate = fim
                        )
                    );
                    viaturasCobertas.add(new Asset(Id = viatura.Viatura__c, ContratoFrota__c = contrato.Id));
                }
            }
        }
        insert as system linhasDoContrato;
        // Cada entitlement aponta para a linha do contrato da sua viatura, na mesma ordem.
        for (Integer i = 0; i < entitlements.size(); i++) {
            entitlements[i].ContractLineItemId = linhasDoContrato[i].Id;
        }
        insert as system entitlements;
        update as system viaturasCobertas;

        // 3. So agora o negocio fica com o contrato novo.
        List<Opportunity> comContrato = new List<Opportunity>();
        for (Id negocioId : contratoNovo.keySet()) {
            comContrato.add(new Opportunity(Id = negocioId, ContratoDeServico__c = contratoNovo.get(negocioId).Id));
        }
        update as system comContrato;
    }

    /** As linhas de plano de manutencao do negocio. */
    private static List<OpportunityLineItem> linhasDePlano(Opportunity negocio) {
        List<OpportunityLineItem> planos = new List<OpportunityLineItem>();
        for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
            if (linha.EhPlanoDeManutencao__c) {
                planos.add(linha);
            }
        }
        return planos;
    }

    private static ServiceContract novoContrato(Opportunity negocio) {
        Date inicio = inicioDaCobertura(negocio);
        // O contrato dura o plano mais longo: e o tempo da viatura coberta mais tempo.
        Integer meses = 0;
        for (OpportunityLineItem plano : linhasDePlano(negocio)) {
            meses = Math.max(meses, mesesDoPlano(plano));
        }
        return new ServiceContract(
            Name = ('Frota — ' + negocio.Account.Name).left(80),
            AccountId = negocio.AccountId,
            OwnerId = negocio.OwnerId,
            Pricebook2Id = negocio.Pricebook2Id,
            StartDate = inicio,
            Term = meses,
            // Um contrato de 36 meses acaba na vespera do aniversario.
            EndDate = inicio.addMonths(meses).addDays(-1),
            TipoDeFrota__c = tipoDeFrota(negocio),
            Description = 'Manutenção vendida no negócio ' + negocio.Name + '.'
        );
    }

    /** Quantos meses dura o plano (a regra Plano_tem_duracao garante que o diz). */
    private static Integer mesesDoPlano(OpportunityLineItem plano) {
        return plano.Product2.DuracaoDoPlanoMeses__c.intValue();
    }

    /** A cobertura comeca na entrega das viaturas; sem data de entrega, na data da compra. */
    private static Date inicioDaCobertura(Opportunity negocio) {
        if (negocio.DataPrevistaDeEntrega__c != null) {
            return negocio.DataPrevistaDeEntrega__c;
        }
        return dataDaCompra(negocio);
    }

    /** A data do CPCV; sem ela, a data de fecho. */
    private static Date dataDaCompra(Opportunity negocio) {
        if (negocio.DataCPCV__c != null) {
            return negocio.DataCPCV__c;
        }
        return negocio.CloseDate;
    }

    /** O tipo das viaturas vendidas, se for um so; senao Mista. Sem viaturas, fica em branco. */
    private static String tipoDeFrota(Opportunity negocio) {
        Set<String> tipos = new Set<String>();
        for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
            if (linha.Viatura__r != null) {
                tipos.add(linha.Viatura__r.Segmento__c);
            }
        }
        if (tipos.isEmpty()) {
            return null;
        }
        if (tipos.size() == 1 && TIPOS_DE_FROTA.containsAll(tipos)) {
            return new List<String>(tipos)[0];
        }
        return 'Mista';
    }
}
