// Passa para o Fábio Fonseca tudo o que era da Flávia Barros (utilizadora inactiva): contas de particulares (os
// contactos seguem a conta), negócios, leads, tarefas, eventos e o contrato de serviço.
// Pedido pelo Fábio em 24 de novembro de 2026. A lista do que mudou está em donos-flavia-para-fabio-2026-11-24.json,
// ao lado deste ficheiro: é com ela que se desfaz.
// Cada registo grava-se por si (allOrNone = false): um que a org recuse não impede os outros, e fica no relatório.

Id de = [SELECT Id FROM User WHERE Username = 'flaviabarros@lobauto.pt.dev' LIMIT 1].Id;
Id para = [SELECT Id FROM User WHERE Username = 'fabio@lobauto.com' AND IsActive = TRUE LIMIT 1].Id;

List<String> relatorio = new List<String>();
// As contas primeiro: numa conta de particular o contacto muda de dono com ela.
for (String objeto : new List<String>{ 'Account', 'Opportunity', 'Lead', 'Task', 'Event', 'ServiceContract', 'Contact' }) {
    String filtro = objeto == 'Lead' ? ' AND IsConverted = FALSE' : '';
    List<SObject> registos = Database.query('SELECT Id FROM ' + objeto + ' WHERE OwnerId = :de' + filtro);
    for (SObject registo : registos) {
        registo.put('OwnerId', para);
    }
    Integer feitos = 0;
    List<String> recusados = new List<String>();
    List<Database.SaveResult> resultados = Database.update(registos, false);
    for (Integer i = 0; i < resultados.size(); i++) {
        if (resultados[i].isSuccess()) {
            feitos++;
        } else {
            recusados.add(registos[i].Id + ': ' + resultados[i].getErrors()[0].getMessage());
        }
    }
    relatorio.add(objeto + ' mudados=' + feitos + ' recusados=' + recusados.size() + (recusados.isEmpty() ? '' : ' | ' + String.join(recusados, ' || ')));
}
System.debug(LoggingLevel.ERROR, 'DONOS ' + String.join(relatorio, '\nDONOS '));
