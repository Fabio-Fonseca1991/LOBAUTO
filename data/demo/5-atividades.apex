// 5-atividades: the rep's activity around the OPEN fleet deals, so three agent answers are not empty: "Que emails tenho por responder?",
// "Como vai a minha semana?" and the decision-maker line of a deal summary. Lobauto demo org only. Generalises agentes-loba/1-dados-exemplo.apex.
//   - 3 incoming client emails to the rep (urgent and important, important, can wait), 2 meetings (one ended, one upcoming), 3 open tasks
//   - the role "Decision Maker" on every open fleet deal of the rep that has none (the contact of the data, else the first contact of the account)
// Run: sf apex run --file data/demo/5-atividades.apex --target-org LobautoOrg   (or: python scripts/repor_dados.py --only 5)
// SIMULAR = true does everything inside a savepoint, prints the summary and ROLLS BACK; set it to false to really write.
// Self-cleaning and idempotent: it first deletes its own earlier output (marker below) and builds it again, so it can be re-run alone on the demo morning.
// Markers: emails -> MessageIdentifier '<loba-demo-N@exemplo.invalid>' (invisible in the product); meetings and tasks -> the exact subjects of the data,
// owned by the rep, on an open deal. Nothing on a closed deal is ever touched. All dates are relative to the run day, in Europe/Lisbon time.
// Under SIMULAR the deals of step 2 do not exist yet: an item then uses an open fleet deal of the rep on the same account (old name), so it is still proved.
Boolean SIMULAR = true;
Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
String REP_USER = 'ricardofilipe@lobauto.com';
String PAPEL = 'Decision Maker';
String ID_PREFIXO = '<loba-demo-';
String ID_SUFIXO = '@exemplo.invalid>';
// <<DADOS atividades>>
String DADOS_ATIVIDADES = '{"emails":[{"n":"1","k":"F-07","de":"Vítor Almeida","h":"3","a":"Prazo de entrega dos 2 pesados de obra","t":"Bom dia,\\n\\nPrecisamos com urgência de confirmação da data de entrega dos dois pesados de obra, até sexta-feira, para fechar o planeamento da obra de dezembro. Podem confirmar-nos o prazo e a matrícula provisória?\\n\\nCumprimentos,\\nVítor Almeida"},{"n":"2","k":"F-07","de":"Marta Lourenço","h":"20","a":"Documento em falta para o contrato","t":"Bom dia,\\n\\nPara concluirmos o processo do contrato, falta-nos a minuta com as condições da manutenção incluída. Quando nos podem enviar?\\n\\nObrigada,\\nMarta Lourenço"},{"n":"3","k":"F-03","de":"Cátia Ribeiro","h":"31","a":"Ficha técnica dos semi-reboques frigoríficos","t":"Olá,\\n\\nQuando puderem, enviem-nos a ficha técnica dos semi-reboques frigoríficos e uma simulação da mensalidade de leasing, para juntarmos ao nosso processo.\\n\\nObrigada,\\nCátia Ribeiro"}],"reunioes":[{"k":"F-01","a":"Reunião de levantamento: frota e manutenção","c":"Nuno Silva","d":"Levantamento das necessidades de frota e do plano de manutenção.","q":"passada","h":"10:00","f":"11:00"},{"k":"F-02","a":"Apresentação da proposta de renovação de frota","c":"Tiago Nogueira","d":"Apresentação da proposta de renovação de frota.","q":"futura","h":"10:30","f":"11:30"}],"tarefas":[{"k":"F-07","a":"Enviar a minuta do contrato de manutenção","c":"Marta Lourenço","r":"sexta"},{"k":"F-06","a":"Preparar resposta ao pedido de desconto adicional","c":"Raquel Fonseca","r":"3"},{"k":"F-09","a":"Confirmar o financiamento com o banco","c":"Miguel Pinto","r":"2"}],"negocios":[{"i":"F-01","n":"TJA - Contrato de frota com manutenção integral - 5 Actros","nif":"503325813","ant":"Transportes Silva & Filhos, Lda.","cta":"TJA - Transportes J. Amaral, S.A.","e":"Qualificação","dm":"Nuno Silva"},{"i":"F-02","n":"Luís Simões - Renovação de frota - 17 tratores Actros","nif":"500289050","ant":"Frota Atlântico Distribuição, S.A.","cta":"Luís Simões - Logística Integrada, S.A.","e":"Proposta de Valor","dm":"Tiago Nogueira"},{"i":"F-03","n":"Cooprofar - Renovação de semirreboques frigoríficos - 5 Atego","nif":"500336512","ant":"Farmácias Reunidas do Porto, Lda.","cta":"Cooprofar - Cooperativa dos Proprietários de Farmácia, C.R.L.","e":"Proposta de Valor","dm":"Bruno Machado"},{"i":"F-04","n":"Cooprofar - Carrinhas de entrega - 3 Vito","nif":"500336512","ant":"Farmácias Reunidas do Porto, Lda.","cta":"Cooprofar - Cooperativa dos Proprietários de Farmácia, C.R.L.","e":"Proposta / Cotação","dm":"Bruno Machado"},{"i":"F-05","n":"Patinter - Viaturas de direção em leasing - 4 Classe C","nif":"500212848","ant":"Beira Transportes Interior, Lda.","cta":"Patinter - Portuguesa de Automóveis Transportadores, S.A.","e":"Proposta / Cotação","dm":"Miguel Pinto"},{"i":"F-06","n":"Rangel - Renovação de frota frigorífica - 13 Atego","nif":"500180008","ant":"Aveiro Express Entregas, Lda.","cta":"Rangel - Distribuição e Logística, S.A.","e":"Proposta / Cotação","dm":"Raquel Fonseca"},{"i":"F-07","n":"Secil - Renovação de 2 pesados de obra","nif":"500243590","ant":"Cimentos do Tejo, S.A.","cta":"Secil - Companhia Geral de Cal e Cimento, S.A.","e":"Negociação","dm":"Vítor Almeida"},{"i":"F-08","n":"Lactogal - Leasing de 3 Atego frigoríficos","nif":"503183997","ant":"Frescos do Minho — Logística Alimentar, Lda.","cta":"Lactogal - Produtos Alimentares, S.A.","e":"CPCV","dm":"Helena Costa"},{"i":"F-09","n":"Patinter - Expansão de frota - 7 Actros","nif":"500212848","ant":"Beira Transportes Interior, Lda.","cta":"Patinter - Portuguesa de Automóveis Transportadores, S.A.","e":"CPCV","dm":"Miguel Pinto"},{"i":"F-10","n":"Delta Cafés - Renovação da frota de distribuição - 5 vans","nif":"501471391","ant":"Delta","cta":"Novadelta - Comércio e Indústria de Cafés, Unipessoal, Lda","e":"CPCV","dm":"Henrique Salgueiro"}]}';
// <<FIM atividades>>
Datetime agora = Datetime.now();
TimeZone lisboa = TimeZone.getTimeZone('Europe/Lisbon');
Date hoje = Date.valueOf(agora.format('yyyy-MM-dd', 'Europe/Lisbon'));
Date segunda0 = Date.newInstance(1900, 1, 1); // a Monday: Math.mod(segunda0.daysBetween(d), 7) = 0 Monday ... 6 Sunday
Set<String> fixos = new Set<String>{ '01-01', '04-25', '05-01', '06-10', '08-15', '10-05', '11-01', '12-01', '12-08', '12-25' };
Set<Date> moveis = new Set<Date>();
for (Integer ano = hoje.year(); ano <= hoje.year() + 1; ano++) {
  Integer a = Math.mod(ano, 19);
  Integer b = Integer.valueOf(Math.floor(ano / 100.0));
  Integer c = Math.mod(ano, 100);
  Integer d = Integer.valueOf(Math.floor(b / 4.0));
  Integer e = Math.mod(b, 4);
  Integer f = Integer.valueOf(Math.floor((b + 8) / 25.0));
  Integer g = Integer.valueOf(Math.floor((b - f + 1) / 3.0));
  Integer h = Math.mod(19 * a + b - d - g + 15, 30);
  Integer i = Integer.valueOf(Math.floor(c / 4.0));
  Integer k = Math.mod(c, 4);
  Integer l = Math.mod(32 + 2 * e + 2 * i - h - k, 7);
  Integer m = Integer.valueOf(Math.floor((a + 11 * h + 22 * l) / 451.0));
  Integer mes = Integer.valueOf(Math.floor((h + l - 7 * m + 114) / 31.0));
  Integer dia = Math.mod(h + l - 7 * m + 114, 31) + 1;
  Date pascoa = Date.newInstance(ano, mes, dia);
  moveis.add(pascoa.addDays(-2)); moveis.add(pascoa); moveis.add(pascoa.addDays(60));
}
Set<Date> naoUteis = new Set<Date>();   // weekend + holidays, from hoje-14 to hoje+200
for (Integer n = -14; n <= 200; n++) {
  Date x = hoje.addDays(n);
  String chave = String.valueOf(100 + x.month()).right(2) + '-' + String.valueOf(100 + x.day()).right(2);
  if (Math.mod(segunda0.daysBetween(x), 7) >= 5 || fixos.contains(chave) || moveis.contains(x)) { naoUteis.add(x); }
}
try {
  // ---- 0. Read and check the prerequisites (nothing is written yet) --------------------------------
  passo = 'ler';
  Map<String, Object> dados = (Map<String, Object>) JSON.deserializeUntyped(DADOS_ATIVIDADES);
  List<Object> negocios = (List<Object>) dados.get('negocios');
  List<Object> emails = (List<Object>) dados.get('emails');
  List<Object> reunioes = (List<Object>) dados.get('reunioes');
  List<Object> tarefas = (List<Object>) dados.get('tarefas');
  List<String> paradas = new List<String>();
  List<String> avisos = new List<String>();
  List<User> reps = [SELECT Id, Name, Email FROM User WHERE Username = :REP_USER AND IsActive = TRUE];
  if (reps.isEmpty()) { paradas.add('falta o utilizador ativo ' + REP_USER); }
  if (negocios == null || negocios.isEmpty() || emails == null || reunioes == null || tarefas == null) { paradas.add('os dados da região estão incompletos'); }
  if (!paradas.isEmpty()) {
    resumo.add('PARADO: ' + String.join(paradas, '; ') + '; nada foi alterado.');
    Database.rollback(sp);
    resumo.add('SIMULAR = ' + SIMULAR + ': nada foi alterado.');
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  User rep = reps[0];
  // The company accounts of the fleet deals: by NIF, else by the new name, else by the old one (supplier and stock accounts never).
  Set<String> nifs = new Set<String>();
  Set<String> nomesConta = new Set<String>();
  for (Object o : negocios) {
    Map<String, Object> n = (Map<String, Object>) o;
    nifs.add((String) n.get('nif')); nomesConta.add((String) n.get('cta')); nomesConta.add((String) n.get('ant'));
  }
  Map<String, Account> contaPorNif = new Map<String, Account>();
  Map<String, Account> contaPorNome = new Map<String, Account>();
  for (Account ac : [
    SELECT Id, Name, NIF__c, BillingStreet, BillingPostalCode, BillingCity FROM Account
    WHERE IsPersonAccount = FALSE AND Type != 'Other' AND (NIF__c IN :nifs OR Name IN :nomesConta)
  ]) {
    if (ac.NIF__c != null) { contaPorNif.put(ac.NIF__c, ac); }
    contaPorNome.put(ac.Name, ac);
  }
  Map<String, Account> contaDe = new Map<String, Account>();   // deal key (F-01) -> account
  for (Object o : negocios) {
    Map<String, Object> n = (Map<String, Object>) o;
    Account ac = contaPorNif.get((String) n.get('nif'));
    if (ac == null) { ac = contaPorNome.get((String) n.get('cta')); }
    if (ac == null) { ac = contaPorNome.get((String) n.get('ant')); }
    if (ac != null) { contaDe.put((String) n.get('i'), ac); }
  }
  // The open fleet deals of the rep: by the new name (step 2 built them), else, under SIMULAR, by the same account (deals still carrying the old names).
  List<Opportunity> negociosRep = [
    SELECT Id, Name, AccountId, StageName FROM Opportunity
    WHERE IsClosed = FALSE AND RecordType.DeveloperName = 'Frota_B2B' AND OwnerId = :rep.Id ORDER BY CreatedDate, Id
  ];
  Map<Id, Opportunity> porId = new Map<Id, Opportunity>(negociosRep);
  Map<String, Opportunity> negocioDe = new Map<String, Opportunity>();   // deal key -> deal
  Map<String, Map<String, Object>> linhaDe = new Map<String, Map<String, Object>>();
  Integer porConta = 0;
  for (Object o : negocios) {
    Map<String, Object> n = (Map<String, Object>) o;
    String ch = (String) n.get('i');
    linhaDe.put(ch, n);
    for (Opportunity op : negociosRep) { if (op.Name == (String) n.get('n')) { negocioDe.put(ch, op); } }
  }
  for (Object o : negocios) {
    Map<String, Object> n = (Map<String, Object>) o;
    String ch = (String) n.get('i');
    Account ac = contaDe.get(ch);
    if (negocioDe.containsKey(ch) || ac == null) { continue; }
    Opportunity escolhido = null;
    for (Opportunity op : negociosRep) {
      if (op.AccountId == ac.Id && (escolhido == null || (op.StageName == (String) n.get('e') && escolhido.StageName != (String) n.get('e')))) { escolhido = op; }
    }
    if (escolhido != null) { negocioDe.put(ch, escolhido); porConta++; }
  }
  // Contacts of those accounts (found by full name; a missing one is created under SIMULAR only).
  Set<Id> idsContas = new Set<Id>();
  for (Account ac : contaDe.values()) { idsContas.add(ac.Id); }
  Map<Id, List<Contact>> contactosDe = new Map<Id, List<Contact>>();
  for (Contact ct : [SELECT Id, Name, Email, AccountId FROM Contact WHERE AccountId IN :idsContas ORDER BY Name, Id]) {
    if (!contactosDe.containsKey(ct.AccountId)) { contactosDe.put(ct.AccountId, new List<Contact>()); }
    contactosDe.get(ct.AccountId).add(ct);
  }
  // Every item (email, meeting, task) names its deal key and a contact: check them all before the first write.
  List<List<Object>> itens = new List<List<Object>>{ emails, reunioes, tarefas };
  List<String> contactosEmFalta = new List<String>();
  Map<String, Contact> contacto = new Map<String, Contact>();   // key + '|' + name -> contact
  Set<String> aCriar = new Set<String>();
  for (List<Object> lista : itens) {
    for (Object o : lista) {
      Map<String, Object> it = (Map<String, Object>) o;
      String ch = (String) it.get('k');
      String quem = (String) (it.containsKey('de') ? it.get('de') : it.get('c'));
      if (!negocioDe.containsKey(ch)) { paradas.add('negócio ' + ch + ' não encontrado (' + (String) it.get('a') + ')'); continue; }
      Account ac = contaDe.get(ch);
      Contact achado = null;
      for (Contact ct : (contactosDe.containsKey(ac.Id) ? contactosDe.get(ac.Id) : new List<Contact>())) { if (ct.Name == quem) { achado = ct; } }
      if (achado != null) { contacto.put(ch + '|' + quem, achado); }
      else { aCriar.add(ch + '|' + quem); }
    }
  }
  for (String s : aCriar) { if (!contacto.containsKey(s)) { contactosEmFalta.add(s); } }
  if (!contactosEmFalta.isEmpty()) {
    if (SIMULAR) { avisos.add('SIMULAR: contactos em falta criados só dentro da transação: ' + String.join(contactosEmFalta, ', ')); }
    else { paradas.add('contacto em falta (corre primeiro o passo 1): ' + String.join(contactosEmFalta, ', ')); }
  }
  if (!paradas.isEmpty()) {
    if (SIMULAR) { for (String p : paradas) { avisos.add('AVISO: ' + p + ' (item ignorado em SIMULAR)'); } }
    else {
      resumo.add('PARADO: ' + String.join(paradas, '; ') + '; nada foi alterado.');
      Database.rollback(sp);
      resumo.add('SIMULAR = false: nada foi alterado.');
      System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
      return;
    }
  }
  System.debug(LoggingLevel.ERROR, 'RESULT-INICIO 5');
  if (porConta > 0) { avisos.add('SIMULAR: ' + porConta + ' negócios ligados pela conta (ainda com os nomes antigos); no real são os do passo 2'); }

  // ---- 1. Remove what an earlier run created --------------------------------------------------------
  passo = 'limpar';
  Set<String> assuntos = new Set<String>();
  for (Object o : reunioes) { assuntos.add((String) ((Map<String, Object>) o).get('a')); }
  for (Object o : tarefas) { assuntos.add((String) ((Map<String, Object>) o).get('a')); }
  Map<Id, Opportunity> todosAbertos = new Map<Id, Opportunity>([SELECT Id FROM Opportunity WHERE IsClosed = FALSE]);
  List<EmailMessage> antigos = [SELECT Id, ActivityId FROM EmailMessage WHERE MessageIdentifier LIKE '<loba-demo-%@exemplo.invalid>'];
  Set<Id> tarefasDeEmails = new Set<Id>();
  for (EmailMessage em : antigos) { if (em.ActivityId != null) { tarefasDeEmails.add(em.ActivityId); } }
  List<Event> reunioesAntigas = new List<Event>();
  for (Event ev : [SELECT Id, WhatId FROM Event WHERE OwnerId = :rep.Id AND Subject IN :assuntos]) { if (todosAbertos.containsKey(ev.WhatId)) { reunioesAntigas.add(ev); } }
  List<Task> tarefasAntigas = new List<Task>();
  for (Task ta : [SELECT Id, WhatId FROM Task WHERE OwnerId = :rep.Id AND Subject IN :assuntos]) { if (todosAbertos.containsKey(ta.WhatId)) { tarefasAntigas.add(ta); } }
  Integer removidos = antigos.size() + reunioesAntigas.size() + tarefasAntigas.size();
  delete antigos;
  delete [SELECT Id FROM Task WHERE Id IN :tarefasDeEmails];
  delete reunioesAntigas;
  delete tarefasAntigas;
  resumo.add('Removidos de uma execução anterior: ' + removidos + ' (emails ' + antigos.size() + ', reuniões ' + reunioesAntigas.size() + ', tarefas ' + tarefasAntigas.size() + ')');
  resumo.add('LIMITES limpar: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');

  // ---- 2. Contacts missing (SIMULAR only) -----------------------------------------------------------
  passo = 'contactos';
  String comAcento = 'áàãâäéèêëíìîïóòõôöúùûüçñ';
  String semAcento = 'aaaaaeeeeiiiiooooouuuucn';
  List<Contact> novosContactos = new List<Contact>();
  List<String> chavesNovas = new List<String>();
  for (String s : contactosEmFalta) {
    String ch = s.substringBefore('|');
    String nome = s.substringAfter('|');
    if (!negocioDe.containsKey(ch)) { continue; }
    String limpo = nome.toLowerCase();
    for (Integer j = 0; j < comAcento.length(); j++) { limpo = limpo.replace(comAcento.substring(j, j + 1), semAcento.substring(j, j + 1)); }
    List<String> partes = limpo.replace('-', '').replace('\'', '').split(' ');
    List<String> nomeSeparado = nome.split(' ');
    novosContactos.add(new Contact(
      AccountId = contaDe.get(ch).Id, FirstName = nomeSeparado[0], LastName = nome.substringAfter(' '),
      Email = partes[0] + '.' + partes[partes.size() - 1] + '@exemplo.invalid'
    ));
    chavesNovas.add(s);
  }
  insert novosContactos;
  for (Integer j = 0; j < novosContactos.size(); j++) {
    contacto.put(chavesNovas[j], [SELECT Id, Name, Email, AccountId FROM Contact WHERE Id = :novosContactos[j].Id]);
  }

  // ---- 3. Incoming emails (three, at different hours of the last two days) -----------------------------
  passo = 'emails';
  List<EmailMessage> novosEmails = new List<EmailMessage>();
  List<Contact> remetentes = new List<Contact>();
  for (Object o : emails) {
    Map<String, Object> it = (Map<String, Object>) o;
    String ch = (String) it.get('k');
    if (!negocioDe.containsKey(ch)) { continue; }
    Contact ct = contacto.get(ch + '|' + (String) it.get('de'));
    novosEmails.add(new EmailMessage(
      Incoming = true, Status = '0', Subject = (String) it.get('a'), TextBody = (String) it.get('t'),
      FromName = ct.Name, FromAddress = ct.Email, ToAddress = rep.Email,
      MessageDate = agora.addHours(-Integer.valueOf((String) it.get('h'))),
      MessageIdentifier = ID_PREFIXO + (String) it.get('n') + ID_SUFIXO, RelatedToId = negocioDe.get(ch).Id
    ));
    remetentes.add(ct);
  }
  insert novosEmails;
  List<EmailMessageRelation> ligacoes = new List<EmailMessageRelation>();
  for (Integer j = 0; j < novosEmails.size(); j++) {
    ligacoes.add(new EmailMessageRelation(EmailMessageId = novosEmails[j].Id, RelationId = remetentes[j].Id, RelationType = 'FromAddress'));
    ligacoes.add(new EmailMessageRelation(EmailMessageId = novosEmails[j].Id, RelationId = rep.Id, RelationType = 'ToAddress'));
  }
  insert ligacoes;
  resumo.add('LIMITES emails: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');

  // ---- 4. Meetings and tasks (Lisbon wall-clock time, whatever the time zone of the running user) ---------
  passo = 'reuniões';
  Date segSemana = hoje.addDays(-Math.mod(segunda0.daysBetween(hoje), 7));   // Monday of this week
  Date sexta = segSemana.addDays(4);
  Integer minutosAgora = Integer.valueOf(agora.format('H', 'Europe/Lisbon')) * 60 + Integer.valueOf(agora.format('m', 'Europe/Lisbon'));
  List<Event> novasReunioes = new List<Event>();
  List<String> quando = new List<String>();
  for (Object o : reunioes) {
    Map<String, Object> it = (Map<String, Object>) o;
    String ch = (String) it.get('k');
    if (!negocioDe.containsKey(ch)) { continue; }
    String hIni = (String) it.get('h');
    String hFim = (String) it.get('f');
    Date dia = null;
    if ((String) it.get('q') == 'passada') {
      // The latest working day before today inside this Monday-Sunday week; none on a Monday: today 08:30-09:30 from 09:45 on, else the previous week.
      for (Integer j = 1; j <= 6 && dia == null; j++) {
        Date x = hoje.addDays(-j);
        if (x >= segSemana && !naoUteis.contains(x)) { dia = x; }
      }
      if (dia == null && !naoUteis.contains(hoje) && minutosAgora >= 585) { dia = hoje; hIni = '08:30'; hFim = '09:30'; }
      if (dia == null) {
        dia = segSemana.addDays(-1);
        while (naoUteis.contains(dia)) { dia = dia.addDays(-1); }
        avisos.add('AVISO: fora da semana corrente: o estado da semana não o mostra; repõe depois das 09:45');
      }
    } else {
      // A working day later this week (day after tomorrow, else tomorrow, ...); from Friday on, the first working day of next week.
      for (Integer j : new List<Integer>{ 2, 1, 3, 4 }) {
        Date x = hoje.addDays(j);
        if (dia == null && x <= sexta && !naoUteis.contains(x)) { dia = x; }
      }
      if (dia == null) {
        dia = segSemana.addDays(7);
        while (naoUteis.contains(dia)) { dia = dia.addDays(1); }
      }
    }
    Datetime g1 = Datetime.newInstanceGmt(dia, Time.newInstance(Integer.valueOf(hIni.substring(0, 2)), Integer.valueOf(hIni.substring(3, 5)), 0, 0));
    Datetime g2 = Datetime.newInstanceGmt(dia, Time.newInstance(Integer.valueOf(hFim.substring(0, 2)), Integer.valueOf(hFim.substring(3, 5)), 0, 0));
    Account ac = contaDe.get(ch);
    novasReunioes.add(new Event(
      OwnerId = rep.Id, Subject = (String) it.get('a'), Description = (String) it.get('d'),
      StartDateTime = Datetime.newInstance(g1.getTime() - lisboa.getOffset(g1)), EndDateTime = Datetime.newInstance(g2.getTime() - lisboa.getOffset(g2)),
      Location = ac.BillingStreet + ', ' + ac.BillingPostalCode + ' ' + ac.BillingCity,
      WhatId = negocioDe.get(ch).Id, WhoId = contacto.get(ch + '|' + (String) it.get('c')).Id
    ));
    quando.add(String.valueOf(dia) + ' ' + hIni);
  }
  insert novasReunioes;
  passo = 'tarefas';
  List<Task> novasTarefas = new List<Task>();
  List<String> vencem = new List<String>();
  for (Object o : tarefas) {
    Map<String, Object> it = (Map<String, Object>) o;
    String ch = (String) it.get('k');
    if (!negocioDe.containsKey(ch)) { continue; }
    Date dia = hoje;
    if ((String) it.get('r') == 'sexta') {
      // This week's Friday (a holiday Friday: the previous working day; on a weekend: today).
      dia = sexta < hoje ? hoje : sexta;
      while (dia > hoje && naoUteis.contains(dia)) { dia = dia.addDays(-1); }
    } else {
      Integer feitos = 0;
      while (feitos < Integer.valueOf((String) it.get('r'))) { dia = dia.addDays(1); if (!naoUteis.contains(dia)) { feitos++; } }
    }
    novasTarefas.add(new Task(
      OwnerId = rep.Id, Subject = (String) it.get('a'), ActivityDate = dia, Status = 'Not Started', Priority = 'Normal',
      WhatId = negocioDe.get(ch).Id, WhoId = contacto.get(ch + '|' + (String) it.get('c')).Id
    ));
    vencem.add(String.valueOf(dia));
  }
  insert novasTarefas;
  resumo.add('LIMITES reuniões e tarefas: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');

  // ---- 5. Decision-maker roles: every open fleet deal of the rep gets one if it has none ----------------
  passo = 'papéis';
  Map<Id, List<OpportunityContactRole>> papeisDe = new Map<Id, List<OpportunityContactRole>>();
  for (OpportunityContactRole r : [SELECT Id, OpportunityId, ContactId, Role, IsPrimary FROM OpportunityContactRole WHERE OpportunityId IN :porId.keySet()]) {
    if (!papeisDe.containsKey(r.OpportunityId)) { papeisDe.put(r.OpportunityId, new List<OpportunityContactRole>()); }
    papeisDe.get(r.OpportunityId).add(r);
  }
  Map<Id, List<Contact>> contactosDoNegocio = new Map<Id, List<Contact>>();
  Set<Id> contasDosNegocios = new Set<Id>();
  for (Opportunity op : negociosRep) { contasDosNegocios.add(op.AccountId); }
  for (Contact ct : [SELECT Id, Name, AccountId FROM Contact WHERE AccountId IN :contasDosNegocios ORDER BY Name, Id]) {
    if (!contactosDoNegocio.containsKey(ct.AccountId)) { contactosDoNegocio.put(ct.AccountId, new List<Contact>()); }
    contactosDoNegocio.get(ct.AccountId).add(ct);
  }
  List<OpportunityContactRole> papeisAtualizar = new List<OpportunityContactRole>();
  List<OpportunityContactRole> papeisNovos = new List<OpportunityContactRole>();
  Integer comPapel = 0;
  for (Opportunity op : negociosRep) {
    List<OpportunityContactRole> tem = papeisDe.containsKey(op.Id) ? papeisDe.get(op.Id) : new List<OpportunityContactRole>();
    Boolean temDecisor = false;
    OpportunityContactRole emBranco = null;
    Boolean temPrincipal = false;
    Set<Id> contactosComPapel = new Set<Id>();
    for (OpportunityContactRole r : tem) {
      if (r.Role == PAPEL) { temDecisor = true; }
      if (String.isBlank(r.Role) && emBranco == null) { emBranco = r; }
      if (r.IsPrimary) { temPrincipal = true; }
      contactosComPapel.add(r.ContactId);
    }
    if (temDecisor) { comPapel++; continue; }
    if (emBranco != null) { emBranco.Role = PAPEL; papeisAtualizar.add(emBranco); continue; }
    // The contact the data names for this deal (by the deal key), else the first contact of the account.
    String nomeDecisor = null;
    for (String ch : negocioDe.keySet()) { if (negocioDe.get(ch).Id == op.Id && nomeDecisor == null) { nomeDecisor = (String) linhaDe.get(ch).get('dm'); } }
    List<Contact> doConta = contactosDoNegocio.containsKey(op.AccountId) ? contactosDoNegocio.get(op.AccountId) : new List<Contact>();
    Contact escolhido = null;
    for (Contact ct : doConta) { if (ct.Name == nomeDecisor) { escolhido = ct; } }
    if (escolhido == null && !doConta.isEmpty()) { escolhido = doConta[0]; }
    if (escolhido == null) { avisos.add('AVISO: o negócio "' + op.Name + '" não tem contactos para o papel ' + PAPEL); continue; }
    if (contactosComPapel.contains(escolhido.Id)) { avisos.add('AVISO: o contacto ' + escolhido.Name + ' já tem outro papel em "' + op.Name + '"; papel não alterado'); continue; }
    papeisNovos.add(new OpportunityContactRole(OpportunityId = op.Id, ContactId = escolhido.Id, Role = PAPEL, IsPrimary = !temPrincipal));
  }
  update papeisAtualizar;
  insert papeisNovos;

  // ---- 6. Summary -----------------------------------------------------------------------------------
  passo = 'resumo';
  Set<Id> idsEmails = new Map<Id, EmailMessage>(novosEmails).keySet();
  Integer tarefasDosEmails = [SELECT COUNT() FROM Task WHERE Id IN (SELECT ActivityId FROM EmailMessage WHERE Id IN :idsEmails)];
  resumo.add('Emails criados: ' + novosEmails.size() + ' (relações ' + ligacoes.size() + ', tarefas criadas pelo Salesforce ' + tarefasDosEmails + ')');
  resumo.add('Reuniões criadas: ' + novasReunioes.size() + ' em ' + String.join(quando, ' e '));
  resumo.add('Tarefas criadas: ' + novasTarefas.size() + ' com data ' + String.join(vencem, ', '));
  resumo.add('Papéis ' + PAPEL + ': já tinham ' + comPapel + ', em branco preenchidos ' + papeisAtualizar.size() + ', novos ' + papeisNovos.size() + ' de ' + negociosRep.size() + ' negócios abertos de frota');
  resumo.addAll(avisos);
  resumo.add('LIMITES fim: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');
} catch (Exception e) {
  resumo.add('ERRO [' + passo + '] ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + ')');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) { Database.rollback(sp); }
resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
