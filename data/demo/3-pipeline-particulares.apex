// 3-pipeline-particulares: builds the OPEN private pipeline (Venda_B2C): person account, price book Stand Viaturas, a car on the line
// of the deals that reach Negociação, the plan line and the CPCV of P-06, test drives (flow creates the calendar event). Owner = the administrator.
// Cars are picked here by rule: Novo, Em Stock, in the stock account, not on an open deal's line, oldest manufacture date first.
// ONE file, run once per slice: the letter in line 2 (the runner replaces it). Run: sf apex run --file data/demo/3-pipeline-particulares.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the result and ROLLS BACK; set it to false to really build.
// Idempotent: a real run stops (PARADO) if an open deal with the same name exists (run step 0 first). Only creates records (and fills a blank NIF/address on the CPCV buyer).
Boolean SIMULAR = true;
String FATIA = 'a';
Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
String ADMIN_USER = 'fabio@lobauto.com';
// <<DADOS particulares>>
String DADOS_PARTICULARES = '[{"i":"P-01","f":"a","c":"Rui Carvalho","m":"VLG-010","e":"Qualificação","cl":"30","t":"New Customer","s":"Partner Referral","v":"false","pl":null,"td":"3","z":null,"ac":null},{"i":"P-02","f":"a","c":"Rui Carvalho","m":"VLG-005","e":"Prospeção","cl":"60","t":"Existing Customer - Replacement","s":"Purchased List","v":"false","pl":null,"td":null,"z":null,"ac":null},{"i":"P-03","f":"a","c":"Maria Santos","m":"VLG-002","e":"Negociação","cl":"14","t":"Existing Customer - Upgrade","s":"Phone Inquiry","v":"true","pl":null,"td":null,"z":null,"ac":null},{"i":"P-04","f":"a","c":"João Ferreira","m":"VLG-002","e":"Negociação","cl":"45","t":"New Customer","s":"Web","v":"true","pl":null,"td":null,"z":null,"ac":null},{"i":"P-05","f":"a","c":"João Ferreira","m":"VLG-003","e":"Qualificação","cl":"25","t":"New Customer","s":"Other","v":"false","pl":null,"td":"5","z":null,"ac":null},{"i":"P-06","f":"b","c":"Ana Rodrigues","m":"VLG-007","e":"CPCV","cl":"20","t":null,"s":"Partner Referral","v":"true","pl":"PLN-036","td":null,"z":{"d":"20","s":"5000","mf":"Pronto pagamento"},"ac":{"nif":"237237237","rua":"Rua do Sesmo, 7","cp":"2400-196","cid":"Leiria"}},{"i":"P-07","f":"b","c":"Pedro Oliveira","m":"VLG-006","e":"Prospeção","cl":"75","t":"New Customer","s":"Purchased List","v":"false","pl":null,"td":null,"z":null,"ac":null},{"i":"P-08","f":"b","c":"Sofia Martins","m":"VLG-008","e":"Qualificação","cl":"40","t":"New Customer","s":"Other","v":"false","pl":null,"td":"7","z":null,"ac":null},{"i":"P-09","f":"b","c":"Sofia Martins","m":"VLG-004","e":"Prospeção","cl":"70","t":"Existing Customer - Replacement","s":"Purchased List","v":"false","pl":null,"td":null,"z":null,"ac":null},{"i":"P-10","f":"b","c":"Hugo Barbosa","m":"VLG-009","e":"Qualificação","cl":"35","t":"Existing Customer - Upgrade","s":"Partner Referral","v":"false","pl":null,"td":null,"z":null,"ac":null}]';
// <<FIM particulares>>
Datetime agora = Datetime.now();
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
  List<Map<String, Object>> rows = new List<Map<String, Object>>(); // the deals of this slice
  for (Object o : (List<Object>) JSON.deserializeUntyped(DADOS_PARTICULARES)) {
    Map<String, Object> m = (Map<String, Object>) o;
    if ((String) m.get('f') == FATIA) { rows.add(m); }
  }
  if (rows.isEmpty()) { resumo.add('PARADO: a fatia ' + FATIA + ' não tem negócios nos dados; nada foi alterado.'); }
  List<User> admins = [SELECT Id FROM User WHERE Username = :ADMIN_USER AND IsActive = TRUE];
  if (admins.isEmpty()) { resumo.add('PARADO: falta o utilizador ativo ' + ADMIN_USER + '; nada foi alterado.'); }
  Schema.RecordTypeInfo rti = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Venda_B2C');
  if (rti == null) { resumo.add('PARADO: falta o tipo de registo Venda_B2C; nada foi alterado.'); }
  List<Pricebook2> livros = [SELECT Id FROM Pricebook2 WHERE Name = 'Stand Viaturas' AND IsActive = TRUE];
  if (livros.isEmpty()) { resumo.add('PARADO: falta o price book ativo Stand Viaturas; nada foi alterado.'); }
  List<Account> stocks = [SELECT Id FROM Account WHERE Type = 'Other' AND Name LIKE 'Lobauto%Stock'];
  if (stocks.size() != 1) { resumo.add('PARADO: a conta de stock tem de ser uma só (encontrei ' + stocks.size() + '); nada foi alterado.'); }
  if (!resumo.isEmpty()) {
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  Id adminId = admins[0].Id;

  // Catalogue prices (never typed): the models and the plan lines of the slice, in the Stand book
  Set<String> codigos = new Set<String>();
  Set<String> nomesCompr = new Set<String>();
  Map<String, Decimal> precisa = new Map<String, Decimal>(); // cars needed per model code
  for (Map<String, Object> m : rows) {
    codigos.add((String) m.get('m'));
    if (m.get('pl') != null) { codigos.add((String) m.get('pl')); }
    nomesCompr.add((String) m.get('c'));
    if (m.get('v') == 'true') { precisa.put((String) m.get('m'), (precisa.containsKey((String) m.get('m')) ? precisa.get((String) m.get('m')) : 0) + 1); }
  }
  Map<String, PricebookEntry> entradas = new Map<String, PricebookEntry>();
  for (PricebookEntry pe : [SELECT Id, UnitPrice, Product2Id, Product2.ProductCode, Product2.Name FROM PricebookEntry WHERE Pricebook2Id = :livros[0].Id AND IsActive = TRUE AND Product2.ProductCode IN :codigos]) {
    entradas.put(pe.Product2.ProductCode, pe);
  }
  for (String cod : codigos) {
    if (!entradas.containsKey(cod)) { resumo.add('PARADO: o produto ' + cod + ' não tem preço ativo no price book Stand Viaturas; nada foi alterado.'); }
  }
  // Buyers: person accounts, found by name, exactly one each
  Map<String, Account> contas = new Map<String, Account>();
  Map<String, Integer> quantas = new Map<String, Integer>();
  for (Account a : [SELECT Id, Name, NIF__c, PersonMailingStreet, PersonMailingCity, PersonMailingPostalCode FROM Account WHERE IsPersonAccount = TRUE AND Name IN :nomesCompr]) {
    contas.put(a.Name, a);
    quantas.put(a.Name, (quantas.containsKey(a.Name) ? quantas.get(a.Name) : 0) + 1);
  }
  for (String nc : nomesCompr) {
    if (!quantas.containsKey(nc) || quantas.get(nc) != 1) { resumo.add('PARADO: o comprador ' + nc + ' tem de ter uma só conta de pessoa (encontrei ' + (quantas.containsKey(nc) ? quantas.get(nc) : 0) + '); nada foi alterado.'); }
  }
  for (Map<String, Object> m : rows) {
    Account ac = contas.get((String) m.get('c'));
    if (m.get('z') != null && ac != null && (ac.NIF__c == null || ac.PersonMailingStreet == null || ac.PersonMailingCity == null) && m.get('ac') == null) {
      resumo.add('PARADO: o comprador ' + m.get('c') + ' não tem NIF e morada para o CPCV e os dados não os trazem; nada foi alterado.');
    }
  }
  // Deal names and the check that the slice does not exist yet (open deals only: closed history may share a name)
  Set<String> nomesNeg = new Set<String>();
  for (Map<String, Object> m : rows) {
    if (entradas.containsKey((String) m.get('m'))) { nomesNeg.add((String) m.get('c') + ' - ' + entradas.get((String) m.get('m')).Product2.Name); }
  }
  List<String> jaExistem = new List<String>();
  for (Opportunity o : [SELECT Name FROM Opportunity WHERE Name IN :nomesNeg AND IsClosed = FALSE]) { jaExistem.add(o.Name); }
  if (!jaExistem.isEmpty()) {
    String t = 'já existem negócios abertos desta fatia: ' + String.join(jaExistem, '; ');
    resumo.add(SIMULAR ? 'AVISO: ' + t + ' (SIMULAR: continua, os antigos saem no passo 0).' : 'PARADO: ' + t + '; nada foi alterado.');
  }
  // Cars: new, in stock, in the stock account, not on an open deal's line, oldest manufacture first
  Map<String, List<Asset>> carros = new Map<String, List<Asset>>();
  if (!precisa.isEmpty()) {
    for (Asset s : [SELECT Id, Name, Product2.ProductCode FROM Asset WHERE Product2.ProductCode IN :precisa.keySet() AND EstadoDeStock__c = 'Em Stock' AND Condicao__c = 'Novo' AND AccountId = :stocks[0].Id
        AND Id NOT IN (SELECT Viatura__c FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL)
        ORDER BY DataDeFabrico__c ASC NULLS LAST, CreatedDate ASC]) {
      String cod = s.Product2.ProductCode;
      if (!carros.containsKey(cod)) { carros.put(cod, new List<Asset>()); }
      carros.get(cod).add(s);
    }
  }
  Boolean semStock = false;
  for (String cod : precisa.keySet()) {
    Integer lv = carros.containsKey(cod) ? carros.get(cod).size() : 0;
    if (lv < precisa.get(cod)) {
      semStock = true;
      resumo.add((SIMULAR ? 'AVISO: ' : 'PARADO: ') + 'stock insuficiente para ' + cod + ' (' + lv + ' livres, ' + precisa.get(cod) + ' precisos)' + (SIMULAR ? ' (SIMULAR: reservas antigas seguram os carros).' : '; passo 0 por fazer?; nada foi alterado.'));
    }
  }
  Boolean parar = false;
  for (String r : resumo) { if (r.startsWith('PARADO')) { parar = true; } }
  if (parar || semStock) {
    resumo.add(parar ? 'SIMULAR = ' + SIMULAR + ': nada foi alterado.' : 'SIMULAR = true: tudo anulado (rollback).');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  System.debug(LoggingLevel.ERROR, 'RESULT-INICIO 3-pipeline-particulares ' + FATIA);
  resumo.add('Fatia ' + FATIA + ': ' + rows.size() + ' negócio(s).');

  // The deals, built up front (the car of each car line is the next free one of its model)
  Map<String, Opportunity> negocios = new Map<String, Opportunity>(); // by row id
  Map<String, Asset> viatura = new Map<String, Asset>();
  Map<String, Integer> usados = new Map<String, Integer>();
  for (Map<String, Object> m : rows) {
    String rid = (String) m.get('i');
    String cod = (String) m.get('m');
    PricebookEntry pe = entradas.get(cod);
    Boolean comCarro = m.get('v') == 'true';
    if (comCarro) {
      Integer u = usados.containsKey(cod) ? usados.get(cod) : 0;
      viatura.put(rid, carros.get(cod)[u]);
      usados.put(cod, u + 1);
    }
    Date fecho = hoje.addDays(Integer.valueOf((String) m.get('cl')));
    while (naoUteis.contains(fecho)) { fecho = fecho.addDays(1); }
    Opportunity op = new Opportunity(
      Name = (String) m.get('c') + ' - ' + pe.Product2.Name, AccountId = contas.get((String) m.get('c')).Id, RecordTypeId = rti.getRecordTypeId(), Pricebook2Id = livros[0].Id, OwnerId = adminId,
      StageName = comCarro ? 'Qualificação' : (String) m.get('e'), CloseDate = fecho, Type = (String) m.get('t'), LeadSource = (String) m.get('s'), ModeloDeInteresse__c = pe.Product2Id
    );
    if (!comCarro) { op.Amount = pe.UnitPrice; } // a deal with a line never gets an Amount: the line sets it
    if (m.get('td') != null) {
      Date dia = hoje;
      Integer feitos = 0;
      while (feitos < Integer.valueOf((String) m.get('td'))) { dia = dia.addDays(1); if (!naoUteis.contains(dia)) { feitos++; } }
      op.DataTestDrive__c = dia;
    }
    negocios.put(rid, op);
  }

  for (Integer st = 1; st <= 6; st++) {
    passo = 'S' + st;
    if (st >= 3 && (Limits.getQueries() > 75 || Limits.getCpuTime() > 6000)) { throw new IllegalArgumentException('limite perto do fim, divide a fatia'); }
    if (st == 1) { // S1 NIF and address of a CPCV buyer, only what is blank
      List<Account> completar = new List<Account>();
      for (Map<String, Object> m : rows) {
        Account a = contas.get((String) m.get('c'));
        Map<String, Object> d = (Map<String, Object>) m.get('ac');
        if (m.get('z') == null || d == null) { continue; }
        if (a.NIF__c == null || a.PersonMailingStreet == null || a.PersonMailingCity == null) {
          completar.add(new Account(Id = a.Id, NIF__c = a.NIF__c == null ? (String) d.get('nif') : a.NIF__c,
            PersonMailingStreet = a.PersonMailingStreet == null ? (String) d.get('rua') : a.PersonMailingStreet,
            PersonMailingPostalCode = a.PersonMailingPostalCode == null ? (String) d.get('cp') : a.PersonMailingPostalCode,
            PersonMailingCity = a.PersonMailingCity == null ? (String) d.get('cid') : a.PersonMailingCity));
        }
      }
      if (!completar.isEmpty()) { update completar; }
      resumo.add('Contas completadas: ' + completar.size() + '.');
    }
    if (st == 2) { // S2 the deals, at their first stage (a test-drive date makes the flow create the calendar event)
      for (Database.SaveResult sr : Database.insert(negocios.values(), false)) { if (!sr.isSuccess()) { throw new IllegalArgumentException('negócio não gravado: ' + sr.getErrors()[0].getMessage()); } }
    }
    if (st == 3) { // S3 the lines: the car, and the plan (needs a new car on the deal)
      List<OpportunityLineItem> linhas = new List<OpportunityLineItem>();
      for (Map<String, Object> m : rows) {
        String rid = (String) m.get('i');
        if (!viatura.containsKey(rid)) { continue; }
        PricebookEntry pe = entradas.get((String) m.get('m'));
        linhas.add(new OpportunityLineItem(OpportunityId = negocios.get(rid).Id, PricebookEntryId = pe.Id, Quantity = 1, UnitPrice = pe.UnitPrice, Viatura__c = viatura.get(rid).Id));
        if (m.get('pl') != null) {
          PricebookEntry pp = entradas.get((String) m.get('pl'));
          linhas.add(new OpportunityLineItem(OpportunityId = negocios.get(rid).Id, PricebookEntryId = pp.Id, Quantity = 1, UnitPrice = pp.UnitPrice));
        }
      }
      for (Database.SaveResult sr : Database.insert(linhas, false)) { if (!sr.isSuccess()) { throw new IllegalArgumentException('linha não gravada: ' + sr.getErrors()[0].getMessage()); } }
    }
    if (st == 4) { // S4 Negociação: the flow reserves the cars
      List<Opportunity> negociar = new List<Opportunity>();
      for (Map<String, Object> m : rows) {
        if (m.get('v') == 'true') { negociar.add(new Opportunity(Id = negocios.get((String) m.get('i')).Id, StageName = 'Negociação')); }
      }
      if (!negociar.isEmpty()) {
        for (Database.SaveResult sr : Database.update(negociar, false)) { if (!sr.isSuccess()) { throw new IllegalArgumentException('Negociação recusada: ' + sr.getErrors()[0].getMessage()); } }
      }
    }
    if (st == 5) { // S5 CPCV (DataCPCV__c stays blank: the flow stamps today and queues the PDF)
      List<Opportunity> finais = new List<Opportunity>();
      for (Map<String, Object> m : rows) {
        Map<String, Object> z = (Map<String, Object>) m.get('z');
        if (z == null) { continue; }
        Date entrega = hoje.addDays(Integer.valueOf((String) z.get('d')));
        while (naoUteis.contains(entrega)) { entrega = entrega.addDays(1); }
        finais.add(new Opportunity(Id = negocios.get((String) m.get('i')).Id, StageName = 'CPCV', DataPrevistaDeEntrega__c = entrega,
          ValorDoSinal__c = Decimal.valueOf((String) z.get('s')), ModalidadeDeFinanciamento__c = (String) z.get('mf')));
      }
      if (!finais.isEmpty()) {
        for (Database.SaveResult sr : Database.update(finais, false)) { if (!sr.isSuccess()) { throw new IllegalArgumentException('CPCV recusado: ' + sr.getErrors()[0].getMessage()); } }
      }
    }
    if (st == 6) { // S6 read back and check against the target
      Set<Id> opIds = new Set<Id>();
      for (Opportunity o : negocios.values()) { opIds.add(o.Id); }
      Map<Id, Opportunity> lidos = new Map<Id, Opportunity>([SELECT Id, StageName, Amount, DataCPCV__c, DataTestDrive__c FROM Opportunity WHERE Id IN :opIds]);
      Map<Id, String> estadoCarro = new Map<Id, String>();
      Map<Id, Integer> nLinhas = new Map<Id, Integer>();
      for (OpportunityLineItem li : [SELECT OpportunityId, Viatura__c, Viatura__r.EstadoDeStock__c FROM OpportunityLineItem WHERE OpportunityId IN :opIds]) {
        nLinhas.put(li.OpportunityId, (nLinhas.containsKey(li.OpportunityId) ? nLinhas.get(li.OpportunityId) : 0) + 1);
        if (li.Viatura__c != null) { estadoCarro.put(li.OpportunityId, li.Viatura__r.EstadoDeStock__c); }
      }
      Map<Id, Integer> nEventos = new Map<Id, Integer>();
      for (Event ev : [SELECT WhatId FROM Event WHERE Subject = 'Test Drive' AND WhatId IN :opIds]) {
        nEventos.put(ev.WhatId, (nEventos.containsKey(ev.WhatId) ? nEventos.get(ev.WhatId) : 0) + 1);
      }
      for (Map<String, Object> m : rows) {
        Opportunity o = lidos.get(negocios.get((String) m.get('i')).Id);
        String carro = estadoCarro.containsKey(o.Id) ? estadoCarro.get(o.Id) : '-';
        Integer ev = nEventos.containsKey(o.Id) ? nEventos.get(o.Id) : 0;
        resumo.add(m.get('i') + ' · ' + m.get('c') + ' · ' + o.StageName + ' · ' + o.Amount + ' € · carro ' + carro + ' · linhas ' + (nLinhas.containsKey(o.Id) ? nLinhas.get(o.Id) : 0)
          + ' · test drive ' + (o.DataTestDrive__c == null ? '-' : String.valueOf(o.DataTestDrive__c) + ' (' + ev + ' evento)') + (o.DataCPCV__c != null ? ' · CPCV ' + String.valueOf(o.DataCPCV__c) : ''));
        if (o.StageName != (String) m.get('e')) { throw new IllegalArgumentException('o negócio ' + m.get('i') + ' ficou em ' + o.StageName + ', devia estar em ' + m.get('e')); }
        if (m.get('v') == 'true' && carro != 'Reservado') { throw new IllegalArgumentException('o carro de ' + m.get('i') + ' está ' + carro + ', devia estar Reservado'); }
        if (m.get('td') != null && ev == 0) { resumo.add('AVISO: ' + m.get('i') + ' sem evento de test drive.'); }
        if (m.get('z') != null && o.DataCPCV__c != hoje) { resumo.add('AVISO: ' + m.get('i') + ' sem data de CPCV de hoje.'); }
      }
    }
    resumo.add('LIMITES ' + passo + ': SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime() + '/10000 filas ' + Limits.getQueueableJobs() + '/50');
  }
} catch (Exception e) {
  resumo.add('ERRO [' + passo + '] ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + ')');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) { Database.rollback(sp); }
resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
