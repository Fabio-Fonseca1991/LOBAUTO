/**
 * PERCURSO DAS PROPOSTAS, parte 4 de 5: os segmentos com aprovacao.
 *
 * Cada pedido de aprovacao corre com Approval.process dentro de System.runAs
 * do utilizador que o faz (submeter: o ator; decidir: quem o pedido espera, que
 * se descobre no org, nunca se assume). O trabalho pendente ("workitem") e
 * encontrado em modo de sistema, so para saber a quem pertence e qual decidir;
 * tudo o que se le para o relatorio e em modo de utilizador.
 *
 *  - aprovar              : acima dos limites (7%) o "apresentar" directo e recusado; envia-se,
 *                           alguem que nao e o destinatario tenta decidir, o destinatario aprova;
 *                           depois 12% (dois patamares: Direccao Comercial e CEO).
 *  - rejeitarERecolher    : o destinatario rejeita; o ator corrige o desconto e apresenta;
 *                           depois outra proposta enviada e recolhida pelo ator.
 *  - cruzado              : quem cria a cotacao e quem a envia nao sao a mesma pessoa
 *                           (o processo so deixa o dono enviar: ver o que a org diz).
 *  - ensaioApresentar     : apresentar dentro de um savepoint e voltar atras: fica alguma
 *                           tarefa em fila, algum PDF?
 *
 * Um teste desfaz tudo e um deploy so de validacao nao grava nada.
 */
