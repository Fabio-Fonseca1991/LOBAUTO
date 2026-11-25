// Lobauto demo org only: 6 test deals for the writing checks of the Gestor de Propostas (Quotation Manager agent).
// The checks create and change quotes, send them for approval, record the client's answer and move the deal to
// Ganho or Perdido, so they must never run on the showcase deals. No quotes and no lines are created here: the agent does that.
// Run:  sf apex run --file data/agentes-loba/2-negocios-de-teste.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the summary and ROLLS BACK. Set it to false for the real run.
// Idempotent: if test deals already exist it creates nothing and tells you to run 3-limpar-negocios-de-teste.apex first.
// Marker (see LEIA-ME.md): every deal name starts with 'Teste agente · '. Users are found by Username, never by Id.
// Run it as the administrator (Fábio). No lead is converted: a lead converted by an administrator would become a B2C deal.
Boolean SIMULAR = true;

String MARCADOR = 'Teste agente · ';
String USER_REP = 'ricardofilipe@lobauto.com';
String USER_ADMIN = 'fabio@lobauto.com';
String PRICEBOOK = 'Pricebook B2B Grandes Frotas';
String PROPOSTA = 'Proposta / Cotação';
String NEGOCIACAO = 'Negociação';
Integer DIAS_ATE_FECHO = 45;
// Lobauto asks for the client's address before the CPCV. The story that goes all the way to Ganho runs on this account,
// so it gets a test street when it has none (3-limpar-negocios-de-teste.apex takes it away again).
String CONTA_COM_MORADA = 'Britas e Inertes do Minho, S.A.';
String MORADA_DE_TESTE = MARCADOR + 'Rua de exemplo, 1';

