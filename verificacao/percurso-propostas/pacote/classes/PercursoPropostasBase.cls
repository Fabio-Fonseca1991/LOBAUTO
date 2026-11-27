/**
 * PERCURSO DAS PROPOSTAS, parte 2 de 5: as ferramentas do percurso, todas em
 * MODO DE UTILIZADOR.
 *
 * Isto e um teste descartavel (passo 0 do plano da escrita das propostas).
 * Percorre a viagem de uma proposta de frota e NAO AFIRMA que cada passo
 * funciona: REGISTA o que aconteceu (feito, ou recusado com a mensagem exacta
 * e o codigo de estado da org) e o que a automatizacao da Lobauto fez depois
 * (estados, totais, linhas do negocio, viaturas, encomendas, contratos). No fim
 * de cada metodo de teste chama Assert.fail(relatorio): e assim que o
 * relatorio volta no resultado do deploy.
 *
 * UM TESTE DESFAZ TUDO: um teste Apex nunca grava nada, e um deploy so de
 * validacao (--dry-run) tambem nao grava nada. Nao ha chamadas externas nem
 * emails reais (os emails e as tarefas em fila de um teste nao saem do org).
 *
 * MODO DE UTILIZADOR: System.runAs sozinho so aplica a partilha, nao as
 * permissoes de objecto e de campo, nem o direito de apagar. Por isso todas as
 * escritas aqui usam "AccessLevel.USER_MODE" (Database.insert/update/delete) e
 * todas as leituras "Database.queryWithBinds(..., USER_MODE)" com os campos
 * filtrados pelo que o utilizador pode ler (os que faltam ficam anotados). Os
 * pedidos de aprovacao correm com Approval.process dentro de System.runAs.
 * So a montagem (conta, negocio, modelos) e o diagnostico "SIS" correm em modo
 * de sistema, e estao na PercursoPropostasSistema.
 *
 * O relatorio vem por paginas de TAMANHO_PAGINA caracteres: a mensagem de uma falha
 * de teste tem um tamanho maximo e o que passa dele perde-se. Se o primeiro
 * resultado mostrar que cabe mais, sobe-se este numero.
 */
