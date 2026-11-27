// 1-empresas: real company identity IN PLACE (same Account Ids), valid NIFs and @exemplo.invalid emails for the private buyers,
// contacts, names of closed deals, converted leads. Run: sf apex run --file data/demo/1-empresas.apex --target-org LobautoOrg
// SIMULAR = true rolls back. Idempotent: account found by new NIF first, else old name. Never touches Type 'Other'.
// DADOS_ lines are generated from the .json files by the runner.
Boolean SIMULAR = true;
Savepoint sp = Database.setSavepoint();
List<String> resumo = new List<String>();
String passo = 'início';
String ADMIN_USER = 'fabio@lobauto.com';
String DOMINIO = '@exemplo.invalid';
// <<DADOS contas>>
String DADOS_CONTAS = '[{"k":"rangel","antigo":["Aveiro Express Entregas, Lda."],"nome":"Rangel - Distribuição e Logística, S.A.","nif":"500180008","rua":"Rua da Serra, 654","cp":"4425-390","cidade":"Maia","telefone":"229699200","website":"www.rangel.com","industria":"Transportation","descricao":"Logística, armazenagem e distribuição"},{"k":"patinter","antigo":["Beira Transportes Interior, Lda."],"nome":"Patinter - Portuguesa de Automóveis Transportadores, S.A.","nif":"500212848","rua":"Estrada Nacional 16, km 106","cp":"3530-070","cidade":"Mangualde","telefone":"232620200","website":"www.patinter.com","industria":"Transportation","descricao":"Transporte rodoviário de mercadorias (transporte de automóveis)"},{"k":"dst","antigo":["Britas e Inertes do Minho, S.A."],"nome":"Domingos da Silva Teixeira, S.A.","nif":"501489126","rua":"Rua dos Pitancinhos, Palmeira","cp":"4700-727","cidade":"Braga","telefone":null,"website":"www.dstsa.pt","industria":"Construction","descricao":"Construção e engenharia civil"},{"k":"secil","antigo":["Cimentos do Tejo, S.A."],"nome":"Secil - Companhia Geral de Cal e Cimento, S.A.","nif":"500243590","rua":"Estrada do Outão, s/n","cp":"2900-718","cidade":"Setúbal","telefone":"212198100","website":"www.secil-group.com","industria":"Manufacturing","descricao":"Cimento, cal, betão e agregados"},{"k":"motaengil","antigo":["Construções Douro Norte, Lda."],"nome":"Mota-Engil - Engenharia e Construção, S.A.","nif":"500197814","rua":"Rua Rego Lameiro, 38","cp":"4300-454","cidade":"Porto","telefone":null,"website":"www.mota-engil.com","industria":"Construction","descricao":"Construção e obras públicas"},{"k":"recheio","antigo":["Distribuidora Alimentar do Cávado, Lda."],"nome":"Recheio - Cash & Carry, S.A.","nif":"500145415","rua":"Rua Actor António Silva, 7","cp":"1649-033","cidade":"Lisboa","telefone":"217526600","website":"www.recheio.pt","industria":"Food & Beverage","descricao":"Distribuição grossista alimentar (cash & carry) para HoReCa"},{"k":"cooprofar","antigo":["Farmácias Reunidas do Porto, Lda."],"nome":"Cooprofar - Cooperativa dos Proprietários de Farmácia, C.R.L.","nif":"500336512","rua":"Rua Pedro José Ferreira, 200/210","cp":"4420-612","cidade":"Gondomar","telefone":null,"website":"www.cooprofar.pt","industria":"Healthcare","descricao":"Distribuição grossista de medicamentos (cooperativa de farmácias)"},{"k":"lactogal","antigo":["Frescos do Minho — Logística Alimentar, Lda."],"nome":"Lactogal - Produtos Alimentares, S.A.","nif":"503183997","rua":"Rua do Campo Alegre, 830, 4º/7º","cp":"4150-171","cidade":"Porto","telefone":"226070000","website":"www.lactogal.pt","industria":"Food & Beverage","descricao":"Lacticínios e produtos alimentares"},{"k":"luissimoes","antigo":["Frota Atlântico Distribuição, S.A."],"nome":"Luís Simões - Logística Integrada, S.A.","nif":"500289050","rua":"Rua Fernando Namora, 2","cp":"2670-501","cidade":"Loures","telefone":null,"website":"www.luis-simoes.com","industria":"Transportation","descricao":"Transporte e logística integrada"},{"k":"aguasnorte","antigo":["Serviços Municipalizados de Águas do Ave"],"nome":"Águas do Norte, S.A.","nif":"513606084","rua":"Rua Dom Pedro de Castro, 1A","cp":"5000-669","cidade":"Vila Real","telefone":null,"website":"www.adnorte.pt","industria":"Utilities","descricao":"Abastecimento de água e saneamento (multimunicipal)"},{"k":"torrestir","antigo":["Transportes Ribeira Lima, Lda."],"nome":"Torrestir Logistics, S.A.","nif":"501929797","rua":"Parque Comercial, 91","cp":"4715-216","cidade":"Braga","telefone":null,"website":"www.torrestir.com","industria":"Transportation","descricao":"Transporte rodoviário e logística de mercadorias"},{"k":"tja","antigo":["Transportes Silva & Filhos, Lda."],"nome":"TJA - Transportes J. Amaral, S.A.","nif":"503325813","rua":"Rua Doutor José Justiniano, 195","cp":"3860-371","cidade":"Estarreja","telefone":"234840800","website":"www.tja.pt","industria":"Transportation","descricao":"Transporte rodoviário de mercadorias"},{"k":"galp","antigo":["Galp"],"nome":"Petrogal, S.A.","nif":"500697370","rua":"Avenida da Índia, 8","cp":"1349-065","cidade":"Lisboa","telefone":"217242500","website":"www.galp.com","industria":"Energy","descricao":"Energia: refinação, distribuição de combustíveis e gás"},{"k":"edp","antigo":["EDP - Energias de Portugal, S.A."],"nome":"EDP, S.A.","nif":"500697256","rua":"Avenida 24 de Julho, 12","cp":"1249-300","cidade":"Lisboa","telefone":"210015300","website":"www.edp.com","industria":"Energy","descricao":"Energia: produção, distribuição e comercialização de eletricidade e gás"},{"k":"delta","antigo":["Delta"],"nome":"Novadelta - Comércio e Indústria de Cafés, Unipessoal, Lda","nif":"501471391","rua":"Herdade das Argamassas","cp":"7370-171","cidade":"Campo Maior","telefone":"268680000","website":"www.deltacafes.pt","industria":"Food & Beverage","descricao":"Torrefação e comercialização de café"},{"k":"torrepalma","antigo":["Torre de Palma"],"nome":"Torre de Palma, Lda","nif":"509290817","rua":"Herdade da Torre de Palma","cp":"7450-250","cidade":"Monforte","telefone":"+351245038890","website":"www.torredepalma.com","industria":"Hospitality","descricao":"Hotelaria / turismo rural e vinho (Alentejo)"}]';
// <<FIM contas>>
// <<DADOS nomes>>
String DADOS_NOMES = '{"negocios":[{"antigo":"Aveiro Express - Renting de 3 carrinhas com manutenção","novo":"Rangel - Renting de 3 carrinhas com manutenção"},{"antigo":"Construções Douro Norte - Viaturas de encarregado - 3 GLA","novo":"Mota-Engil - Viaturas de encarregado - 3 GLA"},{"antigo":"Frota Atlântico - 2 Atego com manutenção","novo":"Luís Simões - 2 Atego com manutenção"},{"antigo":"Transportes Silva - 2 Vito a crédito","novo":"TJA - 2 Vito a crédito"},{"antigo":"Galp-","novo":"Galp - 5 Actros 1845 LS com manutenção"},{"antigo":"EDP - Energias de Portugal, S.A.-","novo":"EDP - 7 Citan"},{"antigo":"Rita Pereira-","novo":"Rita Pereira - Mercedes-Benz GLE 350 de 4MATIC"},{"antigo":"Hugo Barbosa-","novo":"Hugo Barbosa - Mercedes-Benz GLA 200 d"},{"antigo":"Paula Dinis-","novo":"Paula Dinis - Mercedes-Benz Classe E 220 d"}],"contactos":[{"conta_k":"tja","nome":"Nuno Silva","cargo":"Diretor de Frota"},{"conta_k":"tja","nome":"Carla Marques","cargo":"Responsável de Manutenção"},{"conta_k":"luissimoes","nome":"Tiago Nogueira","cargo":"Diretor de Operações"},{"conta_k":"luissimoes","nome":"Inês Barbosa","cargo":"Gestora de Compras"},{"conta_k":"motaengil","nome":"Álvaro Teixeira","cargo":"Diretor de Equipamentos"},{"conta_k":"lactogal","nome":"Helena Costa","cargo":"Responsável de Logística"},{"conta_k":"patinter","nome":"Miguel Pinto","cargo":"Diretor de Frota"},{"conta_k":"rangel","nome":"Raquel Fonseca","cargo":"Coordenadora de Frota"},{"conta_k":"secil","nome":"Vítor Almeida","cargo":"Diretor de Transportes"},{"conta_k":"secil","nome":"Marta Lourenço","cargo":"Gestora de Contratos"},{"conta_k":"cooprofar","nome":"Bruno Machado","cargo":"Diretor de Distribuição"},{"conta_k":"cooprofar","nome":"Cátia Ribeiro","cargo":"Assistente de Frota"},{"conta_k":"dst","nome":"Alberto Machado","cargo":"Diretor de Equipamentos"},{"conta_k":"torrestir","nome":"Paulo Gonçalves","cargo":"Responsável de Frota"},{"conta_k":"recheio","nome":"Ricardo Sousa","cargo":"Diretor de Operações"},{"conta_k":"aguasnorte","nome":"Helena Castro","cargo":"Chefe de Divisão"},{"conta_k":"torrepalma","nome":"Luísa Rebelo","cargo":"Diretora de Operações"},{"conta_k":"delta","nome":"Henrique Salgueiro","cargo":"Diretor Financeiro","substitui":"Rui Nabeiro"},{"conta_k":"galp","nome":"Maria Carioca","cargo":"Gestora de Frota"},{"conta_k":"edp","nome":"Ana Cardoso","cargo":"Gestora de Frota"}],"compradores":[{"nome":"Rui Carvalho","nif":"204186358","rua":"Rua das Flores, 48","cp":"4050-262","cidade":"Porto"},{"nome":"Maria Santos","nif":"203774183","rua":"Avenida da Liberdade, 120","cp":"1250-146","cidade":"Lisboa"},{"nome":"João Ferreira","nif":"198412053","rua":"Rua Direita, 15","cp":"4700-001","cidade":"Braga"},{"nome":"Ana Rodrigues","nif":"237237237","rua":"Rua do Sesmo, 7","cp":"2400-196","cidade":"Leiria"},{"nome":"Pedro Oliveira","nif":"216739047","rua":"Rua de Santa Catarina, 230","cp":"4000-442","cidade":"Porto"},{"nome":"Sofia Martins","nif":"199166323","rua":"Avenida Central, 33","cp":"4710-228","cidade":"Braga"},{"nome":"João Morais","nif":"228514703","rua":"Rua Elias Garcia, 9","cp":"3880-146","cidade":"Ovar"},{"nome":"Flávia Barros","nif":"231905866","rua":"Rua Alexandre Herculano, 21","cp":"1250-009","cidade":"Lisboa"},{"nome":"Rita Pereira","nif":"243078153","rua":"Rua da Sorte, 4","cp":"2400-225","cidade":"Leiria"},{"nome":"Hugo Barbosa","nif":"257649212","rua":"Rua do Souto, 61","cp":"4760-038","cidade":"Vila Nova de Famalicão"},{"nome":"Paula Dinis","nif":"269801430","rua":"Rua de Cedofeita, 88","cp":"4050-180","cidade":"Porto"}],"textos":{"prefixos_antigos":["Aveiro Express","Beira Transportes","Britas e Inertes","Cimentos do Tejo","Construções Douro Norte","Construcoes Douro Norte","Distribuidora Alimentar","Farmácias Reunidas","Farmacias Reunidas","Frescos do Minho","Frota Atlântico","Frota Atlantico","Serviços Municipalizados","Transportes Ribeira Lima","Transportes Silva"],"substituicoes":[{"de":"Frescos do Minho — Logística Alimentar, Lda.","para":"Lactogal - Produtos Alimentares, S.A."},{"de":"Serviços Municipalizados de Águas do Ave","para":"Águas do Norte, S.A."},{"de":"Distribuidora Alimentar do Cávado, Lda.","para":"Recheio - Cash & Carry, S.A."},{"de":"Frota Atlântico Distribuição, S.A.","para":"Luís Simões - Logística Integrada, S.A."},{"de":"Farmácias Reunidas do Porto, Lda.","para":"Cooprofar - Cooperativa dos Proprietários de Farmácia, C.R.L."},{"de":"Beira Transportes Interior, Lda.","para":"Patinter - Portuguesa de Automóveis Transportadores, S.A."},{"de":"Transportes Silva & Filhos, Lda.","para":"TJA - Transportes J. Amaral, S.A."},{"de":"Britas e Inertes do Minho, S.A.","para":"Domingos da Silva Teixeira, S.A."},{"de":"Transportes Ribeira Lima, Lda.","para":"Torrestir Logistics, S.A."},{"de":"Aveiro Express Entregas, Lda.","para":"Rangel - Distribuição e Logística, S.A."},{"de":"Construções Douro Norte, Lda.","para":"Mota-Engil - Engenharia e Construção, S.A."},{"de":"Cimentos do Tejo, S.A.","para":"Secil - Companhia Geral de Cal e Cimento, S.A."},{"de":"Frota — Galp","para":"Frota — Petrogal, S.A."}]}}';
// <<FIM nomes>>
try {
  List<Object> contas = (List<Object>) JSON.deserializeUntyped(DADOS_CONTAS);
  Map<String, Object> nomes = (Map<String, Object>) JSON.deserializeUntyped(DADOS_NOMES);
  List<Object> negociosT = (List<Object>) nomes.get('negocios');
  List<Object> contactosT = (List<Object>) nomes.get('contactos');
  List<Object> compradoresT = (List<Object>) nomes.get('compradores');
  Map<String, Object> textos = (Map<String, Object>) nomes.get('textos');
  String fonteA = 'áàãâäéêèëíìîïóõôòöúùûüçñ';
  String fonteB = 'aaaaaeeeeiiiiooooouuuucn';

  passo = 'pré-condições';
  List<String> paradas = new List<String>();
  if ([SELECT COUNT() FROM User WHERE Username = :ADMIN_USER AND IsActive = TRUE] == 0) { paradas.add('utilizador ' + ADMIN_USER + ' inativo ou em falta'); }
  List<String> todosNifs = new List<String>();
  Set<String> nifsContas = new Set<String>();
  for (Object o : contas) {
    String nf = (String) ((Map<String, Object>) o).get('nif');
    todosNifs.add(nf);
    if (!nifsContas.add(nf)) { paradas.add('NIF repetido nas empresas: ' + nf); }
  }
  for (Object o : compradoresT) { todosNifs.add((String) ((Map<String, Object>) o).get('nif')); }
  for (String nf : todosNifs) {
    Boolean certo = nf.length() == 9 && nf.isNumeric();
    if (certo) {
      Integer soma = 0;
      for (Integer i = 0; i < 8; i++) { soma += Integer.valueOf(nf.substring(i, i + 1)) * (9 - i); }
      Integer dig = 11 - Math.mod(soma, 11);
      if (dig >= 10) { dig = 0; }
      certo = dig == Integer.valueOf(nf.substring(8, 9));
    }
    if (!certo) { paradas.add('NIF com dígito de controlo errado: ' + nf); }
  }

  // ---- 1. find accounts
  passo = 'procurar contas';
  Set<String> antigosNomes = new Set<String>();
  Set<String> novosNomes = new Set<String>();
  for (Object o : contas) {
    Map<String, Object> c = (Map<String, Object>) o;
    novosNomes.add((String) c.get('nome'));
    for (Object a : (List<Object>) c.get('antigo')) { antigosNomes.add((String) a); }
  }
  Map<String, Account> porNif = new Map<String, Account>();
  Map<String, List<Account>> porNome = new Map<String, List<Account>>();
  for (Account a : [
    SELECT Id, Name, NIF__c, Type, Phone, Website, Industry, Description, NumberOfEmployees, AnnualRevenue,
           BillingStreet, BillingPostalCode, BillingCity, BillingCountry
    FROM Account
    WHERE IsPersonAccount = FALSE AND (NIF__c IN :nifsContas OR Name IN :antigosNomes OR Name IN :novosNomes)
  ]) {
    if (a.Type == 'Other') {
      if (nifsContas.contains(a.NIF__c)) { paradas.add('conta Other "' + a.Name + '" tem o NIF ' + a.NIF__c); }
      continue;
    }
    if (a.NIF__c != null && nifsContas.contains(a.NIF__c)) { porNif.put(a.NIF__c, a); }
    if (!porNome.containsKey(a.Name)) { porNome.put(a.Name, new List<Account>()); }
    porNome.get(a.Name).add(a);
  }
  Map<String, Account> contaDe = new Map<String, Account>();   // k -> account
  Map<String, Map<String, Object>> dadosDe = new Map<String, Map<String, Object>>();
  Set<Id> contaIds = new Set<Id>();
  for (Object o : contas) {
    Map<String, Object> c = (Map<String, Object>) o;
    String k = (String) c.get('k');
    List<Object> antigoL = (List<Object>) c.get('antigo');
    if (antigoL.isEmpty()) { continue; }   // companies that are only leads (no account to find)
    Set<Id> achados = new Set<Id>();
    Account escolhida;
    if (porNif.containsKey((String) c.get('nif'))) { escolhida = porNif.get((String) c.get('nif')); achados.add(escolhida.Id); }
    for (Object a : antigoL) {
      if (porNome.containsKey((String) a)) { for (Account x : porNome.get((String) a)) { achados.add(x.Id); if (escolhida == null) { escolhida = x; } } }
    }
    if (porNome.containsKey((String) c.get('nome'))) { for (Account x : porNome.get((String) c.get('nome'))) { achados.add(x.Id); if (escolhida == null) { escolhida = x; } } }
    if (achados.size() != 1) { paradas.add('conta ' + k + ': ' + achados.size() + ' encontradas'); continue; }
    if (!contaIds.add(escolhida.Id)) { paradas.add('conta ' + k + ': repetida'); }
    contaDe.put(k, escolhida);
    dadosDe.put(k, c);
  }

  // ---- 2. person accounts
  Map<String, Account> pessoaDe = new Map<String, Account>();
  Set<String> nomesCompradores = new Set<String>();
  for (Object o : compradoresT) { nomesCompradores.add((String) ((Map<String, Object>) o).get('nome')); }
  for (Account a : [
    SELECT Id, Name, NIF__c, PersonEmail, PersonMailingStreet, PersonMailingPostalCode, PersonMailingCity, PersonMailingCountry
    FROM Account WHERE IsPersonAccount = TRUE AND Name IN :nomesCompradores
  ]) {
    if (pessoaDe.containsKey(a.Name)) { paradas.add('duas contas pessoais com o nome ' + a.Name); }
    pessoaDe.put(a.Name, a);
  }
  for (String n : nomesCompradores) { if (!pessoaDe.containsKey(n)) { paradas.add('conta pessoal em falta: ' + n); } }
  Set<Id> meus = new Set<Id>(contaIds);
  for (Account a : pessoaDe.values()) { meus.add(a.Id); }
  for (Account a : [SELECT Id, Name, NIF__c FROM Account WHERE NIF__c IN :todosNifs]) {
    if (!meus.contains(a.Id)) { paradas.add('o NIF ' + a.NIF__c + ' já pertence a "' + a.Name + '"'); }
  }
  if (!paradas.isEmpty()) {
    resumo.add('PARADO: ' + String.join(paradas, '; ') + '; nada foi alterado.');
    Database.rollback(sp);
    System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
    return;
  }
  resumo.add('RESULT-INICIO 1-empresas');
  resumo.add('LIMITES procurar: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime());

  // ---- 3. build changes
  passo = 'preparar';
  List<Account> contasMudar = new List<Account>();
  for (String k : contaDe.keySet()) {
    Account a = contaDe.get(k);
    Map<String, Object> c = dadosDe.get(k);
    Map<String, Object> quer = new Map<String, Object>{
      'Name' => c.get('nome'), 'NIF__c' => c.get('nif'), 'BillingStreet' => c.get('rua'), 'BillingPostalCode' => c.get('cp'),
      'BillingCity' => c.get('cidade'), 'Phone' => c.get('telefone'), 'Website' => c.get('website'), 'Industry' => c.get('industria'),
      'Description' => c.get('descricao') + '. Identidade pública real (fontes em data/demo/fontes.md, lidas em 2026-11-26); dados comerciais simulados.', 'NumberOfEmployees' => null, 'AnnualRevenue' => null
    };
    if (a.BillingCountry == null) { quer.put('BillingCountry', 'Portugal'); }
    Boolean mud = false;
    for (String f : quer.keySet()) { if (a.get(f) != quer.get(f)) { a.put(f, quer.get(f)); mud = true; } }
    if (mud) { contasMudar.add(a); }
  }
  Set<Id> pessoasIds = new Set<Id>();
  for (Object o : compradoresT) {
    Map<String, Object> c = (Map<String, Object>) o;
    Account a = pessoaDe.get((String) c.get('nome'));
    Map<String, Object> quer = new Map<String, Object>{
      'NIF__c' => c.get('nif'), 'PersonMailingStreet' => c.get('rua'),
      'PersonMailingPostalCode' => c.get('cp'), 'PersonMailingCity' => c.get('cidade')
    };
    if (a.PersonMailingCountry == null) { quer.put('PersonMailingCountry', 'Portugal'); }
    Boolean mud = false;
    for (String f : quer.keySet()) { if (a.get(f) != quer.get(f)) { a.put(f, quer.get(f)); mud = true; } }
    if (mud) { pessoasIds.add(a.Id); }
  }

  Map<Id, List<Contact>> contactosDe = new Map<Id, List<Contact>>();
  List<Contact> todosContactos = [SELECT Id, AccountId, FirstName, LastName, Title, Phone, MobilePhone, Email FROM Contact WHERE Account.IsPersonAccount = FALSE ORDER BY Name, Id];
  for (Contact c : todosContactos) {
    if (!contactosDe.containsKey(c.AccountId)) { contactosDe.put(c.AccountId, new List<Contact>()); }
    contactosDe.get(c.AccountId).add(c);
  }
  Set<Id> usados = new Set<Id>();
  Set<Id> contactosMudados = new Set<Id>();
  List<Contact> contactosNovos = new List<Contact>();
  Map<String, String> renomeado = new Map<String, String>();
  for (Object o : contactosT) {
    Map<String, Object> t = (Map<String, Object>) o;
    String nome = (String) t.get('nome');
    Account conta = contaDe.get((String) t.get('conta_k'));
    String substitui = (String) t.get('substitui');
    List<String> partes = nome.split(' ');
    String primeiro = partes[0];
    String resto = nome.substring(primeiro.length() + 1);
    Contact achado;
    for (Integer rodada = 0; rodada < 2 && achado == null; rodada++) {
      for (Contact c : contactosDe.containsKey(conta.Id) ? contactosDe.get(conta.Id) : new List<Contact>()) {
        String cn = (c.FirstName == null ? '' : c.FirstName + ' ') + c.LastName;
        if (!usados.contains(c.Id) && cn == (rodada == 0 ? nome : substitui)) { achado = c; break; }
      }
    }
    Object tel = ((Map<String, Object>) dadosDe.get((String) t.get('conta_k'))).get('telefone');
    Map<String, Object> quer = new Map<String, Object>{
      'FirstName' => primeiro, 'LastName' => resto, 'Title' => t.get('cargo'), 'Phone' => tel, 'MobilePhone' => null
    };
    if (achado == null) {
      Contact novo = new Contact(AccountId = conta.Id);
      for (String f : quer.keySet()) { novo.put(f, quer.get(f)); }
      contactosNovos.add(novo);
    } else {
      usados.add(achado.Id);
      Boolean mud = false;
      for (String f : quer.keySet()) { if (achado.get(f) != quer.get(f)) { achado.put(f, quer.get(f)); mud = true; } }
      if (mud) { contactosMudados.add(achado.Id); }
    }
    if (substitui != null) { renomeado.put(substitui, nome); }
  }

  List<Lead> leads = [SELECT Id, FirstName, LastName, Email, CreatedDate, ConvertedOpportunityId, ConvertedOpportunity.IsClosed FROM Lead WHERE IsConverted = TRUE];
  Map<Id, String> leadNome = new Map<Id, String>();
  for (Lead l : leads) {
    String antigoNome = (l.FirstName == null ? '' : l.FirstName + ' ') + l.LastName;
    leadNome.put(l.Id, renomeado.containsKey(antigoNome) ? renomeado.get(antigoNome) : antigoNome);
  }

  // ---- 4. emails
  Map<String, String> atrib = new Map<String, String>();
  List<String> chaves = new List<String>();
  Map<String, SObject> registo = new Map<String, SObject>();
  Map<String, String> nomeDe = new Map<String, String>();
  Integer seq = 0;
  for (Account a : pessoaDe.values()) {
    String ch = '0|' + a.Name + '|' + a.Id;
    chaves.add(ch); registo.put(ch, a); nomeDe.put(ch, a.Name);
  }
  for (Contact c : todosContactos) {
    String cn = (c.FirstName == null ? '' : c.FirstName + ' ') + c.LastName;
    String ch = '1|' + cn + '|' + c.Id;
    chaves.add(ch); registo.put(ch, c); nomeDe.put(ch, cn);
  }
  for (Contact c : contactosNovos) {
    String cn = c.FirstName + ' ' + c.LastName;
    String ch = '1|' + cn + '|N' + (100 + seq++);
    chaves.add(ch); registo.put(ch, c); nomeDe.put(ch, cn);
  }
  for (Lead l : leads) {
    String ch = '2|' + leadNome.get(l.Id) + '|' + String.valueOf(l.CreatedDate) + '|' + l.Id;
    chaves.add(ch); registo.put(ch, l); nomeDe.put(ch, leadNome.get(l.Id));
  }
  chaves.sort();
  Set<Id> leadsAMudar = new Set<Id>();
  Map<Id, String> emailAntes = new Map<Id, String>();
  for (Lead l : leads) { emailAntes.put(l.Id, l.Email); }
  for (String ch : chaves) {
    List<String> pt = nomeDe.get(ch).toLowerCase().trim().split(' ');
    List<String> duas = new List<String>{ pt[0], pt[pt.size() - 1] };
    for (Integer j = 0; j < 2; j++) {
      String limpo = '';
      for (Integer i = 0; i < duas[j].length(); i++) {
        String x = duas[j].substring(i, i + 1);
        Integer p = fonteA.indexOf(x);
        if (p >= 0) { x = fonteB.substring(p, p + 1); }
        if (x >= 'a' && x <= 'z') { limpo += x; }
      }
      duas[j] = limpo;
    }
    String base = duas[0] + '.' + duas[1];
    SObject r = registo.get(ch);
    String campo = r instanceof Account ? 'PersonEmail' : 'Email';
    String atual = ((String) r.get(campo)) == null ? null : ((String) r.get(campo)).toLowerCase();
    String escolhido;
    if (atual != null && atual.endsWith(DOMINIO) && !atrib.containsKey(atual)) {
      String miolo = atual.substring(0, atual.length() - DOMINIO.length());
      if (miolo == base || (miolo.startsWith(base + '.') && miolo.substring(base.length() + 1).isNumeric())) { escolhido = atual; }
    }
    for (Integer n = 1; escolhido == null; n++) {
      String cand = base + (n == 1 ? '' : '.' + n) + DOMINIO;
      if (!atrib.containsKey(cand)) { escolhido = cand; }
    }
    atrib.put(escolhido, ch);
    if (r.get(campo) != escolhido) {
      r.put(campo, escolhido);
      if (r instanceof Account) { pessoasIds.add(r.Id); }
      if (r instanceof Contact && r.Id != null) { contactosMudados.add(r.Id); }
      if (r instanceof Lead) { leadsAMudar.add(r.Id); }
    }
  }
  List<Contact> contactosUpd = new List<Contact>();
  for (Contact c : todosContactos) {
    if (contactosMudados.contains(c.Id)) { contactosUpd.add(c); }
    else if (!usados.contains(c.Id)) { resumo.add('AVISO: contacto "' + c.LastName + '" fora da tabela; só o email muda.'); }
  }
  List<Lead> leadsUpd = new List<Lead>();
  for (Lead l : leads) { if (leadsAMudar.contains(l.Id)) { leadsUpd.add(l); } }

  // ---- 5. closed deals
  passo = 'negócios fechados';
  Map<String, String> renegocio = new Map<String, String>();
  for (Object o : negociosT) { Map<String, Object> n = (Map<String, Object>) o; renegocio.put((String) n.get('antigo'), (String) n.get('novo')); }
  List<Opportunity> negociosUpd = new List<Opportunity>();
  Integer negociosCertos = 0;
  for (Opportunity op : [SELECT Id, Name, IsClosed FROM Opportunity WHERE IsClosed = TRUE OR Name IN :renegocio.keySet()]) {
    if (renegocio.containsKey(op.Name)) {
      if (!op.IsClosed) { resumo.add('AVISO: negócio aberto "' + op.Name + '" com nome antigo (passo 0).'); continue; }
      op.Name = renegocio.get(op.Name);
      negociosUpd.add(op);
      continue;
    }
    if (renegocio.values().contains(op.Name)) { negociosCertos++; continue; }
    Boolean suspeito = op.Name.endsWith('-');
    for (Object p : (List<Object>) textos.get('prefixos_antigos')) { if (op.Name.startsWith((String) p)) { suspeito = true; } }
    if (suspeito) { resumo.add('AVISO: negócio fechado "' + op.Name + '" com nome antigo fora da tabela.'); }
  }
  List<String> deL = new List<String>();
  List<String> paraL = new List<String>();
  for (String ant : renegocio.keySet()) { deL.add('Proposta — ' + ant); paraL.add('Proposta — ' + renegocio.get(ant)); }
  for (Object o : (List<Object>) textos.get('substituicoes')) { Map<String, Object> m = (Map<String, Object>) o; deL.add((String) m.get('de')); paraL.add((String) m.get('para')); }
  List<SObject> textosUpd = new List<SObject>();
  List<SObject> candidatos = new List<SObject>();
  candidatos.addAll([SELECT Id, Name FROM Quote WHERE Opportunity.IsClosed = TRUE]);
  candidatos.addAll([SELECT Id, Name FROM ServiceContract]);
  for (SObject s : candidatos) {
    String nm = (String) s.get('Name');
    for (Integer i = 0; i < deL.size(); i++) { nm = nm.replace(deL[i], paraL[i]); }
    if (nm != (String) s.get('Name')) { s.put('Name', nm); textosUpd.add(s); }
  }

  // ---- 6. write
  passo = 'gravar';
  if (!contasMudar.isEmpty()) { update contasMudar; }
  List<Account> pessoasMudar = new List<Account>();
  for (Account a : pessoaDe.values()) {
    if (pessoasIds.contains(a.Id)) {   // fresh object: a queried one would also send the read-only Name
      pessoasMudar.add(new Account(Id = a.Id, NIF__c = a.NIF__c, PersonEmail = a.PersonEmail, PersonMailingStreet = a.PersonMailingStreet,
        PersonMailingPostalCode = a.PersonMailingPostalCode, PersonMailingCity = a.PersonMailingCity, PersonMailingCountry = a.PersonMailingCountry));
    }
  }
  if (!pessoasMudar.isEmpty()) { update pessoasMudar; }
  if (!contactosUpd.isEmpty()) { update contactosUpd; }
  if (!contactosNovos.isEmpty()) { insert contactosNovos; }
  resumo.add('Contas de empresa: ' + contasMudar.size() + ' atualizadas / ' + (contaDe.size() - contasMudar.size()) + ' já certas.');
  resumo.add('Contas pessoais: ' + pessoasMudar.size() + ' atualizadas / ' + (pessoaDe.size() - pessoasMudar.size()) + ' já certas.');
  resumo.add('Contactos: ' + contactosUpd.size() + ' atualizados, ' + contactosNovos.size() + ' criados / ' + (todosContactos.size() - contactosUpd.size()) + ' já certos.');

  Integer leadsOk = 0;
  if (!leadsUpd.isEmpty()) {
    List<Database.SaveResult> rs = Database.update(leadsUpd, false);
    List<Lead> apagar = new List<Lead>();
    for (Integer i = 0; i < rs.size(); i++) {
      if (rs[i].isSuccess()) { leadsOk++; continue; }
      Lead l = leadsUpd[i];
      if (rs[i].getErrors()[0].getStatusCode() != StatusCode.CANNOT_UPDATE_CONVERTED_LEAD) {
        resumo.add('AVISO: lead ' + l.Id + ' mantido: ' + rs[i].getErrors()[0].getMessage());
      } else if (l.ConvertedOpportunity != null && l.ConvertedOpportunity.IsClosed == true) {
        resumo.add('EXCECAO: lead convertido de negócio fechado mantém ' + emailAntes.get(l.Id) + ' (só leitura)');
      } else { apagar.add(l); }
    }
    if (!apagar.isEmpty()) {
      List<Database.DeleteResult> ds = Database.delete(apagar, false);
      Integer apagados = 0;
      for (Integer i = 0; i < ds.size(); i++) {
        if (ds[i].isSuccess()) { apagados++; } else { resumo.add('AVISO: lead convertido ' + apagar[i].Id + ' não apagado: ' + ds[i].getErrors()[0].getMessage()); }
      }
      resumo.add('Leads convertidos não editáveis, sem negócio fechado: ' + apagados + ' apagados.');
    }
  }
  resumo.add('Leads convertidos: ' + leadsOk + ' atualizados / ' + (leads.size() - leadsUpd.size()) + ' já certos.');

  Integer negociosOk = 0;
  if (!negociosUpd.isEmpty()) {
    List<Database.SaveResult> rs = Database.update(negociosUpd, false);
    for (Integer i = 0; i < rs.size(); i++) {
      if (rs[i].isSuccess()) { negociosOk++; } else { resumo.add('AVISO: negócio "' + negociosUpd[i].Name + '" não renomeado: ' + rs[i].getErrors()[0].getMessage()); }
    }
  }
  resumo.add('Negócios fechados renomeados: ' + negociosOk + ' / ' + negociosCertos + ' já certos.');
  Integer textosOk = 0;
  if (!textosUpd.isEmpty()) {
    List<Database.SaveResult> rs = Database.update(textosUpd, false);
    for (Integer i = 0; i < rs.size(); i++) {
      if (rs[i].isSuccess()) { textosOk++; } else { resumo.add('AVISO: "' + textosUpd[i].get('Name') + '" não renomeado: ' + rs[i].getErrors()[0].getMessage()); }
    }
  }
  resumo.add('Propostas e contratos de serviço fechados renomeados: ' + textosOk + '.');
  resumo.add('LIMITES gravar: SOQL ' + Limits.getQueries() + '/100 DML ' + Limits.getDmlStatements() + '/150 CPU ' + Limits.getCpuTime());
} catch (Exception e) {
  resumo.add('ERRO [' + passo + '] ' + e.getTypeName() + ': ' + e.getMessage() + ' (linha ' + e.getLineNumber() + ')');
  Database.rollback(sp);
  System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
  return;
}
if (SIMULAR) { Database.rollback(sp); }
resumo.add(SIMULAR ? 'SIMULAR = true: tudo anulado (rollback).' : 'SIMULAR = false: gravado.');
System.debug(LoggingLevel.ERROR, 'RESULT ' + String.join(resumo, '\n'));
