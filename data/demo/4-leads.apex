// 4-leads: builds the OPEN leads: fleet leads (Empresa_B2B, owner = the rep, Company = a real company from empresas.json) and private leads
// (Particular_B2C, owner = the administrator). A private lead with a test drive also gets the calendar event (Subject 'Test Drive'), always in the future.
// No lead is converted and none is a test lead. Every email is <first>.<last>@exemplo.invalid, so no email can reach a real company or person.
// Leads come from the region below (pipeline.json, leads + empresas.json). Run: sf apex run --file data/demo/4-leads.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the result and ROLLS BACK; set it to false to really build.
// Idempotent: a real run stops (PARADO) if an unconverted lead exists (run 0b-limpar-leads-atividades first). Converted leads are never touched.
Boolean SIMULAR = true;
Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
String REP_USER = 'ricardofilipe@lobauto.com';
String ADMIN_USER = 'fabio@lobauto.com';
// <<DADOS leads>>
String DADOS_LEADS = '[{"i":"L-01","k":"f","n":"Cristina Amaral","co":"Bioportugal - Químico Farmacêutica, S.A.","rua":"Rua do Campo Alegre, 1306A/B","cp":"4150-174","ci":"Porto","w":"www.bioportugal.pt","st":"Qualificado","ra":"Warm","s":"Partner Referral","em":"cristina.amaral@exemplo.invalid","m":null,"td":null,"h":null,"x":{"TipoDeFrotaPretendido__c":"Ligeiros","DimensaoDaFrota__c":"22","InteresseComercial__c":"Mercedes-Benz Cars","OperadorActual__c":"Frota própria","PrazoPretendidoMeses__c":"36","PrazoDeDecisao__c":"3 a 6 meses","OrcamentoEstimado__c":"640000","CentroLogistico__c":"Armazém de Gaia"}},{"i":"L-02","k":"f","n":"Rodrigo Pais","co":"Sumol+Compal Marcas, S.A.","rua":"Rua Doutor António João Eusébio, 24","cp":"2790-179","ci":"Oeiras","w":"www.sumolcompal.pt","st":"Working - Contacted","ra":"Hot","s":"Web","em":"rodrigo.pais@exemplo.invalid","m":null,"td":null,"h":null,"x":{"TipoDeFrotaPretendido__c":"Comerciais Ligeiros","DimensaoDaFrota__c":"40","InteresseComercial__c":"Mercedes-Benz Vans","OperadorActual__c":"Renault Pro+","PrazoPretendidoMeses__c":"48","PrazoDeDecisao__c":"1 a 3 meses","OrcamentoEstimado__c":"1350000","CentroLogistico__c":"Centro de Distribuição de Carnaxide"}},{"i":"L-03","k":"f","n":"Joana Brandão","co":"Corticeira Amorim, SGPS, S.A.","rua":"Rua Comendador Américo Ferreira Amorim, 380","cp":"4535-186","ci":"Santa Maria da Feira","w":"www.amorim.com","st":"Open - Not Contacted","ra":"Cold","s":"Phone Inquiry","em":"joana.brandao@exemplo.invalid","m":null,"td":null,"h":null,"x":{"TipoDeFrotaPretendido__c":"Pesados","DimensaoDaFrota__c":"8","InteresseComercial__c":"Mercedes-Benz Trucks","OperadorActual__c":"Scania","PrazoPretendidoMeses__c":"60","PrazoDeDecisao__c":"Mais de 6 meses","OrcamentoEstimado__c":"900000","CentroLogistico__c":"Unidade de Mozelos"}},{"i":"L-04","k":"f","n":"Filipe Cardoso","co":"The Navigator Company, S.A.","rua":"Península da Mitrena, Complexo Industrial de Setúbal","cp":"2910-738","ci":"Setúbal","w":"www.thenavigatorcompany.com","st":"Working - Contacted","ra":"Warm","s":"Partner Referral","em":"filipe.cardoso@exemplo.invalid","m":null,"td":null,"h":null,"x":{"TipoDeFrotaPretendido__c":"Pesados","DimensaoDaFrota__c":"25","InteresseComercial__c":"Mercedes-Benz Trucks","OperadorActual__c":"Volvo Trucks","PrazoPretendidoMeses__c":"60","PrazoDeDecisao__c":"3 a 6 meses","OrcamentoEstimado__c":"3200000","CentroLogistico__c":"Complexo Industrial de Setúbal"}},{"i":"L-05","k":"f","n":"Mafalda Quintela","co":"Sogrape Vinhos, S.A.","rua":"Rua 5 de Outubro, 4527","cp":"4430-809","ci":"Vila Nova de Gaia","w":"www.sogrape.com","st":"Open - Not Contacted","ra":"Warm","s":"Web","em":"mafalda.quintela@exemplo.invalid","m":null,"td":null,"h":null,"x":{"TipoDeFrotaPretendido__c":"Comerciais Ligeiros","DimensaoDaFrota__c":"12","InteresseComercial__c":"Mercedes-Benz Vans","OperadorActual__c":"VW","PrazoPretendidoMeses__c":"48","PrazoDeDecisao__c":"1 a 3 meses","OrcamentoEstimado__c":"480000","CentroLogistico__c":"Adega de Avintes"}},{"i":"L-06","k":"p","n":"Inês Fernandes","co":null,"rua":null,"cp":null,"ci":"Braga","w":null,"st":"Working - Contacted","ra":"Warm","s":"Web","em":"ines.fernandes@exemplo.invalid","m":"VLG-002","td":null,"h":null,"x":{"ModalidadeDeFinanciamento__c":"Crédito","PrazoDeDecisao__c":"1 a 3 meses","OrcamentoEstimado__c":"41500"}},{"i":"L-07","k":"p","n":"Tiago Marques","co":null,"rua":null,"cp":null,"ci":"Guimarães","w":null,"st":"Test Drive Agendado","ra":"Warm","s":"Phone Inquiry","em":"tiago.marques@exemplo.invalid","m":"VLG-009","td":"2","h":"10:00","x":{"ModalidadeDeFinanciamento__c":"Leasing","PrazoDeDecisao__c":"Imediato","OrcamentoEstimado__c":"92000"}},{"i":"L-08","k":"p","n":"Carla Nogueira","co":null,"rua":null,"cp":null,"ci":"Porto","w":null,"st":"Test Drive Agendado","ra":"Hot","s":"Web","em":"carla.nogueira@exemplo.invalid","m":"VLG-003","td":"4","h":"15:00","x":{"ModalidadeDeFinanciamento__c":"Renting","PrazoDeDecisao__c":"1 a 3 meses","OrcamentoEstimado__c":"66500"}},{"i":"L-09","k":"p","n":"Marta Pinheiro","co":null,"rua":null,"cp":null,"ci":"Viana do Castelo","w":null,"st":"Test Drive Agendado","ra":"Hot","s":"Partner Referral","em":"marta.pinheiro@exemplo.invalid","m":"VLG-010","td":"6","h":"11:00","x":{"ModalidadeDeFinanciamento__c":"Pronto pagamento","PrazoDeDecisao__c":"Imediato","OrcamentoEstimado__c":"128000"}},{"i":"L-10","k":"p","n":"Nuno Teixeira","co":null,"rua":null,"cp":null,"ci":"Barcelos","w":null,"st":"Open - Not Contacted","ra":"Cold","s":"Web","em":"nuno.teixeira@exemplo.invalid","m":"VLG-001","td":null,"h":null,"x":{"ModalidadeDeFinanciamento__c":"Crédito","PrazoDeDecisao__c":"Mais de 6 meses","OrcamentoEstimado__c":"45000"}},{"i":"L-11","k":"p","n":"Sara Lopes","co":null,"rua":null,"cp":null,"ci":"Póvoa de Varzim","w":null,"st":"Working - Contacted","ra":"Warm","s":"Other","em":"sara.lopes@exemplo.invalid","m":"VLG-006","td":null,"h":null,"x":{"ModalidadeDeFinanciamento__c":"Pronto pagamento","PrazoDeDecisao__c":"1 a 3 meses","OrcamentoEstimado__c":"172000"}},{"i":"L-12","k":"p","n":"Duarte Almeida","co":null,"rua":null,"cp":null,"ci":"Lisboa","w":null,"st":"Qualificado","ra":"Hot","s":"Phone Inquiry","em":"duarte.almeida@exemplo.invalid","m":"VLG-008","td":null,"h":null,"x":{"ModalidadeDeFinanciamento__c":"Leasing","PrazoDeDecisao__c":"1 a 3 meses","OrcamentoEstimado__c":"55000"}}]';
// <<FIM leads>>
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
  List<Map<String, Object>> rows = new List<Map<String, Object>>();
  for (Object o : (List<Object>) JSON.deserializeUntyped(DADOS_LEADS)) { rows.add((Map<String, Object>) o); }
  if (rows.isEmpty()) { resumo.add('PARADO: não há leads nos dados; nada foi alterado.'); }
  Map<String, User> users = new Map<String, User>();
  for (User u : [SELECT Id, Username FROM User WHERE Username IN :new Set<String>{ REP_USER, ADMIN_USER } AND IsActive = TRUE]) { users.put(u.Username, u); }
  for (String un : new List<String>{ REP_USER, ADMIN_USER }) {
    if (!users.containsKey(un)) { resumo.add('PARADO: falta o utilizador ativo ' + un + '; nada foi alterado.'); }
  }
  Map<String, Schema.RecordTypeInfo> tipos = Schema.SObjectType.Lead.getRecordTypeInfosByDeveloperName();
  Map<String, String> tipoDe = new Map<String, String>{ 'f' => 'Empresa_B2B', 'p' => 'Particular_B2C' };
  for (String t : tipoDe.values()) {
    if (!tipos.containsKey(t) || !tipos.get(t).isActive()) { resumo.add('PARADO: falta o tipo de registo ' + t + ' na lead; nada foi alterado.'); }
  }
  Set<String> codigos = new Set<String>();
  for (Map<String, Object> m : rows) { if (m.get('m') != null) { codigos.add((String) m.get('m')); } }
  Map<String, Product2> modelos = new Map<String, Product2>();
  for (Product2 p : [SELECT Id, Name, ProductCode FROM Product2 WHERE ProductCode IN :codigos]) { modelos.put(p.ProductCode, p); }
  for (String cod : codigos) {
    if (!modelos.containsKey(cod)) { resumo.add('PARADO: o modelo ' + cod + ' não existe; nada foi alterado.'); }
  }
  Integer abertas = [SELECT COUNT() FROM Lead WHERE IsConverted = FALSE];
  if (abertas > 0) {
    String t = 'existem ' + abertas + ' leads por converter (corre antes 0b-limpar-leads-atividades)';
    resumo.add(SIMULAR ? 'AVISO: ' + t + ' (SIMULAR: continua).' : 'PARADO: ' + t + '; nada foi alterado.');
  }
  if (!resumo.isEmpty()) {
    Boolean parar = false;
    for (String r : resumo) { if (r.startsWith('PARADO')) { parar = true; } }
    if (parar) {
      resumo.add('SIMULAR = ' + SIMULAR + ': nada foi alterado.');
      Database.rollback(sp);
      System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
      return;
    }
  }
  System.debug(LoggingLevel.ERROR, 'RESULT-INICIO 4-leads');
  Id repId = users.get(REP_USER).Id;
  Id adminId = users.get(ADMIN_USER).Id;

  // Emails already used by a contact, a person account or a converted lead (unconverted leads go away in step 0b)
  Set<String> usados = new Set<String>();
  for (Contact c : [SELECT Email FROM Contact WHERE Email LIKE '%@exemplo.invalid']) { usados.add(c.Email.toLowerCase()); }
  for (Lead l : [SELECT Email FROM Lead WHERE IsConverted = TRUE AND Email LIKE '%@exemplo.invalid']) { usados.add(l.Email.toLowerCase()); }
  for (Account p : [SELECT PersonEmail FROM Account WHERE IsPersonAccount = TRUE AND PersonEmail LIKE '%@exemplo.invalid']) { usados.add(p.PersonEmail.toLowerCase()); }

  // ---- 1. The leads ------------------------------------------------------------------------------
  passo = 'leads';
  Map<String, Schema.SObjectField> campos = Schema.SObjectType.Lead.fields.getMap();
  Map<String, Lead> leads = new Map<String, Lead>(); // by row id
  Map<String, Date> diaTD = new Map<String, Date>();
  Integer num = 0;
  for (Map<String, Object> m : rows) {
    num++;
    String rid = (String) m.get('i');
    Boolean frota = m.get('k') == 'f';
    String nome = (String) m.get('n');
    String email = (String) m.get('em');
    Integer sufixo = 1;
    while (usados.contains(email.toLowerCase())) { sufixo++; email = ((String) m.get('em')).substringBefore('@') + '.' + sufixo + '@exemplo.invalid'; }
    usados.add(email.toLowerCase());
    Lead l = new Lead(
      RecordTypeId = tipos.get(tipoDe.get((String) m.get('k'))).getRecordTypeId(), OwnerId = frota ? repId : adminId,
      FirstName = nome.substringBefore(' '), LastName = nome.substringAfter(' '), Email = email, MobilePhone = '+351 910 000 0' + String.valueOf(100 + num).right(2),
      Status = (String) m.get('st'), Rating = (String) m.get('ra'), LeadSource = (String) m.get('s'), City = (String) m.get('ci')
    );
    if (frota) { l.Company = (String) m.get('co'); l.Street = (String) m.get('rua'); l.PostalCode = (String) m.get('cp'); l.Website = (String) m.get('w'); }
    else { l.Retoma__c = false; }
    if (m.get('m') != null && !frota) { l.ModeloDeInteresse__c = modelos.get((String) m.get('m')).Id; }
    Map<String, Object> ex = (Map<String, Object>) m.get('x');
    for (String k : ex.keySet()) {
      String v = (String) ex.get(k);
      Schema.DisplayType t = campos.get(k).getDescribe().getType();
      if (t == Schema.DisplayType.DOUBLE || t == Schema.DisplayType.CURRENCY || t == Schema.DisplayType.PERCENT) { l.put(k, Decimal.valueOf(v)); }
      else if (t == Schema.DisplayType.INTEGER) { l.put(k, Integer.valueOf(v)); }
      else if (t == Schema.DisplayType.BOOLEAN) { l.put(k, v == 'true'); }
      else { l.put(k, v); }
    }
    if (m.get('td') != null) { // a test drive: a working day ahead, never in the past
      Date dia = hoje;
      Integer feitos = 0;
      while (feitos < Integer.valueOf((String) m.get('td'))) { dia = dia.addDays(1); if (!naoUteis.contains(dia)) { feitos++; } }
      l.DataTestDrive__c = dia;
      diaTD.put(rid, dia);
    }
    leads.put(rid, l);
  }
  Database.DMLOptions permitir = new Database.DMLOptions();
  permitir.DuplicateRuleHeader.AllowSave = true;
  List<Database.SaveResult> res = Database.insert(leads.values(), permitir);
  for (Integer j = 0; j < res.size(); j++) {
    if (!res[j].isSuccess()) { throw new IllegalArgumentException('lead ' + leads.values()[j].LastName + ' não gravada: ' + res[j].getErrors()[0].getMessage()); }
  }
  resumo.add('LIMITES leads: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');

  // ---- 2. The test-drive events of the private leads (as the screen flow Marcar_Test_Drive does) ---
  passo = 'test drives';
  List<Event> eventos = new List<Event>();
  for (Map<String, Object> m : rows) {
    String rid = (String) m.get('i');
    if (!diaTD.containsKey(rid)) { continue; }
    Time hora = Time.newInstance(Integer.valueOf(((String) m.get('h')).substringBefore(':')), Integer.valueOf(((String) m.get('h')).substringAfter(':')), 0, 0);
    Datetime g = Datetime.newInstanceGmt(diaTD.get(rid), hora);
    Datetime inicio = Datetime.newInstance(g.getTime() - lisboa.getOffset(g));
    eventos.add(new Event(Subject = 'Test Drive', WhoId = leads.get(rid).Id, OwnerId = adminId, StartDateTime = inicio, DurationInMinutes = 60, Location = 'Stand Lobauto',
      Description = 'Modelo: ' + (m.get('m') != null ? modelos.get((String) m.get('m')).Name : '')));
  }
  if (!eventos.isEmpty()) { insert eventos; }
  resumo.add('LIMITES test drives: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');

  // ---- 3. Read back and check ---------------------------------------------------------------------
  passo = 'verificar';
  Set<Id> ids = new Set<Id>();
  for (Lead l : leads.values()) { ids.add(l.Id); }
  Integer nFrota = 0;
  Integer nPart = 0;
  for (Lead l : [SELECT Id, Name, Company, Status, Email, DataTestDrive__c, RecordType.DeveloperName, Owner.Username FROM Lead WHERE Id IN :ids ORDER BY CreatedDate, Id]) {
    if (l.RecordType.DeveloperName == 'Empresa_B2B') { nFrota++; } else { nPart++; }
    if (!l.Email.endsWith('@exemplo.invalid')) { throw new IllegalArgumentException('email fora de @exemplo.invalid: ' + l.Name); }
    if (l.DataTestDrive__c != null && l.DataTestDrive__c <= hoje) { throw new IllegalArgumentException('test drive de hoje ou do passado: ' + l.Name); }
    resumo.add(l.RecordType.DeveloperName + ' · ' + l.Name + (l.Company != null ? ' (' + l.Company + ')' : '') + ' · ' + l.Status + ' · ' + l.Owner.Username + (l.DataTestDrive__c != null ? ' · test drive ' + String.valueOf(l.DataTestDrive__c) : ''));
  }
  Integer nEv = [SELECT COUNT() FROM Event WHERE Subject = 'Test Drive' AND WhoId IN :ids];
  resumo.add('Leads criadas: ' + (nFrota + nPart) + ' (frota ' + nFrota + ', particulares ' + nPart + '); eventos de test drive ' + nEv + '.');
  if (nEv != eventos.size()) { resumo.add('AVISO: esperava ' + eventos.size() + ' eventos de test drive, há ' + nEv + '.'); }
} catch (Exception e) {
  resumo.add('ERRO [' + passo + '] ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + ')');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) { Database.rollback(sp); }
resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
