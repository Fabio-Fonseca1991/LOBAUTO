// Lobauto demo org only: removes the test deals of 2-negocios-de-teste.apex and undoes what Lobauto's automation did for them.
// Run:  sf apex run --file data/agentes-loba/3-limpar-negocios-de-teste.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints what it found and did, and ROLLS BACK. Set it to false to really clean.
// Safe to run when nothing exists (prints that nothing was found) and safe to run twice. One transaction: any error undoes it all.
// Marker: deals whose Name starts with 'Teste agente · '. Everything else is found from the deals (lines, quotes, orders, contracts).
// What it undoes (details in LEIA-ME.md):
//   - stock vehicles reserved, sold or put in a contract by a test deal go back to the stock account and their stock state;
//   - vehicles created by a test deal's factory order, that order and its lines, are deleted;
//   - contracts made when a deal was won (Contract of leasing/renting, ServiceContract, its lines and entitlements) are deleted;
//   - pending approvals are recalled, then PDFs, quotes, files, tasks, events, emails and the deals are deleted;
//   - Product2.ViaturasEmStock__c (a stored number kept by a flow, not a roll-up) is recounted at the end;
//   - the test street that 2-negocios-de-teste.apex put on an account (it starts with the marker) is removed.
Boolean SIMULAR = true;

