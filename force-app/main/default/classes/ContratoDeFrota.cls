/**
 * Ao ganhar um negocio de frota sem contrato de servico escolhido, cria o
 * contrato da frota, poe nele cada viatura vendida e liga-o ao negocio.
 * Chamada pelo fluxo Criar_Contrato_de_Frota_em_Ganho.
 *
 * Quando o comercial escolhe um contrato que o cliente ja tem, quem poe as
 * viaturas no contrato e o fluxo Cobrir_Viaturas_no_Contrato. Aqui isso tem
 * de ser feito ja: o contrato so existe depois de o negocio ser gravado como
 * Ganho, e esse fluxo nao volta a correr na mesma gravacao. As viaturas entram
 * no contrato antes de ele ser ligado ao negocio; se o fluxo correr nessa
 * ligacao, encontra-as ja cobertas e nao as repete.
 *
 * O contrato novo:
 * - comeca na entrega das viaturas; sem data de entrega, na data do CPCV;
 * - dura o plano de manutencao vendido; sem plano, o prazo do contrato do
 *   negocio; sem nenhum dos dois, 36 meses, o plano mais curto;
 * - tem o tipo de frota das viaturas, ou Mista quando sao de varios tipos.
 *
 * Le e escreve em modo de sistema ("WITH SYSTEM_MODE", "as system"): quem
 * ganha o negocio e o comercial, que nao ve todos os campos que o contrato
 * precisa, como a marca de plano de manutencao nas linhas.
 */
public with sharing class ContratoDeFrota {
    private static final Integer MESES_SEM_PLANO_NEM_PRAZO = 36;
    private static final Set<String> TIPOS_DE_FROTA = new Set<String>{ 'Ligeiros', 'Comerciais Ligeiros', 'Pesados' };

    @InvocableMethod(
        label='Criar o contrato da frota'
        description='Cria o contrato de servico de uma frota ganha sem contrato e liga-o ao negocio.'
    )
    public static void criarAoGanhar(List<Id> negocioIds) {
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
                PrazoContratoMeses__c,
                (
                    SELECT
                        EhPlanoDeManutencao__c,
                        Product2.DuracaoDoPlanoMeses__c,
                        Viatura__c,
                        Viatura__r.Segmento__c,
                        PricebookEntryId,
                        Quantity,
                        UnitPrice
                    FROM OpportunityLineItems
                )
            FROM Opportunity
            WHERE Id IN :negocioIds AND ContratoDeServico__c = NULL
            WITH SYSTEM_MODE
        ];

        // 1. O contrato de cada negocio.
        Map<Id, ServiceContract> contratoDoNegocio = new Map<Id, ServiceContract>();
        for (Opportunity negocio : negocios) {
            contratoDoNegocio.put(negocio.Id, novoContrato(negocio));
        }
        insert as system contratoDoNegocio.values();

        // 2. Cada viatura vendida entra no contrato: uma linha de contrato por
        //    viatura, e a viatura fica a apontar para o contrato.
        List<ContractLineItem> linhasDoContrato = new List<ContractLineItem>();
        List<Asset> viaturasCobertas = new List<Asset>();
        for (Opportunity negocio : negocios) {
            Id contratoId = contratoDoNegocio.get(negocio.Id).Id;
            for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
                if (linha.Viatura__c != null) {
                    linhasDoContrato.add(
                        new ContractLineItem(
                            ServiceContractId = contratoId,
                            AssetId = linha.Viatura__c,
                            PricebookEntryId = linha.PricebookEntryId,
                            Quantity = linha.Quantity,
                            UnitPrice = linha.UnitPrice
                        )
                    );
                    viaturasCobertas.add(new Asset(Id = linha.Viatura__c, ContratoFrota__c = contratoId));
                }
            }
        }
        insert as system linhasDoContrato;
        update as system viaturasCobertas;

        // 3. So agora o negocio fica com o contrato.
        List<Opportunity> comContrato = new List<Opportunity>();
        for (Id negocioId : contratoDoNegocio.keySet()) {
            comContrato.add(
                new Opportunity(Id = negocioId, ContratoDeServico__c = contratoDoNegocio.get(negocioId).Id)
            );
        }
        update as system comContrato;
    }

    private static ServiceContract novoContrato(Opportunity negocio) {
        Date inicio = negocio.DataPrevistaDeEntrega__c;
        if (inicio == null) {
            inicio = dataDaCompra(negocio);
        }
        Integer meses = mesesDoContrato(negocio);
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
            Description = 'Criado ao ganhar o negócio ' + negocio.Name + '.'
        );
    }

    /** A data do CPCV; sem ela, a data de fecho. */
    private static Date dataDaCompra(Opportunity negocio) {
        if (negocio.DataCPCV__c != null) {
            return negocio.DataCPCV__c;
        }
        return negocio.CloseDate;
    }

    /** A duracao do plano vendido; sem plano, o prazo do negocio; sem nenhum, 36 meses. */
    private static Integer mesesDoContrato(Opportunity negocio) {
        for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
            if (linha.EhPlanoDeManutencao__c && linha.Product2.DuracaoDoPlanoMeses__c != null) {
                return linha.Product2.DuracaoDoPlanoMeses__c.intValue();
            }
        }
        if (negocio.PrazoContratoMeses__c != null) {
            return negocio.PrazoContratoMeses__c.intValue();
        }
        return MESES_SEM_PLANO_NEM_PRAZO;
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
