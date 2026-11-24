// Lobauto demo org only: removes exactly what 1-dados-exemplo.apex created, and nothing else.
//   - the 3 emails (MessageIdentifier '<loba-demo-N@exemplo.invalid>') and the tasks Salesforce created for them
//   - the 2 meetings and the task (exact subjects, owned by Ricardo Fonseca)
//   - the 2 contact roles the seed added (Decision Maker, those two deal/contact pairs)
//   - resets to blank the Role the seed set on the 3 existing contact roles (only where it is still "Decision Maker")
// Run:  sf apex run --file data/agentes-loba/0-limpar.apex --target-org LobautoOrg
// SIMULAR = true does it inside a savepoint and rolls back; set it to false to really clean.
Boolean SIMULAR = true;

String PAPEL = 'Decision Maker';
Set<Id> ROLES_EXISTENTES = new Set<Id>{
  '00KgK00002R7jXhUAJ',
  '00KgK00002RqYEjUAN',
  '00KgK00002SEFIHUA5'
};
String ASSUNTO_REUNIAO_ONTEM = 'Reunião de levantamento: frota e manutenção';
String ASSUNTO_REUNIAO_PROXIMA = 'Apresentação da proposta de renovação de frota';
String ASSUNTO_TAREFA = 'Enviar a minuta do contrato de manutenção';
List<List<String>> ROLES_NOVAS = new List<List<String>>{
  new List<String>{ 'Cimentos do Tejo - Renova%', 'vitor.almeida@cimentostejo.pt' },
  new List<String>{ 'Farmacias Reunidas do Porto - Renovacao%', 'bruno.machado@farmaciasreunidas.pt' }
};

Savepoint sp = Database.setSavepoint();
List<User> reps = [SELECT Id FROM User WHERE Name = 'Ricardo Fonseca' AND IsActive = TRUE LIMIT 1];
Id repId = reps.isEmpty() ? null : reps[0].Id;
List<EmailMessage> emails = [
  SELECT Id, ActivityId
  FROM EmailMessage
  WHERE MessageIdentifier LIKE '<loba-demo-%@exemplo.invalid>'
];
Set<Id> tarefasDeEmails = new Set<Id>();
for (EmailMessage m : emails) {
  if (m.ActivityId != null) {
    tarefasDeEmails.add(m.ActivityId);
  }
}
List<Event> reunioes = [
  SELECT Id
  FROM Event
  WHERE OwnerId = :repId AND Subject IN :new List<String>{ ASSUNTO_REUNIAO_ONTEM, ASSUNTO_REUNIAO_PROXIMA }
];
List<Task> tarefas = [SELECT Id FROM Task WHERE OwnerId = :repId AND Subject = :ASSUNTO_TAREFA];
List<OpportunityContactRole> novos = new List<OpportunityContactRole>();
for (List<String> par : ROLES_NOVAS) {
  novos.addAll(
    [
      SELECT Id
      FROM OpportunityContactRole
      WHERE Opportunity.Name LIKE :par[0] AND Opportunity.OwnerId = :repId AND Contact.Email = :par[1] AND Role = :PAPEL
    ]
  );
}
List<OpportunityContactRole> repor = [SELECT Id, Role FROM OpportunityContactRole WHERE Id IN :ROLES_EXISTENTES AND Role = :PAPEL];
for (OpportunityContactRole r : repor) {
  r.Role = null;
}
List<Task> tarefasEmails = [SELECT Id FROM Task WHERE Id IN :tarefasDeEmails];
delete emails;
delete [SELECT Id FROM Task WHERE Id IN :tarefasDeEmails];
delete reunioes;
delete tarefas;
delete novos;
update repor;
if (SIMULAR) {
  Database.rollback(sp);
}
System.debug(
  LoggingLevel.ERROR,
  'RESULT ' +
    (SIMULAR ? '(SIMULAR, anulado) ' : '') +
    'emails ' + emails.size() +
    ', tarefas de emails ' + tarefasEmails.size() +
    ', reuniões ' + reunioes.size() +
    ', tarefa ' + tarefas.size() +
    ', papéis novos ' + novos.size() +
    ', papéis repostos ' + repor.size()
);
