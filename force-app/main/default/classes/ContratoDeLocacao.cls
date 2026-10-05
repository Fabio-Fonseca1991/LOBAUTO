/**
 * Ao ganhar uma frota em leasing ou renting, cria o contrato de locacao: o
 * Contract em que a Lobauto cede ao cliente as viaturas, que continuam suas.
 * Chamada pelo fluxo Criar_Contrato_de_Locacao_em_Ganho.
 *
 * O contrato guarda as condicoes que o cliente aceitou (modalidade, prazo,
 * mensalidade, entrada, residual, taxa) e o que a Lobauto pos nas viaturas (o
 * custo de aquisicao), para se saber quanto a locacao rende. Fica activo logo:
 * o cliente assinou-o na fase CPCV. Cada viatura passa a apontar para ele, com
 * o valor que deve ter no fim.
 *
 * Quem entrega as viaturas ao cliente (estado Em Contrato) e o fluxo Entregar
 * Viaturas em Ganho; a manutencao do renting, o contrato de servico do fluxo
 * Criar Contrato de Frota em Ganho.
 *
 * Le e escreve em modo de sistema ("WITH SYSTEM_MODE", "as system"): quem
 * ganha o negocio e o comercial, que so le os contratos.
 *
 * E "without sharing" porque mexe nas viaturas depois de elas passarem para o
 * cliente: a partilha de uma viatura segue a da conta, e o comercial pode nao
 * poder editar a conta do cliente. Corre so a partir do fluxo, ao ganhar.
 */
