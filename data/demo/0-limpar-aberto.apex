// 0-limpar-aberto: deletes the OPEN deals (Opportunity.IsClosed = false) of the Lobauto demo org and everything that hangs from them,
// in batches of LOTE deals. Run it again (the runner does) until it prints LIMPO. Adapted from 3-limpar-negocios-de-teste.apex.
// Run:  sf apex run --file data/demo/0-limpar-aberto.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the plan and what it did, and ROLLS BACK. Set it to false to really clean.
// Idempotent: with no open deal it prints LIMPO and changes nothing. One transaction per run: any error undoes it all.
// Deletes only: Opportunity, OpportunityLineItem, Quote (+ its lines), QuoteDocument, Task, Event, EmailMessage, ContentDocument
//   (all hanging from an open deal or one of its quotes). Changes only: Opportunity.ValorDoSinal__c / SyncedQuoteId (cleared on deals
//   about to be deleted) and Asset.EstadoDeStock__c / EstadoAntesReserva__c of cars reserved by a deleted deal (back to stock).
//   Recalls pending approvals of those deals/quotes. Never touches a closed deal, a delivered car, Contract, ServiceContract, Order,
//   WorkOrder, Case, Product2, price books, Account, Contact, Lead, Campaign or User.
// The hard guards (G1-G7) come first: any of them stops the script with PARADO before the first change.
Boolean SIMULAR = true;

