// Cria a conta do fornecedor das encomendas a fabrica, "Mercedes-Benz Portugal", antes da primeira encomenda.
//
// Porque: a classe EncomendaAFabrica cria esta conta sozinha na primeira encomenda. Ate 24 de novembro criava-a
// como uma conta de empresa qualquer, e a regra de partilha "Contas Empresa para o Comercial B2B" dava ao comercial
// o direito de a editar, como se fosse um cliente. Com Type = Other fica fora dessa regra (como a conta do stock):
// o comercial ve a conta e a encomenda, mas nao as edita.
//
// Corre-se uma vez, como administrador:
//   sf apex run --file scripts/apex/criar-conta-do-fornecedor.apex --target-org LobautoOrg
// Pode correr-se outra vez sem estragar nada: se a conta ja existe, so lhe acerta o Type.

String nome = 'Mercedes-Benz Portugal';
List<Account> stock = [SELECT Id, OwnerId FROM Account WHERE Name = 'Lobauto — Stock' LIMIT 1];
if (stock.isEmpty()) {
    System.debug(LoggingLevel.ERROR, 'Falta a conta Lobauto — Stock: nada foi criado.');
} else {
    List<Account> existentes = [SELECT Id, Type FROM Account WHERE Name = :nome LIMIT 1];
    if (existentes.isEmpty()) {
        insert new Account(
            Name = nome,
            Type = 'Other',
            OwnerId = stock[0].OwnerId,
            RecordTypeId = Schema.SObjectType.Account.getRecordTypeInfosByDeveloperName()
                .get('Business_Account')
                .getRecordTypeId(),
            Description = 'A Mercedes-Benz, a quem a Lobauto encomenda as viaturas que faltam no stock.'
        );
        System.debug('Conta ' + nome + ' criada, com Type = Other e o dono da conta do stock.');
    } else if (existentes[0].Type != 'Other') {
        update new Account(Id = existentes[0].Id, Type = 'Other');
        System.debug('A conta ' + nome + ' ja existia: passou a Type = Other.');
    } else {
        System.debug('A conta ' + nome + ' ja existia com Type = Other: nada a fazer.');
    }
}
