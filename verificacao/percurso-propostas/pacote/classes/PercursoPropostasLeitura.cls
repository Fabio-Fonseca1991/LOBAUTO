/**
 * PERCURSO DAS PROPOSTAS, parte 2b de 5: as LEITURAS, todas em MODO DE UTILIZADOR.
 *
 * Todas as leituras do percurso passam por aqui: Database.queryWithBinds com
 * AccessLevel.USER_MODE, com os campos filtrados pelo que o utilizador em
 * runAs pode ler (os que faltam ficam anotados no relatorio, uma vez). Uma
 * leitura recusada nao rebenta o percurso: fica no relatorio com a mensagem da
 * org. As contagens "SIS" (sistema) so servem para comparar com o que o
 * utilizador ve (contratos e encomendas que um comercial pode nao ver).
 *
 * Um teste desfaz tudo e um deploy so de validacao nao grava nada.
 */
@IsTest
public with sharing class PercursoPropostasLeitura {
    private static final List<String> C_QUOTE = new List<String>{
        'st=Status',
        'tot=TotalPrice',
        'desc=Discount',
        'dv=DescontoDeVolume__c',
        'n=LineItemCount',
        'mens=Mensalidade__c'
    };
    private static final List<String> C_NEGOCIO = new List<String>{
        'etapa=StageName',
        'valor=Amount',
        'aceite=ValorAceite__c',
        'prop=EstadoDaProposta__c',
        'viat=ViaturasNoNegocio__c',
        'linhas=NumeroDeLinhas__c',
        'modal=ModalidadeDeFinanciamento__c'
    };

    // ---------------------------------------------------------------- ler (modo de utilizador)

    private static List<String> nomes(List<String> pares) {
        List<String> campos = new List<String>();
        for (String par : pares) {
            campos.add(par.contains('=') ? par.substringAfter('=') : par);
        }
        return campos;
    }

    /** SELECT em modo de utilizador, so com os campos que o utilizador pode ler (os outros ficam anotados uma vez). */
    public static List<SObject> ler(SObjectType tipo, List<String> campos, String filtro, Map<String, Object> variaveis) {
        Schema.DescribeSObjectResult objeto = tipo.getDescribe();
        String nomeDoObjeto = objeto.getName();
        List<SObject> vazio = new List<SObject>();
        if (Limits.getQueries() >= 92) {
            PercursoPropostasBase.notaUmaVez('soql' + Limits.getQueries(), 'leitura de ' + nomeDoObjeto + ' saltada: SOQL ' + Limits.getQueries());
            return vazio;
        }
        if (!objeto.isAccessible()) {
            PercursoPropostasBase.notaUmaVez('obj' + nomeDoObjeto, 'SEM ACESSO de leitura ao objecto ' + nomeDoObjeto);
            return vazio;
        }
        Map<String, Schema.SObjectField> mapa = objeto.fields.getMap();
        List<String> boas = new List<String>();
        for (String campo : campos) {
            Schema.SObjectField definicao = mapa.get(campo.toLowerCase());
            if (definicao == null) {
                PercursoPropostasBase.notaUmaVez('x' + nomeDoObjeto + campo, 'campo inexistente ' + nomeDoObjeto + '.' + campo);
            } else if (definicao.getDescribe().isAccessible()) {
                boas.add(campo);
            } else {
                PercursoPropostasBase.notaUmaVez('f' + nomeDoObjeto + campo, 'sem acesso de leitura a ' + nomeDoObjeto + '.' + campo);
            }
        }
        String consulta =
            'SELECT Id' +
            (boas.isEmpty() ? '' : ', ' + String.join(boas, ', ')) +
            ' FROM ' +
            nomeDoObjeto +
            ' WHERE ' +
            filtro;
        try {
            return Database.queryWithBinds(consulta, variaveis, AccessLevel.USER_MODE);
        } catch (Exception falha) {
            PercursoPropostasBase.nota('LEITURA RECUSADA ' + nomeDoObjeto + ': ' + PercursoPropostasBase.cortar(falha.getMessage(), 150));
            return vazio;
        }
    }

    public static String fmt(Object valor) {
        if (valor == null) {
            return '-';
        }
        if (valor instanceof Decimal) {
            return ((Decimal) valor).setScale(2).toPlainString();
        }
        String texto = String.valueOf(valor);
        return texto.length() > 45 ? texto.left(45) + '~' : texto;
    }

    /** O valor cru de um campo, ou null se nao foi lido (sem acesso). */
    public static Object g(SObject registo, String campo) {
        try {
            return registo.get(campo);
        } catch (Exception falha) {
            return null;
        }
    }

    /** O valor de um campo, ou ? se nao foi lido (sem acesso). */
    public static String v(SObject registo, String campo) {
        try {
            return fmt(registo.get(campo));
        } catch (Exception falha) {
            return '?';
        }
    }

    public static SObject um(SObjectType tipo, List<String> pares, Id alvo) {
        List<SObject> lista = ler(tipo, nomes(pares), 'Id = :alvo', new Map<String, Object>{ 'alvo' => alvo });
        return lista.isEmpty() ? null : lista[0];
    }

    private static String resumoDe(SObject registo, List<String> pares) {
        List<String> partes = new List<String>();
        for (String par : pares) {
            partes.add(par.substringBefore('=') + '=' + v(registo, par.substringAfter('=')));
        }
        return String.join(partes, ' ');
    }

    public static String resumoQuote(Id cotacaoId) {
        SObject q = um(Quote.SObjectType, C_QUOTE, cotacaoId);
        return q == null ? 'cotacao ilegivel' : resumoDe(q, C_QUOTE);
    }

    public static String estadoQuote(Id cotacaoId) {
        SObject q = um(Quote.SObjectType, C_QUOTE, cotacaoId);
        return q == null ? '?' : v(q, 'Status');
    }

    public static String resumoNegocio(Id negocioId) {
        SObject n = um(Opportunity.SObjectType, C_NEGOCIO, negocioId);
        return n == null ? 'negocio ilegivel' : resumoDe(n, C_NEGOCIO);
    }

    /** O que o proprio negocio diz que falta para o CPCV (campo de formula da Lobauto). */
    public static String faltaParaCpcv(Id negocioId) {
        SObject n = um(Opportunity.SObjectType, new List<String>{ 'FaltaParaCPCV__c' }, negocioId);
        return n == null ? '?' : PercursoPropostasBase.cortar(v(n, 'FaltaParaCPCV__c'), 90);
    }

    public static String linhasDaQuote(Id cotacaoId) {
        List<SObject> lista = ler(
            QuoteLineItem.SObjectType,
            new List<String>{ 'Quantity', 'Discount' },
            'QuoteId = :alvo ORDER BY CreatedDate',
            new Map<String, Object>{ 'alvo' => cotacaoId }
        );
        List<String> partes = new List<String>();
        for (SObject linha : lista) {
            partes.add(v(linha, 'Quantity') + 'x(d' + v(linha, 'Discount') + ')');
        }
        return 'linhas ' + lista.size() + ': ' + String.join(partes, ' ');
    }

    /** As linhas do negocio, as viaturas que prometem e o estado de cada uma. */
    public static String viaturasDoNegocio(Id negocioId, Id contaId) {
        List<SObject> linhasDoNegocio = ler(
            OpportunityLineItem.SObjectType,
            new List<String>{ 'Viatura__c', 'EhPlanoDeManutencao__c' },
            'OpportunityId = :alvo',
            new Map<String, Object>{ 'alvo' => negocioId }
        );
        Set<Id> viaturas = new Set<Id>();
        Integer planos = 0;
        Integer vazias = 0;
        for (SObject linha : linhasDoNegocio) {
            if (g(linha, 'Viatura__c') != null) {
                viaturas.add((Id) g(linha, 'Viatura__c'));
            } else if (g(linha, 'EhPlanoDeManutencao__c') instanceof Boolean && (Boolean) g(linha, 'EhPlanoDeManutencao__c')) {
                planos++;
            } else {
                vazias++;
            }
        }
        String inicio = 'linhas=' + linhasDoNegocio.size() + ' planos=' + planos + ' semViatura=' + vazias;
        if (viaturas.isEmpty()) {
            return inicio + ' viaturas=0';
        }
        List<SObject> ativos = ler(
            Asset.SObjectType,
            new List<String>{ 'EstadoDeStock__c', 'AccountId', 'Encomenda__c', 'ContratoFrota__c' },
            'Id IN :alvo',
            new Map<String, Object>{ 'alvo' => viaturas }
        );
        Map<String, Integer> porEstado = new Map<String, Integer>();
        Integer naConta = 0;
        Integer encomendadas = 0;
        Integer comContrato = 0;
        for (SObject ativo : ativos) {
            String estado = v(ativo, 'EstadoDeStock__c');
            porEstado.put(estado, (porEstado.containsKey(estado) ? porEstado.get(estado) : 0) + 1);
            Id dono = (Id) g(ativo, 'AccountId');
            if (dono != null && dono == contaId) {
                naConta++;
            }
            if (g(ativo, 'Encomenda__c') != null) {
                encomendadas++;
            }
            if (g(ativo, 'ContratoFrota__c') != null) {
                comContrato++;
            }
        }
        return inicio +
            ' viaturas=' +
            ativos.size() +
            '/' +
            viaturas.size() +
            ' estados=' +
            JSON.serialize(porEstado) +
            ' naContaDoCliente=' +
            naConta +
            ' emEncomenda=' +
            encomendadas +
            ' comContrato=' +
            comContrato;
    }

    /** As encomendas a fabrica do negocio: o que o utilizador ve e, em SIS (sistema), quantas existem de facto. */
    public static String encomendasDoNegocio(Id negocioId) {
        Map<String, Object> alvo = new Map<String, Object>{ 'alvo' => negocioId };
        List<SObject> encomendas = ler(
            Order.SObjectType,
            new List<String>{ 'Status', 'TotalAmount' },
            'OpportunityId = :alvo',
            alvo
        );
        List<SObject> itens = ler(OrderItem.SObjectType, new List<String>{ 'Quantity' }, 'Order.OpportunityId = :alvo', alvo);
        Decimal unidades = 0;
        for (SObject item : itens) {
            Decimal quantidade = (Decimal) g(item, 'Quantity');
            if (quantidade != null) {
                unidades += quantidade;
            }
        }
        String estado = encomendas.isEmpty() ? '-' : v(encomendas[0], 'Status');
        return 'encomendas visto=' +
            encomendas.size() +
            ' SIS=' +
            PercursoPropostasSistema.contar('Order', 'OpportunityId = :alvo', alvo) +
            ' estado=' +
            estado +
            ' linhas=' +
            itens.size() +
            ' unidades=' +
            unidades;
    }

    public static String contratosDoNegocio(Id negocioId) {
        Map<String, Object> alvo = new Map<String, Object>{ 'alvo' => negocioId };
        List<SObject> contratos = ler(Contract.SObjectType, new List<String>{ 'NumeroDeViaturas__c' }, 'Negocio__c = :alvo', alvo);
        return 'contratos visto=' +
            contratos.size() +
            ' SIS=' +
            PercursoPropostasSistema.contar('Contract', 'Negocio__c = :alvo', alvo) +
            ' contratoDeServicoNoNegocioSIS=' +
            PercursoPropostasSistema.contar('Opportunity', 'Id = :alvo AND ContratoDeServico__c != NULL', alvo);
    }

    public static String documentosPdf(List<Id> cotacoes) {
        List<SObject> docs = ler(
            QuoteDocument.SObjectType,
            new List<String>{ 'QuoteId' },
            'QuoteId IN :alvo',
            new Map<String, Object>{ 'alvo' => cotacoes }
        );
        return 'QuoteDocument visto=' + docs.size() + ' em ' + cotacoes.size() + ' cotacoes';
    }

}