Integer LOTE = 12; // deals per pass
String REP_USER = 'ricardofilipe@lobauto.com';
String ADMIN_USER = 'fabio@lobauto.com';
String EM_STOCK = 'Em Stock';
String RESERVADO = 'Reservado';

Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
try {
  // ---- 0. Prerequisites: the two users must exist and be active ------------------------------------
  passo = 'utilizadores';
  Set<String> achados = new Set<String>();
  for (User u : [SELECT Username FROM User WHERE Username IN :new Set<String>{ REP_USER, ADMIN_USER } AND IsActive = TRUE]) {
    achados.add(u.Username);
  }
  for (String nome : new List<String>{ REP_USER, ADMIN_USER }) {
    if (!achados.contains(nome)) {
      resumo.add('PARADO: falta o utilizador ativo ' + nome + '; nada foi alterado.');
    }
  }
  if (!resumo.isEmpty()) {
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }

  // ---- 1. Find the open deals and everything linked to them (nothing is changed here) -----------------
  passo = 'procurar';
  Integer limite = LOTE + 1;
  List<Opportunity> lidos = [
    SELECT Id, Name, StageName, IsClosed, RecordType.DeveloperName, AccountId, Account.Name, OwnerId, Owner.Username, Amount, SyncedQuoteId, ContratoDeServico__c, ValorDoSinal__c
    FROM Opportunity
    WHERE IsClosed = FALSE
    ORDER BY RecordType.DeveloperName, CreatedDate, Id
    LIMIT :limite
  ];
  if (lidos.isEmpty()) {
    resumo.add('LIMPO: nenhum negócio aberto.');
    resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  Integer totalAbertos = [SELECT COUNT() FROM Opportunity WHERE IsClosed = FALSE];
  List<Opportunity> negocios = new List<Opportunity>();
  for (Integer i = 0; i < lidos.size() && i < LOTE; i++) {
    negocios.add(lidos[i]);
  }
  Set<Id> negocioIds = new Map<Id, Opportunity>(negocios).keySet();
  List<Quote> cotacoes = [SELECT Id, OpportunityId, Status FROM Quote WHERE OpportunityId IN :negocioIds];
  Set<Id> cotacaoIds = new Map<Id, Quote>(cotacoes).keySet();
  Set<Id> alvos = new Set<Id>(negocioIds); // deals and quotes: what tasks, files, emails and approvals hang from
  alvos.addAll(cotacaoIds);
  List<OpportunityLineItem> linhas = [SELECT Id, OpportunityId, Viatura__c, Product2Id FROM OpportunityLineItem WHERE OpportunityId IN :negocioIds];
  List<OpportunityLineItem> linhasComViatura = new List<OpportunityLineItem>();
  Set<Id> viaturaIds = new Set<Id>();
  for (OpportunityLineItem l : linhas) {
    if (l.Viatura__c != null) {
      linhasComViatura.add(l);
      viaturaIds.add(l.Viatura__c);
    }
  }
  // Snapshot of the cars BEFORE any change: the flows that run during the deletes clear EstadoAntesReserva__c.
  Map<Id, Asset> viaturas = new Map<Id, Asset>([SELECT Id, Name, EstadoDeStock__c, EstadoAntesReserva__c, Product2Id FROM Asset WHERE Id IN :viaturaIds]);
  Map<Id, String> estadoFinal = new Map<Id, String>(); // Reservado cars: the stock state they go back to
  Set<Id> modelos = new Set<Id>();
  for (Asset a : viaturas.values()) {
    if (a.EstadoDeStock__c == RESERVADO) {
      estadoFinal.put(a.Id, String.isBlank(a.EstadoAntesReserva__c) ? EM_STOCK : a.EstadoAntesReserva__c);
      modelos.add(a.Product2Id);
    }
  }
  List<Task> tarefas = [SELECT Id, WhatId FROM Task WHERE WhatId IN :alvos];
  List<Event> eventos = [SELECT Id, WhatId FROM Event WHERE WhatId IN :alvos];
  List<EmailMessage> emails = [SELECT Id, RelatedToId FROM EmailMessage WHERE RelatedToId IN :alvos];
  Integer aprovacoes = [SELECT COUNT() FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId IN :alvos AND ProcessInstance.Status = 'Pending'];
  Set<Id> docs = new Set<Id>();
  for (ContentDocumentLink l : [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId IN :alvos]) {
    docs.add(l.ContentDocumentId);
  }
  Set<Id> partilhados = new Set<Id>(); // also linked to something that is neither one of our targets nor a user: keep
  if (!docs.isEmpty()) { // ContentDocumentLink refuses a query with an empty Id list
    for (ContentDocumentLink l : [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE ContentDocumentId IN :docs]) {
      if (!alvos.contains(l.LinkedEntityId) && l.LinkedEntityId.getSobjectType() != User.SObjectType) {
        partilhados.add(l.ContentDocumentId);
      }
    }
  }
  docs.removeAll(partilhados);

  // ---- 2. HARD GUARDS: anything wrong stops here, before the first change ------------------------------
  passo = 'guardas';
  List<String> paragens = new List<String>();
  for (Opportunity n : negocios) { // G1
    if (n.IsClosed) {
      paragens.add('G1 negócio fechado selecionado: ' + n.Name);
    }
  }
  for (Opportunity n : negocios) { // G2
    if (n.ContratoDeServico__c != null) {
      paragens.add('G2 negócio aberto com contrato de serviço: ' + n.Name);
    }
  }
  for (Contract c : [SELECT Id, Negocio__r.Name FROM Contract WHERE Negocio__c IN :negocioIds]) {
    paragens.add('G2 contrato ligado ao negócio aberto: ' + c.Negocio__r.Name);
  }
  for (Asset a : viaturas.values()) { // G3: only Em Stock and Reservado cars may sit on an open deal
    if (a.EstadoDeStock__c != EM_STOCK && a.EstadoDeStock__c != RESERVADO) {
      paragens.add('G3 viatura "' + a.Name + '" num negócio aberto está em "' + a.EstadoDeStock__c + '"');
    }
  }
  Set<Id> encomendaIds = new Set<Id>();
  for (Order o : [SELECT Id, OrderNumber, Opportunity.Name FROM Order WHERE OpportunityId IN :negocioIds]) { // G4
    encomendaIds.add(o.Id);
    paragens.add('G4 encomenda de fábrica ' + o.OrderNumber + ' do negócio ' + o.Opportunity.Name);
  }
  for (Asset a : [SELECT Name FROM Asset WHERE Encomenda__c IN :encomendaIds AND Encomenda__c != NULL]) {
    paragens.add('G4 viatura criada por encomenda de fábrica: ' + a.Name);
  }
  for (Asset a : [SELECT Name FROM Asset WHERE NegocioDeRetoma__c IN :negocioIds]) { // G5
    paragens.add('G5 viatura de retoma ligada a negócio aberto: ' + a.Name);
  }
  for (Quote q : cotacoes) { // G6: everything we are about to delete or change must hang from the selected deals
    if (!negocioIds.contains(q.OpportunityId)) {
      paragens.add('G6 cotação fora dos negócios selecionados: ' + q.Id);
    }
  }
  for (OpportunityLineItem l : linhas) {
    if (!negocioIds.contains(l.OpportunityId)) {
      paragens.add('G6 linha fora dos negócios selecionados: ' + l.Id);
    }
  }
  for (Task t : tarefas) {
    if (!alvos.contains(t.WhatId)) {
      paragens.add('G6 tarefa fora dos alvos: ' + t.Id);
    }
  }
  for (Event ev : eventos) {
    if (!alvos.contains(ev.WhatId)) {
      paragens.add('G6 evento fora dos alvos: ' + ev.Id);
    }
  }
  for (EmailMessage em : emails) {
    if (!alvos.contains(em.RelatedToId)) {
      paragens.add('G6 email fora dos alvos: ' + em.Id);
    }
  }
  for (Id carro : estadoFinal.keySet()) {
    if (!viaturaIds.contains(carro)) {
      paragens.add('G6 viatura a repor que não está numa linha dos negócios: ' + carro);
    }
  }
  if (!paragens.isEmpty()) {
    for (String p : paragens) {
      resumo.add('PARADO: ' + p);
    }
    resumo.add('PARADO: nada foi alterado.');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }

  // ---- 3. The plan: print what will be deleted BEFORE deleting anything --------------------------------
  Map<Id, Integer> nCot = new Map<Id, Integer>();
  Map<Id, Integer> nLin = new Map<Id, Integer>();
  Map<Id, Integer> nCar = new Map<Id, Integer>();
  for (Quote q : cotacoes) {
    nCot.put(q.OpportunityId, (nCot.containsKey(q.OpportunityId) ? nCot.get(q.OpportunityId) : 0) + 1);
  }
  for (OpportunityLineItem l : linhas) {
    nLin.put(l.OpportunityId, (nLin.containsKey(l.OpportunityId) ? nLin.get(l.OpportunityId) : 0) + 1);
    if (l.Viatura__c != null) {
      nCar.put(l.OpportunityId, (nCar.containsKey(l.OpportunityId) ? nCar.get(l.OpportunityId) : 0) + 1);
    }
  }
  List<String> plano = new List<String>();
  plano.add('PLANO: negócios abertos a apagar neste lote ' + negocios.size() + ' de ' + totalAbertos + ' abertos');
  for (Opportunity n : negocios) {
    plano.add(
      '  ' + n.RecordType.DeveloperName + ' · ' + n.StageName + ' · ' + n.Name + ' · ' + n.Account.Name + ' · ' + n.Owner.Username +
      ' · cotações ' + (nCot.containsKey(n.Id) ? nCot.get(n.Id) : 0) + ' · linhas ' + (nLin.containsKey(n.Id) ? nLin.get(n.Id) : 0) +
      ' · viaturas ' + (nCar.containsKey(n.Id) ? nCar.get(n.Id) : 0)
    );
  }
  plano.add(
    'PLANO: cotações ' + cotacoes.size() + ', linhas ' + linhas.size() + ' (com viatura ' + linhasComViatura.size() + '), viaturas a repor ' + estadoFinal.size() +
    ', tarefas ' + tarefas.size() + ', eventos ' + eventos.size() + ', emails ' + emails.size() + ', ficheiros ' + docs.size() + ' (partilhados mantidos ' +
    partilhados.size() + '), aprovações a recolher ' + aprovacoes
  );
  resumo.addAll(plano);
  System.debug(LoggingLevel.ERROR, 'RESULT-INICIO 0-limpar-aberto');
  System.debug(LoggingLevel.ERROR, 'RESULT-PLANO ' + String.join(plano, '\n'));

  // ---- 4. Recall pending approvals (deals and quotes), otherwise the records are locked ---------------------
  passo = 'recolher aprovações';
  List<Approval.ProcessRequest> pedidos = new List<Approval.ProcessRequest>();
  for (ProcessInstanceWorkitem w : [SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId IN :alvos AND ProcessInstance.Status = 'Pending']) {
    Approval.ProcessWorkitemRequest p = new Approval.ProcessWorkitemRequest();
    p.setAction('Removed');
    p.setWorkitemId(w.Id);
    pedidos.add(p);
  }
  if (!pedidos.isEmpty()) {
    Approval.process(pedidos, true); // a failure throws and rolls back
  }
  Integer pendentes = [SELECT COUNT() FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId IN :alvos AND ProcessInstance.Status = 'Pending']; // G7
  if (pendentes > 0) {
    resumo.add('PARADO: aprovação pendente não recolhida (' + pendentes + '); nada foi alterado.');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }

  // ---- 5. Files, emails, tasks, events ------------------------------------------------------------------
  passo = 'ficheiros e atividades';
  List<ContentDocument> ficheiros = [SELECT Id FROM ContentDocument WHERE Id IN :docs];
  delete ficheiros;
  Integer emailsFalhados = 0;
  for (Database.DeleteResult r : Database.delete(emails, false)) { // Enhanced Email may refuse; a leftover is checked below
    if (!r.isSuccess()) {
      emailsFalhados++;
      resumo.add('AVISO: email não apagado: ' + r.getErrors()[0].getMessage());
    }
  }
  List<Task> tarefasRestam = [SELECT Id FROM Task WHERE WhatId IN :alvos]; // deleting an email can take its activity along
  delete tarefasRestam;
  List<Event> eventosRestam = [SELECT Id FROM Event WHERE WhatId IN :alvos];
  delete eventosRestam;
  Integer emailsRestam = [SELECT COUNT() FROM EmailMessage WHERE RelatedToId IN :alvos];
  if (emailsRestam > 0) {
    throw new DmlException('ainda há ' + emailsRestam + ' emails ligados aos negócios; o negócio não se podia apagar');
  }

  // ---- 6. Deposit, vehicle lines, synced quotes ------------------------------------------------------------
  passo = 'sinal e linhas';
  // Deleting the lines takes the deal's value to zero, and the rule Sinal_nao_superior_ao_valor would refuse a deposit above it.
  List<Opportunity> comSinal = new List<Opportunity>();
  for (Opportunity n : negocios) {
    if (n.ValorDoSinal__c != null) {
      comSinal.add(new Opportunity(Id = n.Id, ValorDoSinal__c = null));
    }
  }
  update comSinal;
  delete linhasComViatura; // the line flow frees Reservado cars; the explicit restore below does not depend on it
  List<Opportunity> semSync = new List<Opportunity>();
  for (Opportunity n : negocios) {
    if (n.SyncedQuoteId != null) {
      semSync.add(new Opportunity(Id = n.Id, SyncedQuoteId = null)); // a syncing quote cannot be deleted
    }
  }
  update semSync;

  // ---- 7. Quotes (their lines go with them) --------------------------------------------------------------------
  passo = 'cotações';
  List<QuoteDocument> pdfs = [SELECT Id FROM QuoteDocument WHERE QuoteId IN :cotacaoIds];
  delete pdfs;
  delete cotacoes;

  // ---- 8. Cars still Reservado go back to the state they had (the only Asset change of the whole reload) ------
  passo = 'repor viaturas';
  List<Asset> repor = new List<Asset>();
  Integer libertadasPelaLinha = 0;
  for (Asset a : [SELECT Id, EstadoDeStock__c FROM Asset WHERE Id IN :estadoFinal.keySet()]) {
    if (a.EstadoDeStock__c == RESERVADO) {
      repor.add(new Asset(Id = a.Id, EstadoDeStock__c = estadoFinal.get(a.Id), EstadoAntesReserva__c = null));
    } else {
      libertadasPelaLinha++;
    }
  }
  update repor;

  // ---- 9. The deals themselves -----------------------------------------------------------------------------------
  passo = 'negócios';
  delete negocios; // if the car-release rule still refuses, the message goes to ERRO and everything rolls back

  // ---- 10. Stock counter: recount every model touched and compare ----------------------------------------------------
  passo = 'recontar stock';
  if (!modelos.isEmpty()) {
    StockDoModelo.recontar(new List<Id>(modelos));
  }
  Map<Id, Integer> reais = new Map<Id, Integer>();
  for (AggregateResult ar : [SELECT Product2Id p, COUNT(Id) n FROM Asset WHERE Product2Id IN :modelos AND EstadoDeStock__c = :EM_STOCK GROUP BY Product2Id]) {
    reais.put((Id) ar.get('p'), (Integer) ar.get('n'));
  }
  Integer desacertos = 0;
  for (Product2 p : [SELECT Id, Name, ViaturasEmStock__c FROM Product2 WHERE Id IN :modelos]) {
    Integer real = reais.containsKey(p.Id) ? reais.get(p.Id) : 0;
    if (p.ViaturasEmStock__c == null || p.ViaturasEmStock__c.intValue() != real) {
      desacertos++;
      resumo.add('AVISO: ' + p.Name + ' tem Viaturas em Stock ' + p.ViaturasEmStock__c + ' mas há ' + real + ' em stock.');
    }
  }

  // ---- 11. Summary -----------------------------------------------------------------------------------------------------
  passo = 'verificar';
  Map<String, Integer> estados = new Map<String, Integer>();
  for (Asset a : [SELECT EstadoDeStock__c FROM Asset WHERE Id IN :estadoFinal.keySet()]) {
    estados.put(a.EstadoDeStock__c, (estados.containsKey(a.EstadoDeStock__c) ? estados.get(a.EstadoDeStock__c) : 0) + 1);
  }
  resumo.add(
    'Feito: aprovações recolhidas ' + pedidos.size() + ', ficheiros ' + ficheiros.size() + ', emails ' + emails.size() + ' (não apagados ' + emailsFalhados +
    '), tarefas ' + tarefas.size() + ', eventos ' + eventos.size()
  );
  resumo.add('Feito: sinal retirado em ' + comSinal.size() + ' negócios, linhas com viatura ' + linhasComViatura.size() + ', cotações ' + cotacoes.size() + ' (PDFs ' + pdfs.size() + ')');
  resumo.add(
    'Feito: viaturas repostas ' + repor.size() + ' pelo script e ' + libertadasPelaLinha + ' pela regra da linha; estados finais ' + estados + '; modelos recontados ' +
    modelos.size() + ' (desacertos: ' + desacertos + ')'
  );
  resumo.add('Feito: negócios apagados ' + negocios.size());
  Integer restam = [SELECT COUNT() FROM Opportunity WHERE IsClosed = FALSE];
  resumo.add(restam == 0 ? 'LIMPO: nenhum negócio aberto.' : 'restam ' + restam + ' negócios abertos: corre outra vez.');
} catch (Exception e) {
  resumo.add('ERRO [' + passo + '] ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + '). Tudo anulado (rollback).');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) {
  Database.rollback(sp);
}
resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