String MARCADOR = 'Teste agente · ';
String CONTA_STOCK = 'Lobauto — Stock';
String DESC_SERVICO = 'Manutenção vendida no negócio ' + MARCADOR; // start of the Description ContratoDeFrota writes
String EM_STOCK = 'Em Stock';
String RESERVADO = 'Reservado';

Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
try {
  // ---- 1. Find the test deals and everything linked to them (nothing is changed here) ---------------
  passo = 'procurar';
  String padrao = MARCADOR + '%';
  List<Opportunity> negocios = [
    SELECT Id, Name, StageName, AccountId, SyncedQuoteId, ContratoDeServico__c
    FROM Opportunity
    WHERE Name LIKE :padrao
    ORDER BY Name
  ];
  if (negocios.isEmpty()) {
    resumo.add('Nenhum negócio de teste encontrado ("' + MARCADOR + '..."): nada a limpar.');
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  Set<Id> negocioIds = new Map<Id, Opportunity>(negocios).keySet();
  Set<Id> contaIds = new Set<Id>();
  for (Opportunity n : negocios) {
    contaIds.add(n.AccountId);
  }
  List<Quote> cotacoes = [SELECT Id, OpportunityId, Status FROM Quote WHERE OpportunityId IN :negocioIds];
  Set<Id> cotacaoIds = new Map<Id, Quote>(cotacoes).keySet();
  Set<Id> alvos = new Set<Id>(negocioIds); // deals and quotes: what tasks, files and approvals hang from
  alvos.addAll(cotacaoIds);
  List<OpportunityLineItem> linhas = [
    SELECT Id, OpportunityId, Viatura__c
    FROM OpportunityLineItem
    WHERE OpportunityId IN :negocioIds AND Viatura__c != NULL
  ];
  List<Order> encomendas = [SELECT Id, OpportunityId, Status FROM Order WHERE OpportunityId IN :negocioIds];
  List<Contract> locacoes = [SELECT Id, Negocio__c, Status FROM Contract WHERE Negocio__c IN :negocioIds];
  List<ServiceContract> servicos = new List<ServiceContract>();
  for (ServiceContract s : [SELECT Id, Description FROM ServiceContract WHERE AccountId IN :contaIds]) {
    if (s.Description != null && s.Description.startsWith(DESC_SERVICO)) {
      servicos.add(s);
    }
  }
  Set<Id> encomendaIds = new Map<Id, Order>(encomendas).keySet();
  Set<Id> locacaoIds = new Map<Id, Contract>(locacoes).keySet();
  Set<Id> servicoIds = new Map<Id, ServiceContract>(servicos).keySet();
  Set<Id> viaturasDasLinhas = new Set<Id>();
  for (OpportunityLineItem l : linhas) {
    viaturasDasLinhas.add(l.Viatura__c);
  }
  // Every vehicle a test deal touched: on a line, made by its order, or covered by its contracts.
  Map<Id, Asset> viaturas = new Map<Id, Asset>(
    [
      SELECT Id, Name, Product2Id, AccountId, EstadoDeStock__c, EstadoAntesReserva__c, Encomenda__c
      FROM Asset
      WHERE
        Id IN :viaturasDasLinhas
        OR Encomenda__c IN :encomendaIds
        OR ContratoFrota__c IN :servicoIds
        OR ContratoDeLocacao__c IN :locacaoIds
    ]
  );
  List<Task> tarefas = [SELECT Id, WhatId FROM Task WHERE WhatId IN :alvos];
  List<Event> eventos = [SELECT Id, WhatId FROM Event WHERE WhatId IN :alvos];
  List<EmailMessage> emails = [SELECT Id FROM EmailMessage WHERE RelatedToId IN :alvos];
  Integer retomas = [SELECT COUNT() FROM Asset WHERE NegocioDeRetoma__c IN :negocioIds];

  // Snapshot of the vehicles before any change: the flows that run during the delete clear EstadoAntesReserva__c.
  Set<Id> fabrica = new Set<Id>(); // made by a factory order: delete
  Map<Id, String> estadoFinal = new Map<Id, String>(); // vehicles to put back: the stock state they must end in
  Set<Id> entregues = new Set<Id>(); // sold or in a contract: also back on the stock account
  Set<Id> modelos = new Set<Id>();
  for (Asset a : viaturas.values()) {
    modelos.add(a.Product2Id);
    if (a.Encomenda__c != null && encomendaIds.contains(a.Encomenda__c)) {
      fabrica.add(a.Id);
    } else if (a.EstadoDeStock__c == RESERVADO) {
      estadoFinal.put(a.Id, String.isBlank(a.EstadoAntesReserva__c) ? EM_STOCK : a.EstadoAntesReserva__c);
    } else if (a.EstadoDeStock__c == 'Vendido' || a.EstadoDeStock__c == 'Em Contrato') {
      // The delivery flow clears EstadoAntesReserva__c, so the earlier state is gone: stock vehicles are only picked from Em Stock.
      estadoFinal.put(a.Id, EM_STOCK);
      entregues.add(a.Id);
    }
  }

  // Counts per deal for the report.
  Map<String, Integer> cont = new Map<String, Integer>();
  Map<Id, Id> negocioDaCotacao = new Map<Id, Id>();
  for (Quote q : cotacoes) {
    negocioDaCotacao.put(q.Id, q.OpportunityId);
    String k = q.OpportunityId + '|cotações ' + q.Status;
    cont.put(k, (cont.containsKey(k) ? cont.get(k) : 0) + 1);
  }
  for (OpportunityLineItem l : linhas) {
    String k = l.OpportunityId + '|linhas com viatura';
    cont.put(k, (cont.containsKey(k) ? cont.get(k) : 0) + 1);
  }
  for (Order o : encomendas) {
    String k = o.OpportunityId + '|encomendas ' + o.Status;
    cont.put(k, (cont.containsKey(k) ? cont.get(k) : 0) + 1);
  }
  for (Contract c : locacoes) {
    String k = c.Negocio__c + '|contratos de locação ' + c.Status;
    cont.put(k, (cont.containsKey(k) ? cont.get(k) : 0) + 1);
  }
  List<SObject> atividades = new List<SObject>();
  atividades.addAll(tarefas);
  atividades.addAll(eventos);
  for (SObject atv : atividades) {
    Id oQue = (Id) atv.get('WhatId');
    Id negocio = negocioIds.contains(oQue) ? oQue : negocioDaCotacao.get(oQue);
    String k = negocio + '|tarefas e eventos';
    cont.put(k, (cont.containsKey(k) ? cont.get(k) : 0) + 1);
  }
  resumo.add('Negócios de teste encontrados: ' + negocios.size());
  for (Opportunity n : negocios) {
    List<String> partes = new List<String>();
    for (String k : new List<String>(cont.keySet())) {
      if (k.startsWith(n.Id + '|')) {
        partes.add(k.substringAfter('|') + ' ' + cont.get(k));
      }
    }
    partes.sort();
    resumo.add('  ' + n.Name + ' (' + n.StageName + '): ' + (partes.isEmpty() ? 'sem registos ligados' : String.join(partes, ', ')));
  }
  resumo.add(
    'Encontrado: viaturas tocadas ' + viaturas.size() + ' (a repor ' + estadoFinal.size() + ', das quais entregues ' + entregues.size() +
    '; criadas pela encomenda ' + fabrica.size() + '), contratos de locação ' + locacoes.size() + ', contratos de serviço ' + servicos.size() +
    ', tarefas ' + tarefas.size() + ', eventos ' + eventos.size() + ', emails ' + emails.size()
  );
  Set<Id> servicosDeOutros = new Set<Id>();
  for (Opportunity n : negocios) {
    if (n.ContratoDeServico__c != null && !servicoIds.contains(n.ContratoDeServico__c)) {
      servicosDeOutros.add(n.ContratoDeServico__c);
    }
  }
  if (!servicosDeOutros.isEmpty()) {
    resumo.add('AVISO: contratos de serviço escolhidos a mão nos negócios (não criados por eles), deixados como estão: ' + servicosDeOutros);
  }
  if (retomas > 0) {
    resumo.add('AVISO: ' + retomas + ' viatura(s) de retoma ligada(s) aos negócios; não são tocadas (não se sabe se já existiam).');
  }

  // Stock account and the values a vehicle gets back when it was delivered.
  Id contaStock;
  String estadoDeSaida = 'Purchased'; // Asset.Status: the most common one among the vehicles still in stock
  if (!entregues.isEmpty()) {
    List<Account> stock = [SELECT Id FROM Account WHERE Name = :CONTA_STOCK LIMIT 1];
    if (stock.isEmpty()) {
      resumo.add('PARADO: falta a conta "' + CONTA_STOCK + '"; nada foi alterado.');
      System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
      return;
    }
    contaStock = stock[0].Id;
    Integer maior = 0;
    for (AggregateResult ar : [
      SELECT Status st, COUNT(Id) n
      FROM Asset
      WHERE AccountId = :contaStock AND EstadoDeStock__c = :EM_STOCK AND Id NOT IN :viaturas.keySet()
      GROUP BY Status
    ]) {
      if ((Integer) ar.get('n') > maior && ar.get('st') != null) {
        maior = (Integer) ar.get('n');
        estadoDeSaida = (String) ar.get('st');
      }
    }
    Integer comDatas = [
      SELECT COUNT()
      FROM Asset
      WHERE AccountId = :contaStock AND EstadoDeStock__c = :EM_STOCK AND Id NOT IN :viaturas.keySet() AND (PurchaseDate != NULL OR InstallDate != NULL)
    ];
    resumo.add(
      'Entregues repostas com Status "' + estadoDeSaida + '" e sem data de compra nem de instalação. Outras viaturas em stock com alguma dessas datas: ' + comDatas +
      (comDatas > 0 ? ' (AVISO: o stock normal pode ter datas; confirme as viaturas repostas)' : '')
    );
  }

  // ---- 2. Recall pending approvals (deals and quotes), otherwise the record is locked -----------------
  passo = 'recolher aprovações';
  List<Approval.ProcessRequest> pedidos = new List<Approval.ProcessRequest>();
  for (ProcessInstanceWorkitem w : [
    SELECT Id
    FROM ProcessInstanceWorkitem
    WHERE ProcessInstance.TargetObjectId IN :alvos AND ProcessInstance.Status = 'Pending'
  ]) {
    Approval.ProcessWorkitemRequest p = new Approval.ProcessWorkitemRequest();
    p.setAction('Removed');
    p.setWorkitemId(w.Id);
    pedidos.add(p);
  }
  Integer recolhidas = 0;
  if (!pedidos.isEmpty()) {
    for (Approval.ProcessResult r : Approval.process(pedidos, false)) {
      if (r.isSuccess()) {
        recolhidas++;
      } else {
        resumo.add('AVISO: aprovação não recolhida: ' + r.getErrors()[0].getMessage());
      }
    }
  }

  // ---- 3. Files, tasks, events, emails -------------------------------------------------------------
  passo = 'ficheiros e atividades';
  Set<Id> docs = new Set<Id>();
  for (ContentDocumentLink l : [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId IN :alvos]) {
    docs.add(l.ContentDocumentId);
  }
  Set<Id> partilhados = new Set<Id>(); // also linked to something that is not a test record or a user: keep
  // ContentDocumentLink refuses a query whose Id list is empty (found on 2026-11-25, with test deals that had no file).
  if (!docs.isEmpty()) {
    for (ContentDocumentLink l : [SELECT ContentDocumentId, LinkedEntityId FROM ContentDocumentLink WHERE ContentDocumentId IN :docs]) {
      if (!alvos.contains(l.LinkedEntityId) && l.LinkedEntityId.getSobjectType() != User.SObjectType) {
        partilhados.add(l.ContentDocumentId);
      }
    }
  }
  docs.removeAll(partilhados);
  List<ContentDocument> ficheiros = [SELECT Id FROM ContentDocument WHERE Id IN :docs];
  delete ficheiros;
  Database.delete(emails, false); // Enhanced Email may refuse; the tasks below remove the activity anyway
  delete tarefas;
  delete eventos;

  // ---- 4. Vehicle lines first: an open deal with vehicle lines cannot be deleted --------------------
  passo = 'sinal dos negócios';
  // Deleting the lines takes the deal's value to zero, and the rule Sinal_nao_superior_ao_valor then refuses a deposit above it.
  List<Opportunity> comSinal = [SELECT Id FROM Opportunity WHERE Id IN :negocioIds AND ValorDoSinal__c != NULL];
  for (Opportunity n : comSinal) {
    n.ValorDoSinal__c = null;
  }
  update comSinal;
  passo = 'linhas com viatura';
  delete linhas; // the line flow frees Reservado vehicles; the final restore below does not depend on it
  List<Opportunity> semSync = new List<Opportunity>();
  for (Opportunity n : negocios) {
    if (n.SyncedQuoteId != null) {
      semSync.add(new Opportunity(Id = n.Id, SyncedQuoteId = null)); // a syncing quote cannot be deleted
    }
  }
  update semSync;

  // ---- 5. Quotes (their lines go with them; deleting a quote runs no flow) --------------------------
  passo = 'cotações';
  List<QuoteDocument> pdfs = [SELECT Id FROM QuoteDocument WHERE QuoteId IN :cotacaoIds];
  delete pdfs;
  delete cotacoes;

  // ---- 6. What winning the deal created: entitlements, contract lines, contracts ---------------------
  passo = 'contratos';
  delete [SELECT Id FROM Entitlement WHERE ServiceContractId IN :servicoIds];
  delete [SELECT Id FROM ContractLineItem WHERE ServiceContractId IN :servicoIds];
  delete servicos;
  List<Contract> parar = new List<Contract>(); // an activated Contract cannot be deleted: back to Draft first
  for (Contract c : locacoes) {
    if (c.Status != 'Draft') {
      parar.add(new Contract(Id = c.Id, Status = 'Draft'));
    }
  }
  for (Database.SaveResult r : Database.update(parar, false)) {
    if (!r.isSuccess()) {
      resumo.add('AVISO: contrato de locação não passou a Draft: ' + r.getErrors()[0].getMessage());
    }
  }
  delete locacoes;

  // ---- 7. Factory orders: their vehicles, then the orders (an Activated order cannot be deleted) ------
  passo = 'encomendas';
  delete [SELECT Id FROM Asset WHERE Id IN :fabrica];
  List<Order> voltar = new List<Order>();
  for (Order o : encomendas) {
    if (o.Status != 'Encomendada') {
      voltar.add(new Order(Id = o.Id, Status = 'Encomendada')); // Draft category; the flow only reacts to Recebida
    }
  }
  for (Database.SaveResult r : Database.update(voltar, false)) {
    if (!r.isSuccess()) {
      resumo.add('AVISO: encomenda não voltou a Encomendada: ' + r.getErrors()[0].getMessage());
    }
  }
  delete encomendas;

  // ---- 8. Put the stock vehicles back as they were ----------------------------------------------------
  passo = 'repor viaturas';
  List<Asset> repor = new List<Asset>();
  for (Asset a : [
    SELECT Id, EstadoDeStock__c
    FROM Asset
    WHERE Id IN :estadoFinal.keySet()
  ]) {
    Asset nova = new Asset(Id = a.Id, EstadoDeStock__c = estadoFinal.get(a.Id), EstadoAntesReserva__c = null);
    if (entregues.contains(a.Id)) {
      nova.AccountId = contaStock;
      nova.ContactId = null;
      nova.ContratoFrota__c = null;
      nova.ContratoDeLocacao__c = null;
      nova.PurchaseDate = null;
      nova.InstallDate = null;
      nova.Status = estadoDeSaida;
    }
    repor.add(nova);
  }
  update repor;

  // ---- 9. The deals themselves ----------------------------------------------------------------------
  passo = 'negócios';
  delete negocios;

  // ---- 10. Stock counter: deleting a vehicle does not recount, so recount every model touched ---------
  passo = 'recontar stock';
  if (!modelos.isEmpty()) {
    StockDoModelo.recontar(new List<Id>(modelos));
  }

  // ---- 11. Check and summary --------------------------------------------------------------------------
  passo = 'verificar';
  Map<Id, Integer> reais = new Map<Id, Integer>();
  for (AggregateResult ar : [
    SELECT Product2Id p, COUNT(Id) n
    FROM Asset
    WHERE Product2Id IN :modelos AND EstadoDeStock__c = :EM_STOCK
    GROUP BY Product2Id
  ]) {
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
  Map<String, Integer> estados = new Map<String, Integer>();
  for (Asset a : [SELECT EstadoDeStock__c, AccountId FROM Asset WHERE Id IN :estadoFinal.keySet()]) {
    String k = a.EstadoDeStock__c + (a.AccountId == contaStock || contaStock == null ? '' : ' (fora da conta de stock)');
    estados.put(k, (estados.containsKey(k) ? estados.get(k) : 0) + 1);
  }
  resumo.add('Feito: aprovações recolhidas ' + recolhidas + ', ficheiros ' + ficheiros.size() + ', tarefas ' + tarefas.size() + ', eventos ' + eventos.size() + ', emails ' + emails.size());
  resumo.add('Feito: linhas com viatura ' + linhas.size() + ', cotações ' + cotacoes.size() + ' (PDFs ' + pdfs.size() + '), contratos de locação ' + locacoes.size() + ', contratos de serviço ' + servicos.size());
  resumo.add('Feito: viaturas repostas ' + repor.size() + ' ' + estados + ', viaturas de encomenda apagadas ' + fabrica.size() + ', encomendas ' + encomendas.size());
  resumo.add('Feito: negócios apagados ' + negocios.size() + '; modelos recontados ' + modelos.size() + ' (desacertos: ' + desacertos + ')');
  passo = 'moradas de teste';
  List<Account> moradas = [SELECT Id FROM Account WHERE BillingStreet LIKE :padrao];
  for (Account conta : moradas) {
    conta.BillingStreet = null;
  }
  update moradas;
  resumo.add('Feito: moradas de teste retiradas das contas ' + moradas.size());
  resumo.add('Negócios de teste que ainda existem: ' + [SELECT COUNT() FROM Opportunity WHERE Name LIKE :padrao]);
  resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
} catch (Exception e) {
  resumo.add('ERRO no passo "' + passo + '": ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + '). Tudo anulado (rollback).');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) {
  Database.rollback(sp);
}
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
