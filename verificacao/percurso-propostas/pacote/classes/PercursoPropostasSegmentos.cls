/**
 * PERCURSO DAS PROPOSTAS, parte 3 de 5: os segmentos sem aprovacao.
 *
 * Cada metodo publico e UM segmento da viagem, feito por um utilizador (o
 * "ator") num negocio de frota que e dele ou do outro. Regista o que aconteceu
 * e o que a automatizacao da Lobauto fez; nunca afirma que um passo funciona.
 * O relatorio sai no Assert.fail do fim (ver PercursoPropostasBase).
 *
 * Um teste desfaz tudo e um deploy so de validacao nao grava nada.
 * Test.startTest() e Test.stopTest() uma so vez por metodo: o PDF da proposta
 * e uma tarefa em fila (Queueable) e so corre no stopTest.
 *
 *  - construir : criar a cotacao com linhas, mudar uma linha, apagar uma linha,
 *                desconto de volume, ensaio (savepoint + rollback), apresentar
 *                dentro dos limites, mexer depois de apresentada, proposta nova.
 *  - fechar    : apresentar, o cliente aceita COM stock, Negociacao, CPCV, Ganho,
 *                viaturas na conta do cliente, contratos.
 *  - semStock  : o mesmo, mas a pedir mais viaturas do que as livres: a primeira
 *                vez que o caminho da encomenda a fabrica corre neste org.
 *  - perda     : perder o negocio com motivo e concorrente (depois de aceite).
 */
