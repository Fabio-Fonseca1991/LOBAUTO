// 4-atividades-do-administrador: activity for the ADMINISTRATOR's own user (Fábio) on his open private deals, so the agents'
// answers are not empty when he asks as himself: "Que emails tenho por responder?", "Como vai a minha semana?", the agenda and
// the task list. data/demo/5-atividades.apex does the same for the rep on the fleet deals; this one never touches the rep's records.
//   - 4 incoming client emails to him (urgent and important, important, important, can wait)
//   - 2 meetings (one ended on the last working day, with no result; one on the next working day)
//   - 3 open tasks (due today, the next working day, two working days from now); none overdue
// Run: sf apex run --file data/agentes-loba/4-atividades-do-administrador.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the summary and ROLLS BACK; a temporary copy with false really writes.
// Self-cleaning: it first deletes its own earlier output, so it can be re-run on the demo morning to refresh the dates.
// Markers: emails -> MessageIdentifier '<loba-admin-N@exemplo.invalid>'; meetings and tasks -> the exact subjects below, owned by him,
// on an open deal. Everything hangs on an OPEN deal, so the demo reload (data/demo, step 0) removes it with the deals: run this after it.
Boolean SIMULAR = true;
Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
String ADMIN_USER = 'fabio@lobauto.com';
String MARCA = '<loba-admin-%@exemplo.invalid>';
// deal name, sender = the deal's buyer (a person account)
String N_MARIA = 'Maria Santos - Mercedes-Benz Classe B 200';
String N_JOAO = 'João Ferreira - Mercedes-Benz Classe B 200';
String N_ANA = 'Ana Rodrigues - Mercedes-Benz CLA 200';
String N_PEDRO = 'Pedro Oliveira - Mercedes-Benz Classe S 450 d 4MATIC';
String N_HUGO = 'Hugo Barbosa - Mercedes-Benz GLC 300 e 4MATIC';
// emails: deal, hours ago, subject, text
List<List<String>> EMAILS = new List<List<String>>{
  new List<String>{ N_MARIA, '2', 'Preço final do Classe B', 'Bom dia,\n\nPreciso de decidir hoje: consegue confirmar-me até ao fim do dia o preço final do Classe B com o desconto de que falámos? Tenho outra proposta de um concessionário concorrente.\n\nObrigada,\nMaria Santos' },
  new List<String>{ N_ANA, '5', 'Data de entrega do CLA', 'Olá,\n\nJá assinámos o contrato-promessa. Consegue confirmar-me a data de entrega do CLA, para eu tratar do seguro e da transferência?\n\nObrigada,\nAna Rodrigues' },
  new List<String>{ N_JOAO, '19', 'Simulação do financiamento', 'Boa tarde,\n\nAntes de avançar gostava de ver a simulação do financiamento a 48 e a 60 meses. Pode enviar-ma?\n\nCumprimentos,\nJoão Ferreira' },
  new List<String>{ N_PEDRO, '27', 'Opcionais do Classe S', 'Olá,\n\nQuando puder, envie-me a lista de opcionais do Classe S 450 d. Não tenho pressa, estou só a comparar.\n\nObrigado,\nPedro Oliveira' }
};
// meetings: deal, 'passada' or 'futura', start, end, subject, description
List<List<String>> REUNIOES = new List<List<String>>{
  new List<String>{ N_JOAO, 'passada', '15:00', '16:00', 'Reunião: condições de financiamento', 'Conversa sobre a entrada e o prazo do financiamento do Classe B.' },
  new List<String>{ N_MARIA, 'futura', '15:30', '16:30', 'Reunião: fecho da proposta do Classe B', 'Rever o preço final e fechar a proposta.' }
};
// tasks: deal, working days from today, subject
List<List<String>> TAREFAS = new List<List<String>>{
  new List<String>{ N_JOAO, '0', 'Enviar a simulação de financiamento a 48 e 60 meses' },
  new List<String>{ N_ANA, '1', 'Confirmar a data de entrega do CLA' },
  new List<String>{ N_HUGO, '2', 'Ligar para apresentar o GLC 300 e' }
};
Datetime agora = Datetime.now();
TimeZone lisboa = TimeZone.getTimeZone('Europe/Lisbon');
Date hoje = Date.valueOf(agora.format('yyyy-MM-dd', 'Europe/Lisbon'));
Date segunda0 = Date.newInstance(1900, 1, 1); // a Monday
Set<String> fixos = new Set<String>{ '01-01', '04-25', '05-01', '06-10', '08-15', '10-05', '11-01', '12-01', '12-08', '12-25' };
Set<Date> naoUteis = new Set<Date>(); // weekends and fixed holidays, from hoje-14 to hoje+30
for (Integer n = -14; n <= 30; n++) {
  Date x = hoje.addDays(n);
  String chave = String.valueOf(100 + x.month()).right(2) + '-' + String.valueOf(100 + x.day()).right(2);
  if (Math.mod(segunda0.daysBetween(x), 7) >= 5 || fixos.contains(chave)) { naoUteis.add(x); }
}
try {
  // ---- 0. Read and check (nothing is written yet) ----------------------------------------------------
  passo = 'ler';
  List<User> eus = [SELECT Id, Name, Email FROM User WHERE Username = :ADMIN_USER AND IsActive = TRUE];
  if (eus.isEmpty()) {
    System.debug(LoggingLevel.ERROR, 'RESULT PARADO: falta o utilizador ativo ' + ADMIN_USER + '; nada foi alterado.');
    return;
  }
  User eu = eus[0];
  Set<String> nomes = new Set<String>{ N_MARIA, N_JOAO, N_ANA, N_PEDRO, N_HUGO };
  Map<String, Opportunity> negocio = new Map<String, Opportunity>();
  for (Opportunity op : [
    SELECT Id, Name, Account.Name, Account.PersonContactId, Account.PersonEmail FROM Opportunity
    WHERE IsClosed = FALSE AND OwnerId = :eu.Id AND Name IN :nomes AND Account.IsPersonAccount = TRUE
  ]) { negocio.put(op.Name, op); }
  List<String> emFalta = new List<String>();
  for (String n : nomes) { if (!negocio.containsKey(n)) { emFalta.add(n); } }
  if (!emFalta.isEmpty()) {
    System.debug(LoggingLevel.ERROR, 'RESULT PARADO: negócio aberto do administrador em falta (corre primeiro a recarga da demo): ' + String.join(emFalta, '; ') + '; nada foi alterado.');
    return;
  }

  // ---- 1. Remove what an earlier run created ----------------------------------------------------------
  passo = 'limpar';
  Set<String> assuntos = new Set<String>();
  for (List<String> r : REUNIOES) { assuntos.add(r[4]); }
  for (List<String> t : TAREFAS) { assuntos.add(t[2]); }
  Map<Id, Opportunity> abertos = new Map<Id, Opportunity>([SELECT Id FROM Opportunity WHERE IsClosed = FALSE]);
  List<EmailMessage> antigos = [SELECT Id, ActivityId FROM EmailMessage WHERE MessageIdentifier LIKE :MARCA];
  Set<Id> tarefasDeEmails = new Set<Id>();
  for (EmailMessage em : antigos) { if (em.ActivityId != null) { tarefasDeEmails.add(em.ActivityId); } }
  List<Event> reunioesAntigas = new List<Event>();
  for (Event ev : [SELECT Id, WhatId FROM Event WHERE OwnerId = :eu.Id AND Subject IN :assuntos]) { if (abertos.containsKey(ev.WhatId)) { reunioesAntigas.add(ev); } }
  List<Task> tarefasAntigas = new List<Task>();
  for (Task ta : [SELECT Id, WhatId FROM Task WHERE OwnerId = :eu.Id AND Subject IN :assuntos]) { if (abertos.containsKey(ta.WhatId)) { tarefasAntigas.add(ta); } }
  resumo.add('Removidos de uma execução anterior: emails ' + antigos.size() + ', reuniões ' + reunioesAntigas.size() + ', tarefas ' + tarefasAntigas.size());
  delete antigos;
  delete [SELECT Id FROM Task WHERE Id IN :tarefasDeEmails];
  delete reunioesAntigas;
  delete tarefasAntigas;

  // ---- 2. Incoming emails ------------------------------------------------------------------------------
  passo = 'emails';
  List<EmailMessage> novosEmails = new List<EmailMessage>();
  for (Integer j = 0; j < EMAILS.size(); j++) {
    Opportunity op = negocio.get(EMAILS[j][0]);
    novosEmails.add(new EmailMessage(
      Incoming = true, Status = '0', Subject = EMAILS[j][2], TextBody = EMAILS[j][3],
      FromName = op.Account.Name, FromAddress = op.Account.PersonEmail, ToAddress = eu.Email,
      MessageDate = agora.addHours(-Integer.valueOf(EMAILS[j][1])),
      MessageIdentifier = '<loba-admin-' + (j + 1) + '@exemplo.invalid>', RelatedToId = op.Id
    ));
  }
  insert novosEmails;
  List<EmailMessageRelation> ligacoes = new List<EmailMessageRelation>();
  for (Integer j = 0; j < novosEmails.size(); j++) {
    ligacoes.add(new EmailMessageRelation(EmailMessageId = novosEmails[j].Id, RelationId = negocio.get(EMAILS[j][0]).Account.PersonContactId, RelationType = 'FromAddress'));
    ligacoes.add(new EmailMessageRelation(EmailMessageId = novosEmails[j].Id, RelationId = eu.Id, RelationType = 'ToAddress'));
  }
  insert ligacoes;

  // ---- 3. Meetings (Lisbon wall-clock time) -------------------------------------------------------------
  passo = 'reuniões';
  List<Event> novasReunioes = new List<Event>();
  List<String> quando = new List<String>();
  for (List<String> r : REUNIOES) {
    Date dia = hoje;
    Integer sentido = r[1] == 'passada' ? -1 : 1;
    dia = dia.addDays(sentido);
    while (naoUteis.contains(dia)) { dia = dia.addDays(sentido); }
    Datetime g1 = Datetime.newInstanceGmt(dia, Time.newInstance(Integer.valueOf(r[2].substring(0, 2)), Integer.valueOf(r[2].substring(3, 5)), 0, 0));
    Datetime g2 = Datetime.newInstanceGmt(dia, Time.newInstance(Integer.valueOf(r[3].substring(0, 2)), Integer.valueOf(r[3].substring(3, 5)), 0, 0));
    Opportunity op = negocio.get(r[0]);
    novasReunioes.add(new Event(
      OwnerId = eu.Id, Subject = r[4], Description = r[5], Location = 'Stand Lobauto',
      StartDateTime = Datetime.newInstance(g1.getTime() - lisboa.getOffset(g1)), EndDateTime = Datetime.newInstance(g2.getTime() - lisboa.getOffset(g2)),
      WhatId = op.Id, WhoId = op.Account.PersonContactId
    ));
    quando.add(String.valueOf(dia) + ' ' + r[2]);
  }
  insert novasReunioes;

  // ---- 4. Tasks ------------------------------------------------------------------------------------------
  passo = 'tarefas';
  List<Task> novasTarefas = new List<Task>();
  List<String> vencem = new List<String>();
  for (List<String> t : TAREFAS) {
    Date dia = hoje;
    Integer feitos = 0;
    while (feitos < Integer.valueOf(t[1])) { dia = dia.addDays(1); if (!naoUteis.contains(dia)) { feitos++; } }
    Opportunity op = negocio.get(t[0]);
    novasTarefas.add(new Task(
      OwnerId = eu.Id, Subject = t[2], ActivityDate = dia, Status = 'Not Started', Priority = 'Normal',
      WhatId = op.Id, WhoId = op.Account.PersonContactId
    ));
    vencem.add(String.valueOf(dia));
  }
  insert novasTarefas;

  passo = 'resumo';
  resumo.add('Emails criados: ' + novosEmails.size() + ' (relações ' + ligacoes.size() + ')');
  resumo.add('Reuniões criadas: ' + novasReunioes.size() + ' em ' + String.join(quando, ' e '));
  resumo.add('Tarefas criadas: ' + novasTarefas.size() + ' com data ' + String.join(vencem, ', '));
  resumo.add('LIMITES: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000');
} catch (Exception e) {
  resumo.add('ERRO [' + passo + '] ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + ')');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, ' || '));
  return;
}
if (SIMULAR) { Database.rollback(sp); }
resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, ' || '));