public without sharing class ContratoDeLocacao {
    private static final Integer MESES_SEM_PRAZO = 36;

    @InvocableMethod(
        label='Criar o contrato de leasing ou renting'
        description='Ao ganhar uma frota em leasing ou renting, cria e activa o contrato de locacao e liga-lhe as viaturas.'
    )
    public static void criarAoGanhar(List<Id> negocioIds) {
        // Um negocio reaberto por um administrador e ganho outra vez ja tem o seu
        // contrato: nao se cria outro, que duplicava a receita nos relatorios.
        Set<Id> jaTemContrato = new Set<Id>();
        for (Contract existente : [SELECT Negocio__c FROM Contract WHERE Negocio__c IN :negocioIds WITH SYSTEM_MODE]) {
            jaTemContrato.add(existente.Negocio__c);
        }
        List<Id> semContrato = new List<Id>();
        for (Id negocioId : negocioIds) {
            if (!jaTemContrato.contains(negocioId)) {
                semContrato.add(negocioId);
            }
        }

        List<Opportunity> negocios = [
            SELECT
                Id,
                Name,
                AccountId,
                Account.Name,
                OwnerId,
                ModalidadeDeFinanciamento__c,
                PrazoContratoMeses__c,
                ValorResidual__c,
                ValorDeEntrada__c,
                Mensalidade__c,
                DataCPCV__c,
                CloseDate,
                DataPrevistaDeEntrega__c,
                (
                    SELECT Viatura__c, TotalPrice, Viatura__r.Product2.PrecoDeCusto__c
                    FROM OpportunityLineItems
                    WHERE Viatura__c != NULL
                )
            FROM Opportunity
            WHERE Id IN :semContrato
            WITH SYSTEM_MODE
        ];

        // A mensalidade das viaturas e a taxa so existem na proposta aceite.
        Map<Id, Quote> propostaAceite = new Map<Id, Quote>();
        for (Quote proposta : [
            SELECT OpportunityId, MensalidadeViaturas__c, TaxaAnual__c
            FROM Quote
            WHERE OpportunityId IN :semContrato AND Status = 'Accepted'
            WITH SYSTEM_MODE
        ]) {
            propostaAceite.put(proposta.OpportunityId, proposta);
        }

        // 1. Um contrato por negocio, primeiro em rascunho.
        Map<Id, Contract> contratoDoNegocio = new Map<Id, Contract>();
        for (Opportunity negocio : negocios) {
            contratoDoNegocio.put(negocio.Id, novoContrato(negocio, propostaAceite.get(negocio.Id)));
        }
        insert as system contratoDoNegocio.values();

        // 2. Um contrato so fica activo depois de existir.
        List<Contract> activos = new List<Contract>();
        for (Contract contrato : contratoDoNegocio.values()) {
            activos.add(new Contract(Id = contrato.Id, Status = 'Activated'));
        }
        update as system activos;

        // 3. Cada viatura aponta para o contrato, com o valor que deve ter no fim.
        List<Asset> viaturas = new List<Asset>();
        for (Opportunity negocio : negocios) {
            Decimal percentagem = percentagemResidual(negocio);
            for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
                viaturas.add(
                    new Asset(
                        Id = linha.Viatura__c,
                        ContratoDeLocacao__c = contratoDoNegocio.get(negocio.Id).Id,
                        ValorResidualEstimado__c = (linha.TotalPrice * percentagem / 100).setScale(2)
                    )
                );
            }
        }
        update as system viaturas;
    }

    private static Contract novoContrato(Opportunity negocio, Quote proposta) {
        Decimal valorDasViaturas = 0;
        Decimal custoDeAquisicao = 0;
        for (OpportunityLineItem linha : negocio.OpportunityLineItems) {
            valorDasViaturas += linha.TotalPrice;
            if (linha.Viatura__r.Product2.PrecoDeCusto__c != null) {
                custoDeAquisicao += linha.Viatura__r.Product2.PrecoDeCusto__c;
            }
        }
        Decimal entrada = negocio.ValorDeEntrada__c == null ? 0 : negocio.ValorDeEntrada__c;
        Decimal percentagem = percentagemResidual(negocio);

        Contract contrato = new Contract(
            Name = (negocio.ModalidadeDeFinanciamento__c + ' — ' + negocio.Account.Name).left(80),
            AccountId = negocio.AccountId,
            OwnerId = negocio.OwnerId,
            Status = 'Draft',
            StartDate = inicio(negocio),
            ContractTerm = negocio.PrazoContratoMeses__c == null
                ? MESES_SEM_PRAZO
                : negocio.PrazoContratoMeses__c.intValue(),
            Modalidade__c = negocio.ModalidadeDeFinanciamento__c,
            Mensalidade__c = negocio.Mensalidade__c,
            ValorDeEntrada__c = negocio.ValorDeEntrada__c,
            ValorFinanciado__c = valorDasViaturas - entrada,
            PercentagemResidual__c = percentagem,
            ValorResidual__c = (valorDasViaturas * percentagem / 100).setScale(2),
            NumeroDeViaturas__c = negocio.OpportunityLineItems.size(),
            CustoDeAquisicao__c = custoDeAquisicao,
            Negocio__c = negocio.Id,
            Description = 'Criado ao ganhar o negócio ' + negocio.Name + '.'
        );
        if (proposta != null) {
            contrato.MensalidadeViaturas__c = proposta.MensalidadeViaturas__c;
            contrato.TaxaAnual__c = proposta.TaxaAnual__c;
        }
        return contrato;
    }

    /** O contrato comeca na entrega das viaturas; sem ela, na assinatura; sem nenhuma, no fecho. */
    private static Date inicio(Opportunity negocio) {
        if (negocio.DataPrevistaDeEntrega__c != null) {
            return negocio.DataPrevistaDeEntrega__c;
        }
        if (negocio.DataCPCV__c != null) {
            return negocio.DataCPCV__c;
        }
        return negocio.CloseDate;
    }

    /** O residual e uma percentagem: 30 quer dizer 30%. */
    private static Decimal percentagemResidual(Opportunity negocio) {
        return negocio.ValorResidual__c == null ? 0 : negocio.ValorResidual__c;
    }
}