@IsTest
public with sharing class PercursoPropostasSegmentos {
    private static final String PROPOSTA = 'Proposta / Cotação';
    private static final String NEGOCIACAO = 'Negociação';

    // ------------------------------------------------------------------ construir

    public static void construir(PercursoPropostasBase.Quem ator, PercursoPropostasBase.Quem dono) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('construir', ator, dono, false);
        Test.startTest();
        System.runAs(c.ator) {
            construirPassos(c);
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    private static void construirPassos(PercursoPropostasBase.Ctx c) {
        PercursoPropostasBase.Passo p = PercursoPropostasBase.etapa(c, PROPOSTA);
        PercursoPropostasBase.registar('01 negocio para ' + PROPOSTA, p, PercursoPropostasLeitura.resumoNegocio(c.negocioId));

        p = PercursoPropostasBase.novaCotacao(c, 'Pronto pagamento');
        PercursoPropostasBase.registar('02 criar cotacao', p, PercursoPropostasLeitura.resumoQuote(p.regId));
        if (!p.ok) {
            return;
        }
        Id q1 = p.regId;

        PercursoPropostasBase.Passo linhaModelo = PercursoPropostasBase.novaLinha(q1, c.modelo, 3);
        PercursoPropostasBase.registar('03a linha do modelo x3', linhaModelo, '');
        PercursoPropostasBase.Passo linhaPlano = PercursoPropostasBase.novaLinha(q1, c.plano, 3);
        PercursoPropostasBase.registar(
            '03b linha do plano x3',
            linhaPlano,
            PercursoPropostasLeitura.resumoQuote(q1) + ' | ' + PercursoPropostasLeitura.linhasDaQuote(q1)
        );

        if (linhaModelo.ok) {
            p = PercursoPropostasBase.atualizar(new QuoteLineItem(Id = linhaModelo.regId, Quantity = 2));
            PercursoPropostasBase.registar(
                '04 mudar a linha do modelo para x2',
                p,
                PercursoPropostasLeitura.resumoQuote(q1) + ' | ' + PercursoPropostasLeitura.linhasDaQuote(q1)
            );
        }
        if (linhaPlano.ok) {
            p = PercursoPropostasBase.apagar(linhaPlano.regId);
            PercursoPropostasBase.registar(
                '05 apagar a linha do plano',
                p,
                PercursoPropostasLeitura.resumoQuote(q1) + ' | ' + PercursoPropostasLeitura.linhasDaQuote(q1)
            );
        }

        p = PercursoPropostasBase.atualizar(new Quote(Id = q1, DescontoDeVolume__c = 3));
        PercursoPropostasBase.registar(
            '06 desconto de volume 3%',
            p,
            PercursoPropostasLeitura.resumoQuote(q1) + ' | ' + PercursoPropostasLeitura.linhasDaQuote(q1)
        );

        ensaiarDesconto(q1);

        p = PercursoPropostasBase.estado(q1, 'Presented');
        PercursoPropostasBase.registar(
            '08 apresentar dentro dos limites',
            p,
            PercursoPropostasLeitura.resumoQuote(q1) + ' || ' + PercursoPropostasLeitura.resumoNegocio(c.negocioId)
        );

        p = PercursoPropostasBase.atualizar(new Quote(Id = q1, DescontoDeVolume__c = 4));
        PercursoPropostasBase.registar(
            '09 mudar o desconto depois de apresentada',
            p,
            PercursoPropostasLeitura.resumoQuote(q1)
        );

        p = PercursoPropostasBase.novaCotacao(c, 'Pronto pagamento');
        PercursoPropostasBase.registar('10 proposta nova depois de apresentar', p, PercursoPropostasLeitura.resumoQuote(p.regId));
        if (p.ok) {
            PercursoPropostasBase.Passo l = PercursoPropostasBase.novaLinha(p.regId, c.modelo, 1);
            PercursoPropostasBase.registar('10b linha da proposta nova', l, '');
            PercursoPropostasBase.nota(
                'a anterior agora: ' +
                PercursoPropostasLeitura.resumoQuote(q1) +
                ' || negocio: ' +
                PercursoPropostasLeitura.resumoNegocio(c.negocioId)
            );
            p = PercursoPropostasBase.estado(p.regId, 'Presented');
            PercursoPropostasBase.registar('11 apresentar a proposta nova', p, PercursoPropostasLeitura.resumoQuote(p.regId));
        }
    }

    /** O ensaio: muda dentro de um savepoint, le os totais, volta atras, le outra vez. Nao e para criar nada. */
    private static void ensaiarDesconto(Id cotacaoId) {
        Integer filas = Limits.getQueueableJobs();
        Integer emails = Limits.getEmailInvocations();
        Savepoint ponto = Database.setSavepoint();
        PercursoPropostasBase.Passo p = PercursoPropostasBase.atualizar(new Quote(Id = cotacaoId, DescontoDeVolume__c = 8));
        String dentro = PercursoPropostasLeitura.resumoQuote(cotacaoId);
        Database.rollback(ponto);
        String depois = PercursoPropostasLeitura.resumoQuote(cotacaoId);
        PercursoPropostasBase.registar(
            '07 ensaio: desconto 8% num savepoint',
            p,
            'dentro: ' +
            dentro +
            ' || depois do rollback: ' +
            depois +
            ' || filas+' +
            (Limits.getQueueableJobs() - filas) +
            ' emails+' +
            (Limits.getEmailInvocations() - emails)
        );
    }

    // ------------------------------------------------------------------ fechar / semStock

    public static void fechar(PercursoPropostasBase.Quem ator, PercursoPropostasBase.Quem dono) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('fechar', ator, dono, false);
        Test.startTest();
        System.runAs(c.ator) {
            ateGanho(c, 2, true, false);
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    public static void semStock(PercursoPropostasBase.Quem ator, PercursoPropostasBase.Quem dono) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('semStock', ator, dono, true);
        Test.startTest();
        System.runAs(c.ator) {
            // Pede mais duas viaturas do que as livres: as livres reservam-se, as duas que faltam encomendam-se.
            ateGanho(c, c.livres + 2, false, true);
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    private static void ateGanho(PercursoPropostasBase.Ctx c, Integer quantas, Boolean comPlano, Boolean mostrarEncomendas) {
        PercursoPropostasBase.Passo p = PercursoPropostasBase.etapa(c, PROPOSTA);
        PercursoPropostasBase.registar('01 negocio para ' + PROPOSTA, p, PercursoPropostasLeitura.resumoNegocio(c.negocioId));

        p = PercursoPropostasBase.novaCotacao(c, 'Pronto pagamento');
        PercursoPropostasBase.registar('02 criar cotacao', p, '');
        if (!p.ok) {
            return;
        }
        Id q = p.regId;
        p = PercursoPropostasBase.novaLinha(q, c.modelo, quantas);
        PercursoPropostasBase.registar('03 linha do modelo x' + quantas + ' (livres ' + c.livres + ')', p, '');
        if (comPlano) {
            p = PercursoPropostasBase.novaLinha(q, c.plano, quantas);
            PercursoPropostasBase.registar('03b linha do plano x' + quantas, p, '');
        }

        p = PercursoPropostasBase.estado(q, 'Presented');
        PercursoPropostasBase.registar(
            '04 apresentar',
            p,
            PercursoPropostasLeitura.resumoQuote(q) + ' || ' + PercursoPropostasLeitura.resumoNegocio(c.negocioId)
        );

        p = PercursoPropostasBase.estado(q, 'Accepted');
        PercursoPropostasBase.registar(
            '05 o cliente aceita',
            p,
            PercursoPropostasLeitura.resumoQuote(q) + ' || ' + PercursoPropostasLeitura.resumoNegocio(c.negocioId)
        );
        PercursoPropostasBase.nota('viaturas: ' + PercursoPropostasLeitura.viaturasDoNegocio(c.negocioId, c.conta.Id));
        if (mostrarEncomendas) {
            PercursoPropostasBase.nota(
                PercursoPropostasLeitura.encomendasDoNegocio(c.negocioId) + ' || ' + PercursoPropostasSistema.fornecedor()
            );
        }

        p = PercursoPropostasBase.etapa(c, NEGOCIACAO);
        PercursoPropostasBase.registar(
            '06 negocio para ' + NEGOCIACAO,
            p,
            PercursoPropostasLeitura.viaturasDoNegocio(c.negocioId, c.conta.Id)
        );
        PercursoPropostasBase.nota('falta para o CPCV: ' + PercursoPropostasLeitura.faltaParaCpcv(c.negocioId));

        p = PercursoPropostasBase.atualizar(
            new Opportunity(
                Id = c.negocioId,
                StageName = 'CPCV',
                DataPrevistaDeEntrega__c = Date.today().addDays(45),
                ValorDoSinal__c = 1000
            )
        );
        PercursoPropostasBase.registar('07 CPCV (entrega +45 dias, sinal 1000)', p, PercursoPropostasLeitura.resumoNegocio(c.negocioId));

        p = PercursoPropostasBase.etapa(c, 'Ganho');
        PercursoPropostasBase.registar('08 Ganho', p, PercursoPropostasLeitura.resumoNegocio(c.negocioId));
        PercursoPropostasBase.nota('viaturas: ' + PercursoPropostasLeitura.viaturasDoNegocio(c.negocioId, c.conta.Id));
        PercursoPropostasBase.nota(PercursoPropostasLeitura.contratosDoNegocio(c.negocioId));
    }

    // ------------------------------------------------------------------ perda

    public static void perda(PercursoPropostasBase.Quem ator, PercursoPropostasBase.Quem dono) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('perda', ator, dono, false);
        Test.startTest();
        System.runAs(c.ator) {
            perdaPassos(c);
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    private static void perdaPassos(PercursoPropostasBase.Ctx c) {
        PercursoPropostasBase.Passo p = PercursoPropostasBase.etapa(c, PROPOSTA);
        PercursoPropostasBase.registar('01 negocio para ' + PROPOSTA, p, '');
        p = PercursoPropostasBase.novaCotacao(c, 'Pronto pagamento');
        PercursoPropostasBase.registar('02 criar cotacao', p, '');
        if (!p.ok) {
            return;
        }
        Id q = p.regId;
        p = PercursoPropostasBase.novaLinha(q, c.modelo, 1);
        PercursoPropostasBase.registar('03 linha do modelo x1', p, '');
        p = PercursoPropostasBase.estado(q, 'Presented');
        PercursoPropostasBase.registar('04 apresentar', p, PercursoPropostasLeitura.resumoQuote(q));
        p = PercursoPropostasBase.estado(q, 'Accepted');
        PercursoPropostasBase.registar('05 o cliente aceita', p, PercursoPropostasLeitura.resumoQuote(q));
        p = PercursoPropostasBase.etapa(c, NEGOCIACAO);
        PercursoPropostasBase.registar(
            '06 negocio para ' + NEGOCIACAO,
            p,
            PercursoPropostasLeitura.viaturasDoNegocio(c.negocioId, c.conta.Id)
        );

        p = PercursoPropostasBase.atualizar(new Opportunity(Id = c.negocioId, StageName = 'Perdido'));
        PercursoPropostasBase.registar('07 perder sem motivo', p, '');
        p = PercursoPropostasBase.atualizar(
            new Opportunity(Id = c.negocioId, StageName = 'Perdido', MotivoDePerda__c = 'Escolheu concorrente')
        );
        PercursoPropostasBase.registar('08 perder: motivo "Escolheu concorrente" sem concorrente', p, '');
        p = PercursoPropostasBase.atualizar(
            new Opportunity(
                Id = c.negocioId,
                StageName = 'Perdido',
                MotivoDePerda__c = 'Escolheu concorrente',
                MainCompetitors__c = 'Auto Sueco'
            )
        );
        PercursoPropostasBase.registar('09 perder com motivo e concorrente', p, PercursoPropostasLeitura.resumoNegocio(c.negocioId));
        PercursoPropostasBase.nota('viaturas: ' + PercursoPropostasLeitura.viaturasDoNegocio(c.negocioId, c.conta.Id));
        PercursoPropostasBase.nota(
            'o que fica: cotacao ' +
            PercursoPropostasLeitura.estadoQuote(q) +
            ' || ' +
            PercursoPropostasLeitura.encomendasDoNegocio(c.negocioId)
        );
    }
}