@IsTest
public with sharing class PercursoPropostasAprovacao {
    private static final String PROPOSTA = 'Proposta / Cotação';

    // ------------------------------------------------------------------ ferramentas

    /** Etapa certa, cotacao nova, uma viatura e o desconto pedido; devolve a cotacao, ou null se algo foi recusado. */
    private static Id cotacaoComDesconto(PercursoPropostasBase.Ctx c, Integer desconto, String rotulo) {
        PercursoPropostasBase.Passo p;
        if (c.cotacoes.isEmpty()) {
            p = PercursoPropostasBase.etapa(c, PROPOSTA);
            PercursoPropostasBase.registar(rotulo + ' negocio para ' + PROPOSTA, p, '');
        }
        p = PercursoPropostasBase.novaCotacao(c, 'Pronto pagamento');
        PercursoPropostasBase.registar(rotulo + ' criar cotacao', p, '');
        if (!p.ok) {
            return null;
        }
        Id cotacaoId = p.regId;
        p = PercursoPropostasBase.novaLinha(cotacaoId, c.modelo, 1);
        PercursoPropostasBase.registar(rotulo + ' linha do modelo x1', p, '');
        if (desconto > 0) {
            p = PercursoPropostasBase.atualizar(new Quote(Id = cotacaoId, DescontoDeVolume__c = desconto));
            PercursoPropostasBase.registar(
                rotulo + ' desconto de volume ' + desconto + '%',
                p,
                PercursoPropostasLeitura.resumoQuote(cotacaoId)
            );
        }
        return cotacaoId;
    }

    private static void enviar(PercursoPropostasBase.Ctx c, Id cotacaoId, String rotulo) {
        PercursoPropostasBase.Passo p = PercursoPropostasBase.submeter(cotacaoId, 'percurso de teste');
        PercursoPropostasBase.registar(
            rotulo + ' enviar para aprovacao',
            p,
            PercursoPropostasLeitura.resumoQuote(cotacaoId) + ' instancia=' + p.info
        );
    }

    private static User utilizadorDe(PercursoPropostasBase.Ctx c, Id utilizadorId) {
        if (utilizadorId == c.ricardo.Id) {
            return c.ricardo;
        }
        return utilizadorId == c.fabio.Id ? c.fabio : null;
    }

    /** O pedido pendente da cotacao (o primeiro), ou null. Tem de correr fora de qualquer runAs? Nao: so le em sistema. */
    private static PercursoPropostasSistema.Pendente primeiroPendente(Id cotacaoId) {
        List<PercursoPropostasSistema.Pendente> lista = PercursoPropostasSistema.pendentes(cotacaoId);
        return lista.isEmpty() ? null : lista[0];
    }

    /** Quem nao e o destinatario do pedido tenta decidir (a org deixa? o que diz?). Chamar fora de qualquer runAs. */
    private static void foraDeVez(PercursoPropostasBase.Ctx c, Id cotacaoId, String rotulo) {
        PercursoPropostasSistema.Pendente pendente = primeiroPendente(cotacaoId);
        if (pendente == null) {
            PercursoPropostasBase.nota(rotulo + ': sem pedido pendente (nao ha o que decidir fora de vez)');
            return;
        }
        User destinatario = utilizadorDe(c, pendente.atorId);
        User outro = destinatario == null || destinatario.Id == c.fabio.Id ? c.ricardo : c.fabio;
        PercursoPropostasBase.nota(
            rotulo +
            ': o pedido espera por ' +
            PercursoPropostasBase.nomeDe(c, pendente.atorId) +
            '; tenta decidir ' +
            PercursoPropostasBase.nomeDe(c, outro.Id)
        );
        System.runAs(outro) {
            PercursoPropostasBase.Passo p = PercursoPropostasBase.decidir(pendente.id, 'Approve', 'fora de vez');
            PercursoPropostasBase.registar(rotulo + ' (como ' + PercursoPropostasBase.nomeDe(c, outro.Id) + ')', p, 'instancia=' + p.info);
        }
    }

    /** O destinatario do pedido decide (Approve, Reject); depois o ator le o resultado. Chamar fora de qualquer runAs. */
    private static void decidirComoDestinatario(PercursoPropostasBase.Ctx c, Id cotacaoId, String acao, String rotulo) {
        PercursoPropostasSistema.Pendente pendente = primeiroPendente(cotacaoId);
        if (pendente == null) {
            PercursoPropostasBase.nota(rotulo + ': sem pedido pendente');
            return;
        }
        User destinatario = utilizadorDe(c, pendente.atorId);
        if (destinatario == null) {
            PercursoPropostasBase.nota(rotulo + ': o pedido espera por um terceiro (' + pendente.atorId + '), nao por Ricardo nem Fabio');
            return;
        }
        System.runAs(destinatario) {
            PercursoPropostasBase.Passo p = PercursoPropostasBase.decidir(pendente.id, acao, 'percurso de teste');
            PercursoPropostasBase.registar(
                rotulo + ' (como ' + PercursoPropostasBase.nomeDe(c, destinatario.Id) + ')',
                p,
                'instancia=' + p.info
            );
        }
        System.runAs(c.ator) {
            PercursoPropostasBase.nota(
                'lido por ' +
                PercursoPropostasBase.nome(c.quemAtua) +
                ': ' +
                PercursoPropostasLeitura.resumoQuote(cotacaoId) +
                ' || ' +
                PercursoPropostasLeitura.resumoNegocio(c.negocioId)
            );
        }
    }

    // ------------------------------------------------------------------ aprovar

    public static void aprovar(PercursoPropostasBase.Quem ator, PercursoPropostasBase.Quem dono) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('aprovar', ator, dono, false);
        Test.startTest();

        // Q1: 7%, um patamar.
        Id q1;
        System.runAs(c.ator) {
            q1 = cotacaoComDesconto(c, 7, 'Q1');
            if (q1 != null) {
                PercursoPropostasBase.Passo p = PercursoPropostasBase.estado(q1, 'Presented');
                PercursoPropostasBase.registar('Q1 apresentar directamente acima dos limites', p, '');
                enviar(c, q1, 'Q1');
            }
        }
        if (q1 != null) {
            foraDeVez(c, q1, 'Q1 aprovar');
            decidirComoDestinatario(c, q1, 'Approve', 'Q1 aprovar');
        }

        // Q2: 12%, dois patamares (Direccao Comercial e CEO).
        Id q2;
        System.runAs(c.ator) {
            q2 = cotacaoComDesconto(c, 12, 'Q2');
            if (q2 != null) {
                enviar(c, q2, 'Q2');
            }
        }
        if (q2 != null) {
            decidirComoDestinatario(c, q2, 'Approve', 'Q2 aprovar patamar 1');
            decidirComoDestinatario(c, q2, 'Approve', 'Q2 aprovar patamar 2');
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    // ------------------------------------------------------------------ rejeitar e recolher

    public static void rejeitarERecolher(PercursoPropostasBase.Quem ator, PercursoPropostasBase.Quem dono) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('rejeitarERecolher', ator, dono, false);
        Test.startTest();

        // Q3: enviada, rejeitada; o ator corrige o desconto para dentro dos limites e apresenta.
        Id q3;
        System.runAs(c.ator) {
            q3 = cotacaoComDesconto(c, 7, 'Q3');
            if (q3 != null) {
                enviar(c, q3, 'Q3');
            }
        }
        if (q3 != null) {
            decidirComoDestinatario(c, q3, 'Reject', 'Q3 rejeitar');
            System.runAs(c.ator) {
                PercursoPropostasBase.Passo p = PercursoPropostasBase.atualizar(new Quote(Id = q3, DescontoDeVolume__c = 4));
                PercursoPropostasBase.registar('Q3 corrigir o desconto para 4% depois de rejeitada', p, PercursoPropostasLeitura.resumoQuote(q3));
                p = PercursoPropostasBase.estado(q3, 'Presented');
                PercursoPropostasBase.registar(
                    'Q3 apresentar dentro dos limites',
                    p,
                    PercursoPropostasLeitura.resumoQuote(q3) + ' || ' + PercursoPropostasLeitura.resumoNegocio(c.negocioId)
                );
                // O cliente recusa a proposta apresentada (o passo 10 do percurso, "recusou").
                p = PercursoPropostasBase.estado(q3, 'Denied');
                PercursoPropostasBase.registar(
                    'Q3 o cliente recusa (Denied)',
                    p,
                    PercursoPropostasLeitura.resumoQuote(q3) + ' || ' + PercursoPropostasLeitura.resumoNegocio(c.negocioId)
                );
            }
        }

        // Q4: enviada e recolhida pelo proprio ator.
        Id q4;
        System.runAs(c.ator) {
            q4 = cotacaoComDesconto(c, 7, 'Q4');
            if (q4 != null) {
                enviar(c, q4, 'Q4');
            }
        }
        if (q4 != null) {
            PercursoPropostasSistema.Pendente pendente = primeiroPendente(q4);
            if (pendente == null) {
                PercursoPropostasBase.nota('Q4 recolher: sem pedido pendente');
            } else {
                System.runAs(c.ator) {
                    PercursoPropostasBase.Passo p = PercursoPropostasBase.decidir(pendente.id, 'Removed', 'recolher');
                    PercursoPropostasBase.registar(
                        'Q4 recolher (como ' + PercursoPropostasBase.nome(c.quemAtua) + ')',
                        p,
                        PercursoPropostasLeitura.resumoQuote(q4)
                    );
                }
            }
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    // ------------------------------------------------------------------ cruzado

    /** O dono do negocio cria a cotacao; o outro tenta envia-la; depois envia o dono. */
    public static void cruzado(PercursoPropostasBase.Quem criador) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('cruzado', criador, criador, false);
        Test.startTest();
        Id q;
        System.runAs(c.ator) {
            q = cotacaoComDesconto(c, 7, 'Q');
            if (q != null) {
                PercursoPropostasBase.nota('dono da cotacao=' + PercursoPropostasBase.donoDaCotacao(c, q));
            }
        }
        if (q != null) {
            User outro = criador == PercursoPropostasBase.Quem.RICARDO ? c.fabio : c.ricardo;
            System.runAs(outro) {
                PercursoPropostasBase.Passo p = PercursoPropostasBase.submeter(q, 'enviado pelo outro');
                PercursoPropostasBase.registar(
                    'o outro (' + PercursoPropostasBase.nomeDe(c, outro.Id) + ') envia a cotacao de ' + PercursoPropostasBase.nome(criador),
                    p,
                    'instancia=' + p.info + ' ' + PercursoPropostasLeitura.resumoQuote(q)
                );
            }
            System.runAs(c.ator) {
                PercursoPropostasBase.Passo p = PercursoPropostasBase.submeter(q, 'enviado pelo dono');
                PercursoPropostasBase.registar(
                    'o dono (' + PercursoPropostasBase.nome(criador) + ') envia a sua cotacao',
                    p,
                    'instancia=' + p.info + ' ' + PercursoPropostasLeitura.resumoQuote(q)
                );
            }
        }
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }

    // ------------------------------------------------------------------ ensaio de apresentar

    /** Apresentar dentro de um savepoint e voltar atras: o que fica para tras (tarefas em fila, PDF)? */
    public static void ensaioApresentar(PercursoPropostasBase.Quem ator) {
        PercursoPropostasBase.Ctx c = PercursoPropostasBase.preparar('ensaioApresentar', ator, ator, false);
        Test.startTest();
        System.runAs(c.ator) {
            Id q = cotacaoComDesconto(c, 0, 'E');
            if (q != null) {
                Integer filas = Limits.getQueueableJobs();
                Integer emails = Limits.getEmailInvocations();
                Savepoint ponto = Database.setSavepoint();
                PercursoPropostasBase.Passo p = PercursoPropostasBase.estado(q, 'Presented');
                String dentro = PercursoPropostasLeitura.resumoQuote(q) + ' / ' + PercursoPropostasLeitura.resumoNegocio(c.negocioId);
                Integer filasDentro = Limits.getQueueableJobs() - filas;
                Database.rollback(ponto);
                PercursoPropostasBase.registar(
                    'E ensaio: apresentar num savepoint',
                    p,
                    'dentro: ' +
                    dentro +
                    ' || filas+' +
                    filasDentro +
                    ' || depois do rollback: ' +
                    PercursoPropostasLeitura.resumoQuote(q) +
                    ' / ' +
                    PercursoPropostasLeitura.resumoNegocio(c.negocioId)
                );
            }
        }
        // O stopTest corre o que tenha ficado em fila: se aparecer um QuoteDocument da cotacao, o ensaio deixou rasto.
        PercursoPropostasBase.pararEContar(c);
        PercursoPropostasBase.terminar(c);
    }
}
