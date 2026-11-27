// 0b-limpar-leads-atividades: the second half of the cleanup. Deletes the leads that are not converted (with their tasks and
// events), the loose OPEN tasks and the loose FUTURE events of the demo users, and the seed emails of an earlier reload.
// Runs after 0-limpar-aberto.apex (the open deals and what hangs from them are already gone). Both are idempotent.
// Run:  sf apex run --file data/demo/0b-limpar-leads-atividades.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the plan and what it did, and ROLLS BACK. Set it to false to really clean.
// Deletes only: Lead (IsConverted = false), Task, Event, EmailMessage. Never a converted lead, a closed task, a past event, or any
//   activity whose WhatId is history: a Case, WorkOrder, Contract, ServiceContract, Asset, Order, a closed deal or a quote of one.
// Never touches Account, Contact, Opportunity, Quote, Asset, Campaign or User. Campaign members of the deleted leads go with them.
// The hard guards come first: any of them stops the script with PARADO before the first change.
Boolean SIMULAR = true;

List<String> DONOS = new List<String>{ 'fabio@lobauto.com', 'ricardofilipe@lobauto.com' };
String REP_USER = 'ricardofilipe@lobauto.com';
String ADMIN_USER = 'fabio@lobauto.com';
String MARCA_EMAIL = '<loba-demo-%@exemplo.invalid>';

Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
try {
  // ---- 0. Prerequisites: the two active users ------------------------------------------------------------
  passo = 'utilizadores';
  Integer ativos = [SELECT COUNT() FROM User WHERE Username IN :new List<String>{ REP_USER, ADMIN_USER } AND IsActive = TRUE];
  if (ativos != 2) {
    resumo.add('PARADO: falta um dos utilizadores ativos ' + REP_USER + ' / ' + ADMIN_USER + '; nada foi alterado.');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }

  // ---- 1. Find everything (nothing is changed here) ---------------------------------------------------------
  passo = 'procurar';
  List<Lead> leads = [
    SELECT Id, Name, Company, Status, IsConverted, RecordType.DeveloperName, Owner.Username
    FROM Lead
    WHERE IsConverted = FALSE
    ORDER BY RecordType.DeveloperName, Name
  ];
  Set<Id> leadIds = new Map<Id, Lead>(leads).keySet();
  List<Task> tarefasLeads = leadIds.isEmpty() ? new List<Task>() : [SELECT Id, IsClosed, WhatId FROM Task WHERE WhoId IN :leadIds];
  List<Event> eventosLeads = leadIds.isEmpty() ? new List<Event>() : [SELECT Id, WhatId FROM Event WHERE WhoId IN :leadIds];
  Set<Id> jaContadas = new Set<Id>();
  for (Task t : tarefasLeads) {
    jaContadas.add(t.Id);
  }
  for (Event ev : eventosLeads) {
    jaContadas.add(ev.Id);
  }

  // History: an activity on one of these stays, whatever its state.
  Set<Schema.SObjectType> historia = new Set<Schema.SObjectType>{
    Case.SObjectType, WorkOrder.SObjectType, Contract.SObjectType, ServiceContract.SObjectType, Asset.SObjectType, Order.SObjectType
  };
  Datetime hojeInicio = Datetime.newInstance(Date.today(), Time.newInstance(0, 0, 0, 0));
  List<Task> tarefasAbertas = [
    SELECT Id, Subject, WhatId, WhoId, TaskSubtype, ActivityDate, IsClosed, Owner.Username
    FROM Task
    WHERE IsClosed = FALSE AND Owner.Username IN :DONOS AND Id NOT IN :jaContadas
  ];
  List<Event> eventosFuturos = [
    SELECT Id, Subject, WhatId, WhoId, StartDateTime, Owner.Username
    FROM Event
    WHERE StartDateTime >= :hojeInicio AND Owner.Username IN :DONOS AND Id NOT IN :jaContadas
  ];
  // Deals and quotes the loose activities point to: closed ones are history.
  Set<Id> negociosVistos = new Set<Id>();
  Set<Id> cotacoesVistas = new Set<Id>();
  List<SObject> soltas = new List<SObject>();
  soltas.addAll(tarefasAbertas);
  soltas.addAll(eventosFuturos);
  for (SObject s : soltas) {
    Id w = (Id) s.get('WhatId');
    if (w == null) {
      continue;
    }
    if (w.getSobjectType() == Opportunity.SObjectType) {
      negociosVistos.add(w);
    } else if (w.getSobjectType() == Quote.SObjectType) {
      cotacoesVistas.add(w);
    }
  }
  Set<Id> fechados = new Set<Id>();
  for (Opportunity o : [SELECT Id FROM Opportunity WHERE Id IN :negociosVistos AND IsClosed = TRUE]) {
    fechados.add(o.Id);
  }
  for (Quote q : [SELECT Id FROM Quote WHERE Id IN :cotacoesVistas AND Opportunity.IsClosed = TRUE]) {
    fechados.add(q.Id);
  }
  List<Task> tarefasApagar = new List<Task>();
  List<Event> eventosApagar = new List<Event>();
  List<String> mantidas = new List<String>();
  for (Task t : tarefasAbertas) {
    if (t.WhatId != null && (historia.contains(t.WhatId.getSobjectType()) || fechados.contains(t.WhatId))) {
      mantidas.add('tarefa "' + t.Subject + '"');
    } else {
      tarefasApagar.add(t);
    }
  }
  for (Event ev : eventosFuturos) {
    if (ev.WhatId != null && (historia.contains(ev.WhatId.getSobjectType()) || fechados.contains(ev.WhatId))) {
      mantidas.add('evento "' + ev.Subject + '"');
    } else {
      eventosApagar.add(ev);
    }
  }
  // Enhanced Email: the email of an open email task goes first (an email task cannot outlive its email cleanly).
  Set<Id> tarefasEmail = new Set<Id>();
  for (Task t : tarefasApagar) {
    if (t.TaskSubtype == 'Email') {
      tarefasEmail.add(t.Id);
    }
  }
  for (Task t : tarefasLeads) {
    tarefasEmail.add(t.Id);
  }
  Map<Id, EmailMessage> emails = new Map<Id, EmailMessage>();
  if (!tarefasEmail.isEmpty()) {
    for (EmailMessage em : [SELECT Id, ActivityId, RelatedToId, MessageIdentifier FROM EmailMessage WHERE ActivityId IN :tarefasEmail]) {
      emails.put(em.Id, em);
    }
  }
  for (EmailMessage em : [SELECT Id, ActivityId, RelatedToId, MessageIdentifier FROM EmailMessage WHERE MessageIdentifier LIKE :MARCA_EMAIL]) {
    emails.put(em.Id, em);
  }

  // ---- 2. HARD GUARDS: anything wrong stops here, before the first change --------------------------------------
  passo = 'guardas';
  List<String> paragens = new List<String>();
  for (Lead l : leads) { // H1: never a converted lead
    if (l.IsConverted) {
      paragens.add('H1 lead convertida selecionada: ' + l.Name);
    }
  }
  Set<Id> paisEmail = new Set<Id>();
  for (EmailMessage em : emails.values()) {
    if (em.RelatedToId != null) {
      paisEmail.add(em.RelatedToId);
    }
  }
  for (Opportunity o : [SELECT Name FROM Opportunity WHERE Id IN :paisEmail AND IsClosed = TRUE]) { // H2: never an email of a closed deal
    paragens.add('H2 email de um negócio fechado: ' + o.Name);
  }
  for (EmailMessage em : emails.values()) { // H3: an email we delete must be a seed email or the email of a task we delete
    Boolean daSemente = em.MessageIdentifier != null && em.MessageIdentifier.startsWith('<loba-demo-') && em.MessageIdentifier.endsWith('@exemplo.invalid>');
    if (!daSemente && !tarefasEmail.contains(em.ActivityId)) {
      paragens.add('H3 email fora do plano: ' + em.Id);
    }
  }
  for (Task t : tarefasApagar) { // H4: never a closed task (the query says open; checked again)
    if (t.IsClosed) {
      paragens.add('H4 tarefa fechada selecionada: ' + t.Subject);
    }
  }
  for (Event ev : eventosApagar) { // H5: never a past event
    if (ev.StartDateTime < hojeInicio) {
      paragens.add('H5 evento passado selecionado: ' + ev.Subject);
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

  // ---- 3. The plan: print what will be deleted BEFORE deleting anything -----------------------------------------
  List<String> plano = new List<String>();
  plano.add('PLANO: leads por converter a apagar ' + leads.size());
  for (Lead l : leads) {
    plano.add('  ' + l.RecordType.DeveloperName + ' · ' + l.Status + ' · ' + l.Name + (String.isBlank(l.Company) ? '' : ' (' + l.Company + ')') + ' · ' + l.Owner.Username);
  }
  plano.add('PLANO: tarefas abertas soltas a apagar ' + tarefasApagar.size());
  for (Task t : tarefasApagar) {
    plano.add('  ' + t.Subject + ' · ' + t.Owner.Username + ' · ' + (t.ActivityDate == null ? 'sem data' : String.valueOf(t.ActivityDate)));
  }
  plano.add('PLANO: eventos futuros soltos a apagar ' + eventosApagar.size());
  for (Event ev : eventosApagar) {
    plano.add('  ' + ev.Subject + ' · ' + ev.Owner.Username + ' · ' + ev.StartDateTime.format('yyyy-MM-dd HH:mm', 'Europe/Lisbon'));
  }
  plano.add('PLANO: tarefas e eventos das leads ' + (tarefasLeads.size() + eventosLeads.size()) + ', emails ' + emails.size() + ', mantidas (história) ' + mantidas.size());
  if (!mantidas.isEmpty()) {
    plano.add('  mantidas: ' + String.join(mantidas, '; '));
  }
  resumo.addAll(plano);
  System.debug(LoggingLevel.ERROR, 'RESULT-INICIO 0b-limpar-leads-atividades');
  System.debug(LoggingLevel.ERROR, 'RESULT-PLANO ' + String.join(plano, '\n'));

  if (leads.isEmpty() && tarefasApagar.isEmpty() && eventosApagar.isEmpty() && emails.isEmpty()) {
    resumo.add('LIMPO: nada a apagar.');
    Database.rollback(sp);
    resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }

  // ---- 4. Emails first, then the activities, then the leads -------------------------------------------------------
  passo = 'emails';
  Integer emailsFalhados = 0;
  for (Database.DeleteResult r : Database.delete(emails.values(), false)) {
    if (!r.isSuccess()) {
      emailsFalhados++;
      resumo.add('AVISO: email não apagado: ' + r.getErrors()[0].getMessage());
    }
  }
  passo = 'tarefas e eventos';
  Set<Id> tarefaIds = new Set<Id>();
  for (Task t : tarefasApagar) {
    tarefaIds.add(t.Id);
  }
  for (Task t : tarefasLeads) {
    tarefaIds.add(t.Id);
  }
  Set<Id> eventoIds = new Set<Id>();
  for (Event ev : eventosApagar) {
    eventoIds.add(ev.Id);
  }
  for (Event ev : eventosLeads) {
    eventoIds.add(ev.Id);
  }
  List<Task> tarefasRestam = [SELECT Id FROM Task WHERE Id IN :tarefaIds]; // deleting an email can take its task along
  delete tarefasRestam;
  List<Event> eventosRestam = [SELECT Id FROM Event WHERE Id IN :eventoIds];
  delete eventosRestam;
  passo = 'leads';
  delete leads;

  // ---- 5. Summary -------------------------------------------------------------------------------------------------
  passo = 'verificar';
  Integer leadsRestam = [SELECT COUNT() FROM Lead WHERE IsConverted = FALSE];
  Integer sementesRestam = [SELECT COUNT() FROM EmailMessage WHERE MessageIdentifier LIKE :MARCA_EMAIL];
  resumo.add('Feito: emails ' + emails.size() + ' (não apagados ' + emailsFalhados + '), tarefas ' + tarefaIds.size() + ', eventos ' + eventoIds.size() + ', leads ' + leads.size());
  resumo.add(leadsRestam == 0 && sementesRestam == 0 ? 'LIMPO: nenhuma lead por converter nem email de uma reposição anterior.' : 'restam ' + leadsRestam + ' leads e ' + sementesRestam + ' emails da reposição: ver acima.');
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