@IsTest
public with sharing class PercursoPropostasBase {
    public enum Quem {
        RICARDO,
        FABIO
    }

    /** A plataforma corta a mensagem de uma falha de teste aos 750 caracteres: o relatorio vem por paginas. */
    public static final Integer TAMANHO_PAGINA = 590;
    /** A pagina do relatorio que este metodo de teste devolve (cada pagina e uma execucao do mesmo segmento). */
    public static Integer pagina = 1;
    public static final String USER_RICARDO = 'ricardofilipe@lobauto.com';
    public static final String USER_FABIO = 'fabio@lobauto.com';
    private static final Integer LIMITE_LINHA = 320;
    private static final Integer LIMITE_ERRO = 420;


    private static List<String> linhas = new List<String>();
    private static Set<String> avisados = new Set<String>();
    private static Integer nFeitos = 0;
    private static Integer nRecusados = 0;

    /** O resultado de um passo: feito ou recusado (com a mensagem da org). */
    public class Passo {
        public Boolean ok = false;
        public Id regId;
        public String erro;
        public String info;
    }

    /** Tudo o que um segmento precisa: quem actua, de quem e o negocio, o catalogo e os modelos. */
    public class Ctx {
        public Quem quemAtua;
        public Quem quemDono;
        public User ricardo;
        public User fabio;
        public User ator;
        public User dono;
        public Account conta;
        public Id negocioId;
        public Id pricebookId;
        public PricebookEntry modelo;
        public PricebookEntry plano;
        public Integer livres = 0;
        public List<Id> cotacoes = new List<Id>();
        public String titulo;
    }

    // ---------------------------------------------------------------- relatorio

    public static String nome(Quem pessoa) {
        return pessoa == Quem.RICARDO ? 'Ricardo' : 'Fabio';
    }

    public static String nomeDe(Ctx c, Id utilizadorId) {
        if (utilizadorId == c.ricardo.Id) {
            return 'Ricardo';
        }
        return utilizadorId == c.fabio.Id ? 'Fabio' : 'outro(' + utilizadorId + ')';
    }

    public static String cortar(String texto, Integer maximo) {
        if (texto == null) {
            return '';
        }
        String limpo = texto.replace('\n', ' ').replace('\r', ' ');
        return limpo.length() > maximo ? limpo.left(maximo - 1) + '~' : limpo;
    }

    public static void nota(String texto) {
        linhas.add('.. ' + cortar(texto, LIMITE_LINHA));
    }

    public static void notaUmaVez(String chave, String texto) {
        if (avisados.add(chave)) {
            nota(texto);
        }
    }

    /** Uma linha do relatorio: OK (feito) ou NAO (recusado, com o motivo da org). */
    public static void registar(String passo, Passo resultado, String lido) {
        if (resultado.ok) {
            nFeitos++;
            linhas.add('OK  ' + passo + (String.isBlank(lido) ? '' : ' | ' + cortar(lido, LIMITE_LINHA)));
        } else {
            nRecusados++;
            linhas.add('NAO ' + passo + ' | ' + cortar(resultado.erro, LIMITE_ERRO));
        }
    }

    /** Fecha o metodo de teste: o relatorio vai na mensagem da falha, que e a unica forma de o trazer de volta. */
    public static void terminar(Ctx c) {
        String cabeca =
            c.titulo +
            ' | OK=' +
            nFeitos +
            ' NAO=' +
            nRecusados +
            ' | SOQL ' +
            Limits.getQueries() +
            '/' +
            Limits.getLimitQueries() +
            ' DML ' +
            Limits.getDmlStatements() +
            '/' +
            Limits.getLimitDmlStatements();
        String corpo = String.join(linhas, '\n');
        Integer total = Math.max(1, (corpo.length() + TAMANHO_PAGINA - 1) / TAMANHO_PAGINA);
        Integer inicio = (pagina - 1) * TAMANHO_PAGINA;
        String parte = inicio >= corpo.length()
            ? '(sem mais texto)'
            : corpo.substring(inicio, Math.min(corpo.length(), inicio + TAMANHO_PAGINA));
        Assert.fail('PERCURSO p' + pagina + '/' + total + ' ' + cabeca + '\n' + parte);
    }

    // ---------------------------------------------------------------- escrever (modo de utilizador)

    public static String erros(List<Database.Error> lista) {
        List<String> partes = new List<String>();
        for (Database.Error erro : lista) {
            String campos = erro.getFields().isEmpty() ? '' : ' (campo ' + String.join(erro.getFields(), ',') + ')';
            partes.add('[' + String.valueOf(erro.getStatusCode()) + '] ' + erro.getMessage() + campos);
        }
        return cortar(String.join(partes, ' || '), LIMITE_ERRO);
    }

    public static String excecao(Exception falha) {
        String codigo = '';
        if (falha instanceof DmlException && ((DmlException) falha).getNumDml() > 0) {
            codigo = ' [' + ((DmlException) falha).getDmlStatusCode(0) + ']';
        }
        return cortar(falha.getTypeName() + codigo + ' ' + falha.getMessage(), LIMITE_ERRO);
    }

    public static Passo inserir(SObject registo) {
        Passo passo = new Passo();
        try {
            Database.SaveResult r = Database.insert(registo, false, AccessLevel.USER_MODE);
            if (r.isSuccess()) {
                passo.ok = true;
                passo.regId = r.getId();
            } else {
                passo.erro = erros(r.getErrors());
            }
        } catch (Exception falha) {
            passo.erro = excecao(falha);
        }
        return passo;
    }

    public static Passo atualizar(SObject registo) {
        Passo passo = new Passo();
        passo.regId = registo.Id;
        try {
            Database.SaveResult r = Database.update(registo, false, AccessLevel.USER_MODE);
            if (r.isSuccess()) {
                passo.ok = true;
            } else {
                passo.erro = erros(r.getErrors());
            }
        } catch (Exception falha) {
            passo.erro = excecao(falha);
        }
        return passo;
    }

    public static Passo apagar(Id registoId) {
        Passo passo = new Passo();
        passo.regId = registoId;
        try {
            // SObjectType.newSObject(Id) espera o Id de um TIPO DE REGISTO, nao do registo:
            // cria-se o objecto vazio e poe-se-lhe o Id.
            SObject porApagar = registoId.getSObjectType().newSObject();
            porApagar.put('Id', registoId);
            Database.DeleteResult r = Database.delete(porApagar, false, AccessLevel.USER_MODE);
            if (r.isSuccess()) {
                passo.ok = true;
            } else {
                passo.erro = erros(r.getErrors());
            }
        } catch (Exception falha) {
            passo.erro = excecao(falha);
        }
        return passo;
    }

    /** Submit for Approval como o utilizador que esta em runAs: a plataforma escolhe o processo da org. */
    public static Passo submeter(Id registoId, String comentario) {
        Passo passo = new Passo();
        try {
            Approval.ProcessSubmitRequest pedido = new Approval.ProcessSubmitRequest();
            pedido.setObjectId(registoId);
            pedido.setComments(comentario);
            Approval.ProcessResult r = Approval.process(pedido);
            if (r.isSuccess()) {
                passo.ok = true;
                passo.info = r.getInstanceStatus();
            } else {
                passo.erro = erros(r.getErrors());
            }
        } catch (Exception falha) {
            passo.erro = excecao(falha);
        }
        return passo;
    }

    /** acao: Approve, Reject ou Removed (recolher). Corre como o utilizador que esta em runAs. */
    public static Passo decidir(Id trabalhoId, String acao, String comentario) {
        Passo passo = new Passo();
        try {
            Approval.ProcessWorkitemRequest pedido = new Approval.ProcessWorkitemRequest();
            pedido.setWorkitemId(trabalhoId);
            pedido.setAction(acao);
            pedido.setComments(comentario);
            Approval.ProcessResult r = Approval.process(pedido);
            if (r.isSuccess()) {
                passo.ok = true;
                passo.info = r.getInstanceStatus();
            } else {
                passo.erro = erros(r.getErrors());
            }
        } catch (Exception falha) {
            passo.erro = excecao(falha);
        }
        return passo;
    }

    // ---------------------------------------------------------------- passos comuns do percurso

    public static Passo etapa(Ctx c, String etapa) {
        return atualizar(new Opportunity(Id = c.negocioId, StageName = etapa));
    }

    public static Passo estado(Id cotacaoId, String estado) {
        return atualizar(new Quote(Id = cotacaoId, Status = estado));
    }

    /** Uma cotacao nova no catalogo do negocio, com a modalidade pedida. */
    public static Passo novaCotacao(Ctx c, String modalidade) {
        Passo passo = inserir(
            new Quote(
                Name = 'ZZ Percurso - cotacao',
                OpportunityId = c.negocioId,
                Pricebook2Id = c.pricebookId,
                Modalidade__c = modalidade
            )
        );
        if (passo.ok) {
            c.cotacoes.add(passo.regId);
        }
        return passo;
    }

    /** Uma linha da cotacao, ao preco do catalogo. */
    public static Passo novaLinha(Id cotacaoId, PricebookEntry entrada, Integer quantidade) {
        if (entrada == null) {
            Passo vazio = new Passo();
            vazio.erro = 'sem produto no catalogo para esta linha';
            return vazio;
        }
        return inserir(
            new QuoteLineItem(
                QuoteId = cotacaoId,
                PricebookEntryId = entrada.Id,
                Quantity = quantidade,
                UnitPrice = entrada.UnitPrice
            )
        );
    }

    // ---------------------------------------------------------------- montagem

    /**
     * Monta o segmento: os dois utilizadores, a conta, e o negocio de frota criado
     * por QUEM E O DONO (a lead e convertida em runAs dele). Tem de ser chamado
     * fora de qualquer runAs. A montagem corre em modo de sistema, de proposito.
     */
    public static Ctx preparar(String segmento, Quem ator, Quem dono, Boolean modeloEscasso) {
        // Cada metodo de teste comeca com o relatorio vazio, mesmo que os estaticos sobrevivessem entre metodos.
        linhas.clear();
        avisados.clear();
        nFeitos = 0;
        nRecusados = 0;
        Ctx c = new Ctx();
        c.ricardo = PercursoPropostasSistema.utilizador(USER_RICARDO);
        c.fabio = PercursoPropostasSistema.utilizador(USER_FABIO);
        c.quemAtua = ator;
        c.quemDono = dono;
        c.ator = ator == Quem.RICARDO ? c.ricardo : c.fabio;
        c.dono = dono == Quem.RICARDO ? c.ricardo : c.fabio;
        c.titulo = segmento + ' ator=' + nome(ator) + ' negocioDe=' + nome(dono);
        c.conta = PercursoPropostasSistema.contaCliente();
        // A lead de empresa e sempre convertida pelo comercial (um administrador que converte fica com um
        // negocio de particular, que a org recusa numa conta de empresa); quando o dono e o Fabio, o negocio
        // e-lhe entregue a seguir.
        System.runAs(c.ricardo) {
            c.negocioId = PercursoPropostasSistema.negocioDeFrota(c.conta, 'ZZ Percurso ' + segmento);
        }
        if (c.negocioId != null && c.dono.Id != c.ricardo.Id) {
            PercursoPropostasSistema.entregarA(c.negocioId, c.dono.Id);
            if (PercursoPropostasSistema.erro != null) {
                nota('MONTAGEM (sistema): ' + PercursoPropostasSistema.erro);
            }
        }
        if (c.negocioId == null) {
            nota('MONTAGEM FALHOU (sistema): ' + PercursoPropostasSistema.erro);
            terminar(c);
        }
        c.pricebookId = PercursoPropostasSistema.catalogoDe(c.negocioId);
        PercursoPropostasSistema.Modelos m = PercursoPropostasSistema.modelos(c.pricebookId, modeloEscasso);
        c.modelo = m.modelo;
        c.plano = m.plano;
        c.livres = m.livres;
        nota(
            'montagem(sistema): ' +
            PercursoPropostasSistema.tipoDoNegocio(c.negocioId) +
            ' conta=' +
            c.conta.Name +
            ' modelo=' +
            (c.modelo == null ? 'NENHUM' : c.modelo.Product2.Name + ' @' + PercursoPropostasLeitura.fmt(c.modelo.UnitPrice) + ' livres=' + c.livres) +
            ' plano=' +
            (c.plano == null ? 'NENHUM' : c.plano.Product2.Name)
        );
        if (c.modelo == null || c.pricebookId == null) {
            nota('SEM CATALOGO OU SEM MODELO COM STOCK: o percurso nao pode correr.');
            terminar(c);
        }
        return c;
    }

    /** De quem e a cotacao (o criador), lido em modo de utilizador. */
    public static String donoDaCotacao(Ctx c, Id cotacaoId) {
        SObject q = PercursoPropostasLeitura.um(Quote.SObjectType, new List<String>{ 'OwnerId' }, cotacaoId);
        Id dono = q == null ? null : (Id) PercursoPropostasLeitura.g(q, 'OwnerId');
        return dono == null ? '?' : nomeDe(c, dono);
    }

    /** O Test.stopTest() corre o que ficou em fila (o PDF da proposta). Se rebentar, fica no relatorio. */
    public static void pararEContar(Ctx c) {
        nota(
            'limites no percurso: SOQL ' +
            Limits.getQueries() +
            '/' +
            Limits.getLimitQueries() +
            ' DML ' +
            Limits.getDmlStatements() +
            '/' +
            Limits.getLimitDmlStatements() +
            ' CPU ' +
            Limits.getCpuTime() +
            'ms filas ' +
            Limits.getQueueableJobs()
        );
        try {
            Test.stopTest();
        } catch (Exception falha) {
            nota('Test.stopTest() falhou: ' + excecao(falha));
        }
        System.runAs(c.ator) {
            nota('depois do stopTest, como ' + nome(c.quemAtua) + ': ' + PercursoPropostasLeitura.documentosPdf(c.cotacoes));
        }
    }
}
