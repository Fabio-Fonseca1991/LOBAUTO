// 2-pipeline-frota: builds the OPEN fleet pipeline (Frota_B2B) through the real steps: deal, decision-maker role, quote + lines,
// approval (submitted as the rep, approved by the admin), Presented, Negociação, Accepted, CPCV. Cars are never chosen here:
// the platform picks them at Accepted. Deals, quotes and lines come from the region below (pipeline.json, frota).
// ONE file, run once per slice: the letter in line 2 (the runner replaces it). Run: sf apex run --file data/demo/2-pipeline-frota.apex --target-org LobautoOrg
// SIMULAR = true does everything inside a savepoint, prints the result and ROLLS BACK; set it to false to really build.
// Idempotent: a real run stops (PARADO) if a deal of the slice exists (run step 0 first). Only creates records (a Contact if the decision-maker is missing).
Boolean SIMULAR = true;
String FATIA = 'a';
Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
String REP_USER = 'ricardofilipe@lobauto.com';
String ADMIN_USER = 'fabio@lobauto.com';
// <<DADOS frota>>
String DADOS_FROTA = '[{"i":"F-01","f":"a","n":"TJA - Contrato de frota com manutenção integral - 5 Actros","nif":"503325813","ant":"Transportes Silva & Filhos, Lda.","cta":"TJA - Transportes J. Amaral, S.A.","e":"Qualificação","c":"16","a":"392500","t":"Existing Customer - Replacement","s":"Partner Referral","x":{"TipoDeFrotaPretendido__c":"Pesados"},"dm":"Nuno Silva","cg":"Diretor de Frota","dme":"nuno.silva@exemplo.invalid","q":null,"z":null},{"i":"F-02","f":"a","n":"Luís Simões - Renovação de frota - 17 tratores Actros","nif":"500289050","ant":"Frota Atlântico Distribuição, S.A.","cta":"Luís Simões - Logística Integrada, S.A.","e":"Proposta de Valor","c":"24","a":"1180900","t":"Existing Customer - Upgrade","s":"Purchased List","x":{"TipoDeFrotaPretendido__c":"Pesados","DimensaoDaFrota__c":"17"},"dm":"Tiago Nogueira","cg":"Diretor de Operações","dme":"tiago.nogueira@exemplo.invalid","q":null,"z":null},{"i":"F-03","f":"a","n":"Cooprofar - Renovação de semirreboques frigoríficos - 5 Atego","nif":"500336512","ant":"Farmácias Reunidas do Porto, Lda.","cta":"Cooprofar - Cooperativa dos Proprietários de Farmácia, C.R.L.","e":"Proposta de Valor","c":"24","a":"161700","t":"Existing Customer - Upgrade","s":"Other","x":{"TipoDeFrotaPretendido__c":"Pesados"},"dm":"Bruno Machado","cg":"Diretor de Distribuição","dme":"bruno.machado@exemplo.invalid","q":null,"z":null},{"i":"F-04","f":"a","n":"Cooprofar - Carrinhas de entrega - 3 Vito","nif":"500336512","ant":"Farmácias Reunidas do Porto, Lda.","cta":"Cooprofar - Cooperativa dos Proprietários de Farmácia, C.R.L.","e":"Proposta / Cotação","c":"14","a":null,"t":"New Customer","s":"Partner Referral","x":{},"dm":"Bruno Machado","cg":"Diretor de Distribuição","dme":"bruno.machado@exemplo.invalid","q":{"v":"direto","m":"Pronto pagamento","x":{},"l":[["VCL-004","3","3"]],"ac":"false"},"z":null},{"i":"F-05","f":"a","n":"Patinter - Viaturas de direção em leasing - 4 Classe C","nif":"500212848","ant":"Beira Transportes Interior, Lda.","cta":"Patinter - Portuguesa de Automóveis Transportadores, S.A.","e":"Proposta / Cotação","c":"19","a":null,"t":"New Customer","s":"Partner Referral","x":{},"dm":"Miguel Pinto","cg":"Diretor de Frota","dme":"miguel.pinto@exemplo.invalid","q":{"v":"aprovacao","m":"Leasing","x":{"PrazoMeses__c":"48","PercentagemResidual__c":"35"},"l":[["VLG-003","4","4"]],"ac":"false"},"z":null},{"i":"F-06","f":"a","n":"Rangel - Renovação de frota frigorífica - 13 Atego","nif":"500180008","ant":"Aveiro Express Entregas, Lda.","cta":"Rangel - Distribuição e Logística, S.A.","e":"Proposta / Cotação","c":"45","a":null,"t":"Existing Customer - Replacement","s":"Web","x":{"TipoDeFrotaPretendido__c":"Pesados","DimensaoDaFrota__c":"13","FimDoContratoActual__c":"d+120","CustoAnualDaFrotaActual__c":"150000","PrazoContratoMeses__c":"48"},"dm":"Raquel Fonseca","cg":"Coordenadora de Frota","dme":"raquel.fonseca@exemplo.invalid","q":{"v":"pendente","m":"Pronto pagamento","x":{},"l":[["VCP-003","13","7"]],"ac":"false"},"z":null},{"i":"F-07","f":"b","n":"Secil - Renovação de 2 pesados de obra","nif":"500243590","ant":"Cimentos do Tejo, S.A.","cta":"Secil - Companhia Geral de Cal e Cimento, S.A.","e":"Negociação","c":"10","a":null,"t":"Existing Customer - Replacement","s":"Partner Referral","x":{},"dm":"Vítor Almeida","cg":"Diretor de Transportes","dme":"vitor.almeida@exemplo.invalid","q":{"v":"direto","m":"Crédito","x":{"AprovacaoDoBancoRecebida__c":"true"},"l":[["VCP-010","1","2"],["VCP-008","1","2"]],"ac":"true"},"z":{"s":"25000","d":"25"}},{"i":"F-08","f":"c","n":"Lactogal - Leasing de 3 Atego frigoríficos","nif":"503183997","ant":"Frescos do Minho — Logística Alimentar, Lda.","cta":"Lactogal - Produtos Alimentares, S.A.","e":"CPCV","c":"12","a":null,"t":"Existing Customer - Upgrade","s":"Partner Referral","x":{},"dm":"Helena Costa","cg":"Responsável de Logística","dme":"helena.costa@exemplo.invalid","q":{"v":"aprovacao","m":"Leasing","x":{"PrazoMeses__c":"60","PercentagemResidual__c":"25","ValorDeEntrada__c":"25000"},"l":[["VCP-003","3","2"]],"ac":"true"},"z":{"s":null,"d":"21"}},{"i":"F-09","f":"d","n":"Patinter - Expansão de frota - 7 Actros","nif":"500212848","ant":"Beira Transportes Interior, Lda.","cta":"Patinter - Portuguesa de Automóveis Transportadores, S.A.","e":"CPCV","c":"30","a":null,"t":"Existing Customer - Upgrade","s":"Other","x":{"TipoDeFrotaPretendido__c":"Pesados","DimensaoDaFrota__c":"7","FimDoContratoActual__c":"d+150","CustoAnualDaFrotaActual__c":"20000"},"dm":"Miguel Pinto","cg":"Diretor de Frota","dme":"miguel.pinto@exemplo.invalid","q":{"v":"direto","m":"Crédito","x":{"AprovacaoDoBancoRecebida__c":"true","PrazoMeses__c":"72","ValorDeEntrada__c":"30000"},"l":[["VCP-005","5","3"],["VCP-006","2","3"]],"ac":"true"},"z":{"s":"30000","d":"40"}},{"i":"F-10","f":"e","n":"Delta Cafés - Renovação da frota de distribuição - 5 vans","nif":"501471391","ant":"Delta","cta":"Novadelta - Comércio e Indústria de Cafés, Unipessoal, Lda","e":"CPCV","c":"35","a":null,"t":"Existing Customer - Replacement","s":"Partner Referral","x":{"TipoDeFrotaPretendido__c":"Comerciais Ligeiros","DimensaoDaFrota__c":"30","ProcessoDeDecisao__c":"Direccao Financeira aprova"},"dm":"Henrique Salgueiro","cg":"Diretor Financeiro","dme":"henrique.salgueiro@exemplo.invalid","q":{"v":"aprovacao","m":"Leasing","x":{"PrazoMeses__c":"72","PercentagemResidual__c":"5","ValorDeEntrada__c":"10000"},"l":[["VCL-007","1","0"],["VCL-008","1","0"],["VCL-009","1","5"],["VCL-003","1","0"],["VCL-004","1","0"]],"ac":"true"},"z":{"s":null,"d":"30"}}]';
// <<FIM frota>>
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
  for (Object o : (List<Object>) JSON.deserializeUntyped(DADOS_FROTA)) {
    Map<String, Object> m = (Map<String, Object>) o;
    if ((String) m.get('f') == FATIA) { rows.add(m); }
  }
  if (rows.isEmpty()) { resumo.add('PARADO: a fatia ' + FATIA + ' não tem negócios nos dados; nada foi alterado.'); }
  Map<String, User> users = new Map<String, User>();
  for (User u : [SELECT Id, Username FROM User WHERE Username IN :new Set<String>{ REP_USER, ADMIN_USER } AND IsActive = TRUE]) { users.put(u.Username, u); }
  for (String un : new List<String>{ REP_USER, ADMIN_USER }) {
    if (!users.containsKey(un)) { resumo.add('PARADO: falta o utilizador ativo ' + un + '; nada foi alterado.'); }
  }
  Schema.RecordTypeInfo rti = Schema.SObjectType.Opportunity.getRecordTypeInfosByDeveloperName().get('Frota_B2B');
  if (rti == null) { resumo.add('PARADO: falta o tipo de registo Frota_B2B; nada foi alterado.'); }
  List<Pricebook2> livros = [SELECT Id FROM Pricebook2 WHERE Name = 'Pricebook B2B Grandes Frotas' AND IsActive = TRUE];
  if (livros.isEmpty()) { resumo.add('PARADO: falta o price book ativo Pricebook B2B Grandes Frotas; nada foi alterado.'); }
  if (!resumo.isEmpty()) {
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  Id repId = users.get(REP_USER).Id;
  Id adminId = users.get(ADMIN_USER).Id;

  // Catalogue prices (never typed) and cars needed per code
  Set<String> codigos = new Set<String>();
  Set<String> nifs = new Set<String>();
  Set<String> nomes = new Set<String>();
  Map<String, Decimal> precisa = new Map<String, Decimal>();
  for (Map<String, Object> m : rows) {
    nifs.add((String) m.get('nif'));
    nomes.add((String) m.get('ant'));
    nomes.add((String) m.get('cta'));
    Map<String, Object> cq = (Map<String, Object>) m.get('q');
    if (cq == null) { continue; }
    for (Object lo : (List<Object>) cq.get('l')) {
      List<Object> lm = (List<Object>) lo;
      String cod = (String) lm[0];
      codigos.add(cod);
      if (cq.get('ac') == 'true') { precisa.put(cod, (precisa.containsKey(cod) ? precisa.get(cod) : 0) + Decimal.valueOf((String) lm[1])); }
    }
  }
  Map<String, PricebookEntry> entradas = new Map<String, PricebookEntry>();
  for (PricebookEntry pe : [SELECT Id, UnitPrice, Product2.ProductCode FROM PricebookEntry WHERE Pricebook2Id = :livros[0].Id AND IsActive = TRUE AND Product2.ProductCode IN :codigos]) {
    entradas.put(pe.Product2.ProductCode, pe);
  }
  for (String cod : codigos) {
    if (!entradas.containsKey(cod)) { resumo.add('PARADO: o produto ' + cod + ' não tem preço ativo no price book de frotas; nada foi alterado.'); }
  }
  // Accounts: by NIF, else by the old name, else by the new name (the same company before or after step 1); never Type Other
  Map<String, Account> contas = new Map<String, Account>(); // by row id
  List<Account> achadas = [SELECT Id, Name, NIF__c, Type, BillingStreet, BillingCity FROM Account WHERE IsPersonAccount = FALSE AND (NIF__c IN :nifs OR Name IN :nomes)];
  for (Map<String, Object> m : rows) {
    Account esc;
    for (Account a : achadas) {
      if (a.Type == 'Other') { continue; }
      if (a.NIF__c == (String) m.get('nif')) { esc = a; }
      else if ((esc == null || esc.NIF__c != (String) m.get('nif')) && (a.Name == (String) m.get('ant') || a.Name == (String) m.get('cta'))) { esc = a; }
    }
    if (esc == null) { resumo.add('PARADO: a conta de ' + m.get('i') + ' (' + m.get('cta') + ') não existe; nada foi alterado.'); continue; }
    contas.put((String) m.get('i'), esc);
    if (m.get('e') == 'CPCV' && (esc.NIF__c == null || esc.BillingStreet == null || esc.BillingCity == null)) {
      resumo.add('PARADO: a conta ' + esc.Name + ' não tem NIF e morada para o CPCV; nada foi alterado.');
    }
  }
  Set<String> nomesNeg = new Set<String>();
  for (Map<String, Object> m : rows) { nomesNeg.add((String) m.get('n')); }
  List<String> jaExistem = new List<String>();
  for (Opportunity o : [SELECT Name FROM Opportunity WHERE Name IN :nomesNeg]) { jaExistem.add(o.Name); }
  if (!jaExistem.isEmpty()) {
    String t = 'já existem negócios desta fatia: ' + String.join(jaExistem, '; ');
    resumo.add(SIMULAR ? 'AVISO: ' + t + ' (SIMULAR: fatia saltada).' : 'PARADO: ' + t + '; nada foi alterado.');
  }
  // Stock: free cars (Em Stock, not on a line of an open deal) against what the accepted quotes need
  Map<String, Integer> livres = new Map<String, Integer>();
  for (AggregateResult ar : [SELECT Product2.ProductCode cod, COUNT(Id) n FROM Asset WHERE EstadoDeStock__c = 'Em Stock' AND Product2.ProductCode IN :precisa.keySet()
      AND Id NOT IN (SELECT Viatura__c FROM OpportunityLineItem WHERE Opportunity.IsClosed = FALSE AND Viatura__c != NULL) GROUP BY Product2.ProductCode]) {
    livres.put((String) ar.get('cod'), (Integer) ar.get('n'));
  }
  for (String cod : precisa.keySet()) {
    Integer lv = livres.containsKey(cod) ? livres.get(cod) : 0;
    if (lv < precisa.get(cod)) {
      String t = 'stock insuficiente para ' + cod + ' (' + lv + ' livres, ' + precisa.get(cod) + ' precisos)';
      resumo.add(SIMULAR ? 'AVISO: ' + t + ' (SIMULAR: reservas antigas seguram os carros).' : 'PARADO: ' + t + '; passo 0 por fazer?; nada foi alterado.');
    }
  }
  Boolean parar = false;
  for (String r : resumo) { if (r.startsWith('PARADO')) { parar = true; } }
  if (parar || (SIMULAR && !jaExistem.isEmpty())) {
    resumo.add(parar ? 'SIMULAR = ' + SIMULAR + ': nada foi alterado.' : 'SIMULAR = true: tudo anulado (rollback).');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  System.debug(LoggingLevel.ERROR, 'RESULT-INICIO 2-pipeline-frota ' + FATIA);
  resumo.add('Fatia ' + FATIA + ': ' + rows.size() + ' negócio(s).');

  // Objects built up front: one typed setter for the extra fields of the deals and of the quotes
  Map<String, Opportunity> negocios = new Map<String, Opportunity>(); // by row id
  Map<String, Quote> cotacoes = new Map<String, Quote>();
  Map<String, Decimal> esperado = new Map<String, Decimal>(); // quote total from the catalogue prices
  Map<String, Contact> contactos = new Map<String, Contact>(); // the decision-maker of each deal
  Map<String, Contact> existentes = new Map<String, Contact>();
  Set<Id> contaIds = new Set<Id>();
  for (Account a : contas.values()) { contaIds.add(a.Id); }
  for (Contact c : [SELECT Id, AccountId, FirstName, LastName, Email FROM Contact WHERE AccountId IN :contaIds]) {
    existentes.put(c.AccountId + '|' + (c.FirstName + ' ' + c.LastName).toLowerCase(), c);
  }
  Map<String, Schema.SObjectField> campos = Schema.SObjectType.Opportunity.fields.getMap();
  Map<String, Schema.SObjectField> camposQ = Schema.SObjectType.Quote.fields.getMap();
  for (Map<String, Object> m : rows) {
    String rid = (String) m.get('i');
    Map<String, Object> cq = (Map<String, Object>) m.get('q');
    Decimal lista = 0;
    Decimal esp = 0;
    if (cq != null) {
      for (Object lo : (List<Object>) cq.get('l')) {
        List<Object> lm = (List<Object>) lo;
        Decimal bruto = entradas.get((String) lm[0]).UnitPrice * Decimal.valueOf((String) lm[1]);
        lista += bruto;
        esp += bruto * (100 - Decimal.valueOf((String) lm[2])) / 100;
      }
    }
    esperado.put(rid, esp);
    Date fecho = hoje.addDays(Integer.valueOf((String) m.get('c')));
    while (naoUteis.contains(fecho)) { fecho = fecho.addDays(1); }
    Opportunity op = new Opportunity(
      Name = (String) m.get('n'), AccountId = contas.get(rid).Id, RecordTypeId = rti.getRecordTypeId(), Pricebook2Id = livros[0].Id, OwnerId = repId,
      StageName = cq != null ? 'Proposta / Cotação' : (String) m.get('e'), CloseDate = fecho,
      Amount = cq != null ? lista : Decimal.valueOf((String) m.get('a')), Type = (String) m.get('t'), LeadSource = (String) m.get('s')
    );
    negocios.put(rid, op);
    List<SObject> alvos = new List<SObject>{ op };
    List<Object> extras = new List<Object>{ m.get('x') };
    if (cq != null) {
      Quote q = new Quote(Name = 'Proposta — ' + (String) m.get('n'), Pricebook2Id = livros[0].Id, OwnerId = repId, Modalidade__c = (String) cq.get('m'));
      cotacoes.put(rid, q);
      alvos.add(q);
      extras.add(cq.get('x'));
    }
    for (Integer j = 0; j < alvos.size(); j++) {
      Map<String, Object> ex = (Map<String, Object>) extras[j];
      for (String k : ex.keySet()) {
        String v = (String) ex.get(k);
        Schema.DisplayType t = (j == 0 ? campos : camposQ).get(k).getDescribe().getType();
        if (t == Schema.DisplayType.DATE) { alvos[j].put(k, v.startsWith('d+') ? hoje.addDays(Integer.valueOf(v.substring(2))) : Date.valueOf(v)); }
        else if (t == Schema.DisplayType.DOUBLE || t == Schema.DisplayType.CURRENCY || t == Schema.DisplayType.PERCENT) { alvos[j].put(k, Decimal.valueOf(v)); }
        else if (t == Schema.DisplayType.INTEGER) { alvos[j].put(k, Integer.valueOf(v)); }
        else if (t == Schema.DisplayType.BOOLEAN) { alvos[j].put(k, v == 'true'); }
        else { alvos[j].put(k, v); }
      }
    }
    Contact dm = existentes.get(contas.get(rid).Id + '|' + ((String) m.get('dm')).toLowerCase());
    if (dm == null) {
      dm = new Contact(AccountId = contas.get(rid).Id, FirstName = ((String) m.get('dm')).substringBefore(' '), LastName = ((String) m.get('dm')).substringAfter(' '), Title = (String) m.get('cg'), Email = (String) m.get('dme'), OwnerId = repId);
      resumo.add('AVISO: o contacto ' + m.get('dm') + ' não existe na conta ' + contas.get(rid).Name + '; é criado com ' + dm.Email + '.');
      existentes.put(contas.get(rid).Id + '|' + ((String) m.get('dm')).toLowerCase(), dm);
    }
    contactos.put(rid, dm);
  }
  List<Quote> paraSubmeter = new List<Quote>();
  List<Quote> paraApresentar = new List<Quote>(); // via direto: a plain update to Presented
  Set<Id> aAprovar = new Set<Id>();
  Database.DMLOptions permitir = new Database.DMLOptions();
  permitir.DuplicateRuleHeader.AllowSave = true;

  for (Integer st = 1; st <= 11; st++) {
    passo = 'S' + st;
    if (st >= 8 && (Limits.getQueries() > 75 || Limits.getCpuTime() > 6000)) { throw new IllegalArgumentException('limite perto do fim, divide a fatia'); }
    if (st == 1) { // S1 contacts that do not exist yet
      List<Contact> novos = new List<Contact>();
      for (Contact c : contactos.values()) { if (c.Id == null && !novos.contains(c)) { novos.add(c); } }
      for (Database.SaveResult sr : Database.insert(novos, permitir)) { if (!sr.isSuccess()) { throw new IllegalArgumentException('contacto não gravado: ' + sr.getErrors()[0].getMessage()); } }
    }
    if (st == 2) { // S2 the deals, at their first stage
      for (Database.SaveResult sr : Database.insert(negocios.values(), false)) { if (!sr.isSuccess()) { throw new IllegalArgumentException('negócio não gravado: ' + sr.getErrors()[0].getMessage()); } }
    }
    if (st == 3) { // S3 decision-maker role
      List<OpportunityContactRole> papeis = new List<OpportunityContactRole>();
      for (String rid : negocios.keySet()) { papeis.add(new OpportunityContactRole(OpportunityId = negocios.get(rid).Id, ContactId = contactos.get(rid).Id, Role = 'Decision Maker', IsPrimary = true)); }
      insert papeis;
    }
    if (st == 4 && !cotacoes.isEmpty()) { // S4 quotes in Draft
      for (String rid : cotacoes.keySet()) {
        Quote q = cotacoes.get(rid);
        q.OpportunityId = negocios.get(rid).Id;
        q.ContactId = contactos.get(rid).Id;
        q.Email = (contactos.get(rid).Email != null && contactos.get(rid).Email.endsWith('@exemplo.invalid')) ? contactos.get(rid).Email : null;
      }
      insert cotacoes.values();
    }
    if (st == 5 && !cotacoes.isEmpty()) { // S5 all the lines in ONE statement
      List<QuoteLineItem> linhasCot = new List<QuoteLineItem>();
      for (Map<String, Object> m : rows) {
        Map<String, Object> cq = (Map<String, Object>) m.get('q');
        if (cq == null) { continue; }
        for (Object lo : (List<Object>) cq.get('l')) {
          List<Object> lm = (List<Object>) lo;
          PricebookEntry pe = entradas.get((String) lm[0]);
          linhasCot.add(new QuoteLineItem(QuoteId = cotacoes.get((String) m.get('i')).Id, PricebookEntryId = pe.Id, Quantity = Decimal.valueOf((String) lm[1]), UnitPrice = pe.UnitPrice, Discount = Decimal.valueOf((String) lm[2])));
        }
      }
      insert linhasCot;
    }
    if (st == 6) { // S6 approvals: submitted as the rep (the owner), approved by the admin; 'pendente' stays In Review for the demo
      for (Map<String, Object> m : rows) {
        Map<String, Object> cq = (Map<String, Object>) m.get('q');
        if (cq == null) { continue; }
        Quote q = cotacoes.get((String) m.get('i'));
        if (cq.get('v') == 'direto') { paraApresentar.add(q); }
        else { paraSubmeter.add(q); if (cq.get('v') == 'aprovacao') { aAprovar.add(q.Id); } }
      }
      if (!paraSubmeter.isEmpty()) {
        Id quemSubmete = repId;
        for (Integer tentativa = 1; tentativa <= 2; tentativa++) {
          List<Approval.ProcessRequest> pedidos = new List<Approval.ProcessRequest>();
          for (Quote q : paraSubmeter) {
            Approval.ProcessSubmitRequest r = new Approval.ProcessSubmitRequest();
            r.setObjectId(q.Id);
            r.setSubmitterId(quemSubmete);
            r.setComments('Proposta em leasing/desconto acima do limite: pedido de aprovação.');
            pedidos.add(r);
          }
          try { Approval.process(pedidos, true); break; }
          catch (Exception e) {
            if (tentativa == 2) { throw e; }
                    resumo.add('AVISO: submissão feita pelo administrador (' + e.getMessage() + ').');
            quemSubmete = adminId;
            List<Quote> donos = new List<Quote>();
            for (Quote q : paraSubmeter) { donos.add(new Quote(Id = q.Id, OwnerId = adminId)); }
            update donos;
          }
        }
        for (Integer volta = 1; volta <= 2 && !aAprovar.isEmpty(); volta++) {
          List<Approval.ProcessRequest> decisoes = new List<Approval.ProcessRequest>();
          for (ProcessInstanceWorkitem w : [SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId IN :aAprovar AND ProcessInstance.Status = 'Pending']) {
            Approval.ProcessWorkitemRequest dec = new Approval.ProcessWorkitemRequest();
            dec.setWorkitemId(w.Id);
            dec.setAction('Approve');
            dec.setComments('Aprovado.');
            decisoes.add(dec);
          }
          if (decisoes.isEmpty()) { break; }
          Approval.process(decisoes, true);
        }
        Map<Id, Quote> depois = new Map<Id, Quote>([SELECT Id, Status FROM Quote WHERE Id IN :paraSubmeter]);
        for (Quote q : paraSubmeter) {
          String alvoEstado = aAprovar.contains(q.Id) ? 'Presented' : 'In Review';
          if (depois.get(q.Id).Status != alvoEstado) { throw new IllegalArgumentException('cotação ' + q.Id + ' ficou em ' + depois.get(q.Id).Status + ', devia estar em ' + alvoEstado); }
        }
        resumo.add('Aprovações: ' + paraSubmeter.size() + ' submetida(s), ' + aAprovar.size() + ' aprovada(s), ' + (paraSubmeter.size() - aAprovar.size()) + ' pendente(s) para a demo.');
      }
    }
    if (st == 7 && !paraApresentar.isEmpty()) { // S7 no approval needed: Draft -> Presented in ONE statement
      List<Quote> ap = new List<Quote>();
      for (Quote q : paraApresentar) { ap.add(new Quote(Id = q.Id, Status = 'Presented')); }
      List<Database.SaveResult> res = Database.update(ap, false);
      List<Quote> repetir = new List<Quote>();
      for (Integer j = 0; j < res.size(); j++) {
        if (res[j].isSuccess()) { continue; }
        resumo.add('AVISO: cotação ' + ap[j].Id + ' não passou a Apresentada (' + res[j].getErrors()[0].getMessage() + '); repete sem prazo e entrada.');
        repetir.add(new Quote(Id = ap[j].Id, PrazoMeses__c = null, ValorDeEntrada__c = null));
      }
      if (!repetir.isEmpty()) {
        update repetir;
        for (Quote q : repetir) { q.Status = 'Presented'; }
        update repetir;
      }
    }
    if (st == 8) { // S8 Proposta / Cotação -> Negociação (needs the Presented quote)
      List<Opportunity> aNegociar = new List<Opportunity>();
      for (Map<String, Object> m : rows) {
        if (m.get('e') == 'Negociação' || m.get('e') == 'CPCV') { aNegociar.add(new Opportunity(Id = negocios.get((String) m.get('i')).Id, StageName = 'Negociação')); }
      }
      if (!aNegociar.isEmpty()) { update aNegociar; }
    }
    if (st == 9) { // S9 Accepted: the platform replaces the deal's lines, picks and reserves the cars
      List<Quote> aAceitar = new List<Quote>();
      for (Map<String, Object> m : rows) {
        Map<String, Object> cq = (Map<String, Object>) m.get('q');
        if (cq != null && cq.get('ac') == 'true') { aAceitar.add(new Quote(Id = cotacoes.get((String) m.get('i')).Id, Status = 'Accepted')); }
      }
      if (!aAceitar.isEmpty()) { update aAceitar; }
    }
    if (st == 10) { // S10 delivery date, deposit and CPCV (DataCPCV__c stays blank: the flow stamps today)
      List<Opportunity> finais = new List<Opportunity>();
      for (Map<String, Object> m : rows) {
        Map<String, Object> fim = (Map<String, Object>) m.get('z');
        if (fim == null) { continue; }
        Date entrega = hoje.addDays(Integer.valueOf((String) fim.get('d')));
        while (naoUteis.contains(entrega)) { entrega = entrega.addDays(1); }
        Opportunity fo = new Opportunity(Id = negocios.get((String) m.get('i')).Id, DataPrevistaDeEntrega__c = entrega);
        if (fim.get('s') != null) { fo.ValorDoSinal__c = Decimal.valueOf((String) fim.get('s')); }
        if (m.get('e') == 'CPCV') { fo.StageName = 'CPCV'; }
        finais.add(fo);
      }
      if (!finais.isEmpty()) { update finais; }
    }
    if (st == 11) { // S11 read back and check against the target
      Set<Id> opIds = new Set<Id>();
      for (Opportunity o : negocios.values()) { opIds.add(o.Id); }
      Map<Id, Opportunity> lidos = new Map<Id, Opportunity>([SELECT Id, StageName, EstadoDaProposta__c, Amount, ValorAceite__c, DataCPCV__c FROM Opportunity WHERE Id IN :opIds]);
      Map<Id, Quote> cotLidas = new Map<Id, Quote>([SELECT Id, Status, TotalPrice FROM Quote WHERE OpportunityId IN :opIds]);
      Map<Id, Integer> nCarros = new Map<Id, Integer>();
      Map<Id, Integer> nLinhas = new Map<Id, Integer>();
      for (OpportunityLineItem li : [SELECT OpportunityId, Viatura__c FROM OpportunityLineItem WHERE OpportunityId IN :opIds]) {
        nLinhas.put(li.OpportunityId, (nLinhas.containsKey(li.OpportunityId) ? nLinhas.get(li.OpportunityId) : 0) + 1);
        if (li.Viatura__c != null) { nCarros.put(li.OpportunityId, (nCarros.containsKey(li.OpportunityId) ? nCarros.get(li.OpportunityId) : 0) + 1); }
      }
      Integer encomendas = [SELECT COUNT() FROM Order WHERE OpportunityId IN :opIds];
      for (Map<String, Object> m : rows) {
        String rid = (String) m.get('i');
        Opportunity o = lidos.get(negocios.get(rid).Id);
        Map<String, Object> cq = (Map<String, Object>) m.get('q');
        String linha = rid + ' | ' + o.StageName + (o.StageName == m.get('e') ? ' OK' : ' ERRADO (alvo ' + m.get('e') + ')');
        if (cq != null) {
          Quote q = cotLidas.get(cotacoes.get(rid).Id);
          String alvoQ = cq.get('ac') == 'true' ? 'Accepted' : (cq.get('v') == 'pendente' ? 'In Review' : 'Presented');
          linha += ' | cotação ' + q.Status + (q.Status == alvoQ ? ' OK' : ' ERRADO (alvo ' + alvoQ + ')') + ' total ' + q.TotalPrice + (q.TotalPrice.setScale(0) == esperado.get(rid).setScale(0) ? ' = catálogo' : ' DIFERENTE do catálogo (' + esperado.get(rid).setScale(0) + ')');
          linha += ' | proposta ' + o.EstadoDaProposta__c + ' | Amount ' + o.Amount + ' | aceite ' + o.ValorAceite__c;
          if (alvoQ == 'Accepted') { linha += ' | linhas ' + nLinhas.get(o.Id) + ' carros ' + nCarros.get(o.Id) + (o.Amount == o.ValorAceite__c ? '' : ' AMOUNT DIFERENTE'); }
        } else { linha += ' | sem cotação | Amount ' + o.Amount; }
        if (o.StageName == 'CPCV') { linha += ' | CPCV em ' + String.valueOf(o.DataCPCV__c); }
        resumo.add(linha);
      }
      if (encomendas > 0) {
        if (SIMULAR) { resumo.add('AVISO: SIMULAR com negócios antigos: ' + encomendas + ' encomenda(s) à fábrica (no real devem ser 0).'); }
        else { throw new IllegalArgumentException('encomenda de fábrica inesperada: ' + encomendas); }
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
