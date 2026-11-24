// Lobauto demo org only: sample data for the two LOBA agents (Agente Comercial and Quotation Manager).
// It fills what the org lacks so three answers are not empty: "Que emails tenho por responder?",
// "Como vai a minha semana?" and the decision-maker line of a deal summary.
//   - 3 incoming client emails to Ricardo Fonseca (urgent + important, important, can wait)
//   - 2 client meetings (one ended yesterday with no result, one later this week)
//   - 1 open task due this week
//   - Role "Decision Maker" on the blank contact roles of Ricardo's fleet deals, plus 2 new contact roles
// Run:  sf apex run --file data/agentes-loba/1-dados-exemplo.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the summary and ROLLS BACK. Set it to false for the real run.
// Idempotent: it first removes what an earlier run created (same rules as 0-limpar.apex), then creates again.
// All dates are relative to the day it runs. Marker (see LEIA-ME.md):
//   emails  -> MessageIdentifier '<loba-demo-N@exemplo.invalid>' (a field the product does not show)
//   events and task -> the exact subjects below, owned by the rep
//   roles   -> the three Role Ids in ROLES_EXISTENTES and the two (opportunity, contact) pairs created here
Boolean SIMULAR = true;

String PAPEL = 'Decision Maker';
String ID_PREFIXO = '<loba-demo-';
String ID_SUFIXO = '@exemplo.invalid>';
Set<Id> ROLES_EXISTENTES = new Set<Id>{
  '00KgK00002R7jXhUAJ',
  '00KgK00002RqYEjUAN',
  '00KgK00002SEFIHUA5'
};
String ASSUNTO_REUNIAO_ONTEM = 'Reunião de levantamento: frota e manutenção';
String ASSUNTO_REUNIAO_PROXIMA = 'Apresentação da proposta de renovação de frota';
String ASSUNTO_TAREFA = 'Enviar a minuta do contrato de manutenção';
// Decision-maker contact roles created here: deal name prefix + contact e-mail.
List<List<String>> ROLES_NOVAS = new List<List<String>>{
  new List<String>{ 'Cimentos do Tejo - Renova%', 'vitor.almeida@cimentostejo.pt' },
  new List<String>{ 'Farmacias Reunidas do Porto - Renovacao%', 'bruno.machado@farmaciasreunidas.pt' }
};

Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
try {
  User rep = [SELECT Id, Name, Email FROM User WHERE Name = 'Ricardo Fonseca' AND IsActive = TRUE LIMIT 1];

  // ---- 1. Remove what an earlier run created ------------------------------------------------------
  List<EmailMessage> antigos = [
    SELECT Id, ActivityId
    FROM EmailMessage
    WHERE MessageIdentifier LIKE '<loba-demo-%@exemplo.invalid>'
  ];
  Set<Id> tarefasDeEmails = new Set<Id>();
  for (EmailMessage m : antigos) {
    if (m.ActivityId != null) {
      tarefasDeEmails.add(m.ActivityId);
    }
  }
  List<Event> reunioesAntigas = [
    SELECT Id
    FROM Event
    WHERE OwnerId = :rep.Id AND Subject IN :new List<String>{ ASSUNTO_REUNIAO_ONTEM, ASSUNTO_REUNIAO_PROXIMA }
  ];
  List<Task> tarefasAntigas = [
    SELECT Id
    FROM Task
    WHERE OwnerId = :rep.Id AND Subject = :ASSUNTO_TAREFA
  ];
  Integer removidos = antigos.size() + reunioesAntigas.size() + tarefasAntigas.size();
  delete antigos;
  delete [SELECT Id FROM Task WHERE Id IN :tarefasDeEmails];
  delete reunioesAntigas;
  delete tarefasAntigas;
  for (List<String> par : ROLES_NOVAS) {
    delete [
      SELECT Id
      FROM OpportunityContactRole
      WHERE Opportunity.Name LIKE :par[0] AND Opportunity.OwnerId = :rep.Id AND Contact.Email = :par[1] AND Role = :PAPEL
    ];
  }
  resumo.add('Removidos de uma execução anterior: ' + removidos);

  // ---- 2. The deals and contacts ------------------------------------------------------------------
  Map<String, Opportunity> negocio = new Map<String, Opportunity>();
  for (String prefixo : new List<String>{
    'Cimentos do Tejo - Renova%',
    'Farmacias Reunidas do Porto - Renovacao%',
    'Transportes Silva - Contrato%',
    'Frota Atlantico - Renovacao%'
  }) {
    List<Opportunity> achados = [
      SELECT Id, Name, StageName
      FROM Opportunity
      WHERE Name LIKE :prefixo AND OwnerId = :rep.Id AND IsClosed = FALSE AND RecordType.DeveloperName = 'Frota_B2B'
    ];
    if (achados.size() != 1) {
      throw new IllegalArgumentException('Esperava 1 oportunidade aberta de frota para "' + prefixo + '", encontrei ' + achados.size());
    }
    negocio.put(prefixo, achados[0]);
  }
  Opportunity cimentos = negocio.get('Cimentos do Tejo - Renova%');
  Opportunity farmacias = negocio.get('Farmacias Reunidas do Porto - Renovacao%');
  Opportunity silva = negocio.get('Transportes Silva - Contrato%');
  Opportunity atlantico = negocio.get('Frota Atlantico - Renovacao%');

  Map<String, Contact> contacto = new Map<String, Contact>();
  for (Contact c : [
    SELECT Id, Name, Email, AccountId
    FROM Contact
    WHERE Email IN :new List<String>{
      'vitor.almeida@cimentostejo.pt',
      'marta.lourenco@cimentostejo.pt',
      'catia.ribeiro@farmaciasreunidas.pt',
      'bruno.machado@farmaciasreunidas.pt',
      'nuno.silva@transportessilva.pt',
      'tiago.nogueira@frotaatlantico.pt'
    }
  ]) {
    contacto.put(c.Email, c);
  }
  for (String e : new List<String>{
    'vitor.almeida@cimentostejo.pt',
    'marta.lourenco@cimentostejo.pt',
    'catia.ribeiro@farmaciasreunidas.pt',
    'bruno.machado@farmaciasreunidas.pt',
    'nuno.silva@transportessilva.pt',
    'tiago.nogueira@frotaatlantico.pt'
  }) {
    if (!contacto.containsKey(e)) {
      throw new IllegalArgumentException('Contacto não encontrado: ' + e);
    }
  }

  // ---- 3. Decision-maker roles --------------------------------------------------------------------
  List<OpportunityContactRole> existentes = [
    SELECT Id, Role, Opportunity.OwnerId, Opportunity.RecordType.DeveloperName
    FROM OpportunityContactRole
    WHERE Id IN :ROLES_EXISTENTES
  ];
  Integer papeisDefinidos = 0;
  List<OpportunityContactRole> aAtualizar = new List<OpportunityContactRole>();
  for (OpportunityContactRole r : existentes) {
    if (r.Opportunity.OwnerId != rep.Id || r.Opportunity.RecordType.DeveloperName != 'Frota_B2B') {
      throw new IllegalArgumentException('O papel ' + r.Id + ' já não é de uma oportunidade de frota do Ricardo.');
    }
    if (String.isBlank(r.Role)) {
      r.Role = PAPEL;
      papeisDefinidos++;
      aAtualizar.add(r);
    }
  }
  update aAtualizar; // only the blank ones: the others are not touched
  List<OpportunityContactRole> novos = new List<OpportunityContactRole>();
  for (List<String> par : ROLES_NOVAS) {
    Opportunity o = negocio.get(par[0]);
    Contact c = contacto.get(par[1]);
    novos.add(
      new OpportunityContactRole(OpportunityId = o.Id, ContactId = c.Id, Role = PAPEL, IsPrimary = true)
    );
  }
  insert novos;

  // ---- 4. Three incoming emails -------------------------------------------------------------------
  // Hours before now: 3, 20 and 31, so they arrive at different hours of the last two days.
  List<List<String>> emailsDados = new List<List<String>>{
    new List<String>{
      'vitor.almeida@cimentostejo.pt',
      cimentos.Id,
      '3',
      'Prazo de entrega dos 2 pesados de obra',
      'Bom dia,\n\nPrecisamos com urgência de confirmação da data de entrega dos dois pesados de obra, até sexta-feira, para fechar o planeamento da obra de dezembro. Podem confirmar-nos o prazo e a matrícula provisória?\n\nCumprimentos,\nVítor Almeida'
    },
    new List<String>{
      'marta.lourenco@cimentostejo.pt',
      cimentos.Id,
      '20',
      'Documento em falta para o contrato',
      'Bom dia,\n\nPara concluirmos o processo do contrato, falta-nos a minuta com as condições da manutenção incluída. Quando nos podem enviar?\n\nObrigada,\nMarta Lourenço'
    },
    new List<String>{
      'catia.ribeiro@farmaciasreunidas.pt',
      farmacias.Id,
      '31',
      'Ficha técnica dos semi-reboques frigoríficos',
      'Olá,\n\nQuando puderem, enviem-nos a ficha técnica dos semi-reboques frigoríficos e uma simulação da mensalidade de leasing, para juntarmos ao nosso processo.\n\nObrigada,\nCátia Ribeiro'
    }
  };
  Datetime agora = Datetime.now();
  List<EmailMessage> emails = new List<EmailMessage>();
  for (Integer i = 0; i < emailsDados.size(); i++) {
    List<String> e = emailsDados[i];
    Contact c = contacto.get(e[0]);
    emails.add(
      new EmailMessage(
        Incoming = true,
        Status = '0',
        Subject = e[3],
        TextBody = e[4],
        FromName = c.Name,
        FromAddress = c.Email,
        ToAddress = rep.Email,
        MessageDate = agora.addHours(-Integer.valueOf(e[2])),
        MessageIdentifier = ID_PREFIXO + (i + 1) + ID_SUFIXO,
        RelatedToId = (Id) e[1]
      )
    );
  }
  insert emails;
  List<EmailMessageRelation> ligacoes = new List<EmailMessageRelation>();
  for (Integer i = 0; i < emails.size(); i++) {
    ligacoes.add(
      new EmailMessageRelation(
        EmailMessageId = emails[i].Id,
        RelationId = contacto.get(emailsDados[i][0]).Id,
        RelationType = 'FromAddress'
      )
    );
    ligacoes.add(new EmailMessageRelation(EmailMessageId = emails[i].Id, RelationId = rep.Id, RelationType = 'ToAddress'));
  }
  insert ligacoes;

  // ---- 5. Two meetings and one task ---------------------------------------------------------------
  // Everything in Lisbon time, whatever the time zone of the user running the script.
  TimeZone lisboa = TimeZone.getTimeZone('Europe/Lisbon');
  Date umaSegunda = Date.newInstance(1900, 1, 1); // a Monday
  Set<String> feriados = new Set<String>{ '01-01', '04-25', '05-01', '06-10', '08-15', '10-05', '11-01', '12-01', '12-08', '12-25' }; // fixed national holidays
  Date hoje = Date.valueOf(agora.format('yyyy-MM-dd', 'Europe/Lisbon'));
  Integer horaLisboa = Integer.valueOf(agora.format('H', 'Europe/Lisbon'));
  Integer diaSemana = Math.mod(umaSegunda.daysBetween(hoje), 7); // 0 = Monday
  Date segundaDestaSemana = hoje.addDays(-diaSemana);
  Date sexta = segundaDestaSemana.addDays(4);

  // The ended meeting: the latest working day before today that is still in this week (Monday to Sunday).
  // On a Monday (or the day after a Monday holiday) there is none: it is today 08:30-09:30, which needs the run to
  // be after 10:00; before that the script stops with a message instead of creating a meeting that has not ended.
  Date diaOntem = null;
  Time ontemDe = Time.newInstance(10, 0, 0, 0);
  Time ontemAte = Time.newInstance(11, 0, 0, 0);
  for (Integer k = 1; k <= 6 && diaOntem == null; k++) {
    Date d = hoje.addDays(-k);
    if (d >= segundaDestaSemana && Math.mod(umaSegunda.daysBetween(d), 7) <= 4 && !feriados.contains(String.valueOf(100 + d.month()).right(2) + '-' + String.valueOf(100 + d.day()).right(2))) {
      diaOntem = d;
    }
  }
  if (diaOntem == null) {
    if (horaLisboa < 10) {
      throw new IllegalArgumentException('Nenhum dia útil anterior nesta semana: corra o script depois das 10:00 (hora de Lisboa) para a reunião de hoje às 08:30 já ter terminado.');
    }
    diaOntem = hoje;
    ontemDe = Time.newInstance(8, 30, 0, 0);
    ontemAte = Time.newInstance(9, 30, 0, 0);
  }

  // The upcoming meeting: a working day later this week (the day after tomorrow, else tomorrow, else the next ones);
  // from Friday on there is none, so it is the first working day of next week.
  Date diaProxima = null;
  for (Integer k : new List<Integer>{ 2, 1, 3, 4 }) {
    Date d = hoje.addDays(k);
    if (diaProxima == null && d <= sexta && Math.mod(umaSegunda.daysBetween(d), 7) <= 4 && !feriados.contains(String.valueOf(100 + d.month()).right(2) + '-' + String.valueOf(100 + d.day()).right(2))) {
      diaProxima = d;
    }
  }
  for (Integer k = 1; k <= 14 && diaProxima == null; k++) {
    Date d = segundaDestaSemana.addDays(7 + k - 1);
    if (Math.mod(umaSegunda.daysBetween(d), 7) <= 4 && !feriados.contains(String.valueOf(100 + d.month()).right(2) + '-' + String.valueOf(100 + d.day()).right(2))) {
      diaProxima = d;
    }
  }
  Date diaTarefa = sexta < hoje ? hoje : sexta;

  // A moment in Lisbon wall-clock time, whatever the running user's own time zone.
  Datetime ontemInicio = Datetime.newInstance(Datetime.newInstanceGmt(diaOntem, ontemDe).getTime() - lisboa.getOffset(Datetime.newInstanceGmt(diaOntem, ontemDe)));
  Datetime ontemFim = Datetime.newInstance(Datetime.newInstanceGmt(diaOntem, ontemAte).getTime() - lisboa.getOffset(Datetime.newInstanceGmt(diaOntem, ontemAte)));
  Datetime proximaInicio = Datetime.newInstance(Datetime.newInstanceGmt(diaProxima, Time.newInstance(10, 30, 0, 0)).getTime() - lisboa.getOffset(Datetime.newInstanceGmt(diaProxima, Time.newInstance(10, 30, 0, 0))));
  Datetime proximaFim = Datetime.newInstance(Datetime.newInstanceGmt(diaProxima, Time.newInstance(11, 30, 0, 0)).getTime() - lisboa.getOffset(Datetime.newInstanceGmt(diaProxima, Time.newInstance(11, 30, 0, 0))));
  List<Event> reunioes = new List<Event>{
    new Event(
      OwnerId = rep.Id,
      Subject = ASSUNTO_REUNIAO_ONTEM,
      StartDateTime = ontemInicio,
      EndDateTime = ontemFim,
      Location = 'Zona Industrial da Taboeira, Lote 14, 3800-055 Aveiro',
      WhatId = silva.Id,
      WhoId = contacto.get('nuno.silva@transportessilva.pt').Id,
      Description = 'Levantamento das necessidades de frota e do plano de manutenção.'
    ),
    new Event(
      OwnerId = rep.Id,
      Subject = ASSUNTO_REUNIAO_PROXIMA,
      StartDateTime = proximaInicio,
      EndDateTime = proximaFim,
      Location = 'Avenida Dom João II, 45, 1990-094 Lisboa',
      WhatId = atlantico.Id,
      WhoId = contacto.get('tiago.nogueira@frotaatlantico.pt').Id,
      Description = 'Apresentação da proposta de renovação da frota.'
    )
  };
  insert reunioes;
  Task tarefa = new Task(
    OwnerId = rep.Id,
    Subject = ASSUNTO_TAREFA,
    ActivityDate = diaTarefa,
    Status = 'Not Started',
    Priority = 'Normal',
    WhatId = cimentos.Id,
    WhoId = contacto.get('marta.lourenco@cimentostejo.pt').Id
  );
  insert tarefa;

  // ---- 6. Summary ---------------------------------------------------------------------------------
  Set<Id> idsEmails = new Map<Id, EmailMessage>(emails).keySet();
  List<Task> tarefasDosEmails = [SELECT Id FROM Task WHERE Id IN (SELECT ActivityId FROM EmailMessage WHERE Id IN :idsEmails)];
  resumo.add('Papéis definidos como "' + PAPEL + '" nos papéis existentes: ' + papeisDefinidos + ' de ' + existentes.size());
  resumo.add('Papéis novos: ' + novos.size() + ' ' + new Map<Id, OpportunityContactRole>(novos).keySet());
  resumo.add('EmailMessage criados: ' + emails.size() + ' ' + idsEmails);
  resumo.add('EmailMessageRelation criadas: ' + ligacoes.size());
  resumo.add('Tarefas criadas pelo Salesforce para os emails: ' + tarefasDosEmails.size());
  resumo.add('Event criados: ' + reunioes.size() + ' ' + new Map<Id, Event>(reunioes).keySet());
  resumo.add('Reunião terminada: ' + ontemInicio.format('EEE dd/MM HH:mm', 'Europe/Lisbon') + '; reunião seguinte: ' + proximaInicio.format('EEE dd/MM HH:mm', 'Europe/Lisbon') + '; tarefa até ' + diaTarefa.format());
  resumo.add('Task criada: ' + tarefa.Id);
  resumo.add('Depois do seed, para o Ricardo: EmailMessage recebidos ' + [SELECT COUNT() FROM EmailMessage WHERE Incoming = TRUE] + ', Event ' + [SELECT COUNT() FROM Event WHERE OwnerId = :rep.Id] + ', Task ' + [SELECT COUNT() FROM Task WHERE OwnerId = :rep.Id OR Id IN :tarefasDosEmails] + ', papéis Decision Maker ' + [SELECT COUNT() FROM OpportunityContactRole WHERE Role = :PAPEL]);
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