// name suffix, account name, owner (rep or admin), stage
List<List<String>> PLANO = new List<List<String>>{
  new List<String>{ 'Britas do Minho · pronto pagamento', 'Britas e Inertes do Minho, S.A.', 'rep', PROPOSTA },
  new List<String>{ 'Cávado · desconto', 'Distribuidora Alimentar do Cávado, Lda.', 'rep', PROPOSTA },
  new List<String>{ 'Águas do Ave · leasing', 'Serviços Municipalizados de Águas do Ave', 'rep', PROPOSTA },
  new List<String>{ 'Ribeira Lima · prospeção', 'Transportes Ribeira Lima, Lda.', 'rep', 'Prospeção' },
  new List<String>{ 'Ribeira Lima · perda', 'Transportes Ribeira Lima, Lda.', 'rep', NEGOCIACAO },
  new List<String>{ 'Douro Norte · do administrador', 'Construções Douro Norte, Lda.', 'admin', PROPOSTA }
};

Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
try {
  // ---- 1. Stop if test deals already exist ---------------------------------------------------------
  String padrao = MARCADOR + '%';
  List<Opportunity> existentes = [SELECT Id, Name, StageName FROM Opportunity WHERE Name LIKE :padrao];
  if (!existentes.isEmpty()) {
    for (Opportunity o : existentes) {
      resumo.add('Já existe: ' + o.Name + ' (' + o.StageName + ') ' + o.Id);
    }
    resumo.add('PARADO: já existem ' + existentes.size() + ' negócios de teste. Corra primeiro 3-limpar-negocios-de-teste.apex; nada foi criado.');
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }

  // ---- 2. Users, price book, record type, accounts (a missing piece stops everything) ---------------
  Map<String, Id> donos = new Map<String, Id>();
  for (User u : [SELECT Id, Username FROM User WHERE Username IN :new List<String>{ USER_REP, USER_ADMIN } AND IsActive = TRUE]) {
    donos.put(u.Username == USER_REP ? 'rep' : 'admin', u.Id);
  }
  if (!donos.containsKey('rep') || !donos.containsKey('admin')) {
    resumo.add('PARADO: falta o utilizador ativo ' + (donos.containsKey('rep') ? USER_ADMIN : USER_REP) + '; nada foi criado.');
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  List<Pricebook2> livros = [SELECT Id FROM Pricebook2 WHERE Name = :PRICEBOOK AND IsActive = TRUE LIMIT 1];
  Schema.RecordTypeInfo tipoFrota = Opportunity.SObjectType.getDescribe().getRecordTypeInfosByDeveloperName().get('Frota_B2B');
  if (livros.isEmpty() || tipoFrota == null) {
    resumo.add('PARADO: falta o price book "' + PRICEBOOK + '" ativo ou o tipo de registo Frota_B2B; nada foi criado.');
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  Set<String> nomesDeContas = new Set<String>();
  for (List<String> linha : PLANO) {
    nomesDeContas.add(linha[1]);
  }
  Map<String, List<Account>> contasPorNome = new Map<String, List<Account>>();
  for (Account a : [SELECT Id, Name FROM Account WHERE Name IN :nomesDeContas]) {
    if (!contasPorNome.containsKey(a.Name)) {
      contasPorNome.put(a.Name, new List<Account>());
    }
    contasPorNome.get(a.Name).add(a);
  }
  for (String nome : nomesDeContas) {
    Integer quantas = contasPorNome.containsKey(nome) ? contasPorNome.get(nome).size() : 0;
    if (quantas != 1) {
      resumo.add('PARADO: a conta "' + nome + '" ' + (quantas == 0 ? 'não existe' : 'existe ' + quantas + ' vezes') + '; nada foi criado.');
      System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
      return;
    }
  }
  // Warning only: these accounts should have no open deal besides the test ones.
  for (AggregateResult ar : [
    SELECT Account.Name nome, COUNT(Id) quantos
    FROM Opportunity
    WHERE IsClosed = FALSE AND Account.Name IN :nomesDeContas
    GROUP BY Account.Name
  ]) {
    resumo.add('AVISO: a conta "' + ar.get('nome') + '" já tem ' + ar.get('quantos') + ' negócio(s) em aberto.');
  }

  // ---- 3. Create the deals, one by one (the fallback below needs it) --------------------------------
  Date fecho = Date.today().addDays(DIAS_ATE_FECHO);
  List<Opportunity> criados = new List<Opportunity>();
  for (List<String> linha : PLANO) {
    Opportunity negocio = new Opportunity(
      Name = MARCADOR + linha[0],
      AccountId = contasPorNome.get(linha[1])[0].Id,
      RecordTypeId = tipoFrota.getRecordTypeId(),
      Pricebook2Id = livros[0].Id,
      StageName = linha[3],
      CloseDate = fecho,
      OwnerId = donos.get(linha[2]),
      Description = 'Negócio de teste dos agentes. Apagar com data/agentes-loba/3-limpar-negocios-de-teste.apex.'
    );
    try {
      insert negocio;
    } catch (DmlException e) {
      if (linha[3] != NEGOCIACAO) {
        throw e;
      }
      // The org's rules do not let a deal with no presented quote start in Negociação: fall back and say so.
      resumo.add('AVISO: "' + negocio.Name + '" não pôde nascer em Negociação (' + e.getDmlMessage(0) + '); criado em ' + PROPOSTA + '.');
      negocio.Id = null;
      negocio.StageName = PROPOSTA;
      insert negocio;
    }
    criados.add(negocio);
  }

  // ---- 3b. A test street on the account of the story that reaches Ganho, only when it has none -------
  for (Account conta : [SELECT Id, Name FROM Account WHERE Name = :CONTA_COM_MORADA AND BillingStreet = NULL]) {
    conta.BillingStreet = MORADA_DE_TESTE;
    update conta;
    resumo.add('Morada de teste posta na conta "' + conta.Name + '": ' + MORADA_DE_TESTE);
  }

  // ---- 4. Summary ---------------------------------------------------------------------------------
  Map<Id, Opportunity> lidos = new Map<Id, Opportunity>(
    [SELECT Id, Name, StageName, Owner.Username, Account.Name, Pricebook2.Name, CloseDate FROM Opportunity WHERE Id IN :criados]
  );
  resumo.add('Negócios de teste criados: ' + criados.size());
  for (Opportunity c : criados) {
    Opportunity o = lidos.get(c.Id);
    resumo.add(
      '  ' + o.Name + ' | ' + o.StageName + ' | ' + o.Owner.Username + ' | ' + o.Account.Name + ' | ' + o.Pricebook2.Name + ' | fecho ' + o.CloseDate.format() + ' | ' + o.Id
    );
  }
  resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
} catch (Exception e) {
  resumo.add('ERRO ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + ')');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) {
  Database.rollback(sp);
}
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
