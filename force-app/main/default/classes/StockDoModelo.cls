/**
 * Guarda em cada modelo (Product2) quantas viaturas dele estao em stock, para
 * a cotacao mostrar, linha a linha, o que ha em stock e o que falta
 * encomendar. Chamada pelo fluxo Contar_Stock_do_Modelo sempre que uma viatura
 * entra, muda de estado de stock ou muda de modelo.
 *
 * Conta todas as viaturas, tambem as que o utilizador que fez a mudanca nao
 * ve, por isso a classe e "without sharing" e le em modo de sistema. Apagar
 * uma viatura nao refaz a conta: as viaturas nao se apagam, vendem-se, e a
 * conta acerta-se na mudanca seguinte de uma viatura desse modelo.
 */
public without sharing class StockDoModelo {
    private static final String EM_STOCK = 'Em Stock';

    @InvocableMethod(
        label='Contar o stock do modelo'
        description='Volta a contar quantas viaturas de cada modelo estao em stock.'
    )
    public static void recontar(List<Id> modeloIds) {
        // Comeca tudo a zero: um modelo sem viaturas em stock nao aparece na contagem.
        Map<Id, Integer> emStock = new Map<Id, Integer>();
        for (Id modelo : modeloIds) {
            if (modelo != null) {
                emStock.put(modelo, 0);
            }
        }

        Set<Id> modelos = emStock.keySet();
        for (AggregateResult contagem : [
            SELECT Product2Id modelo, COUNT(Id) quantas
            FROM Asset
            WHERE Product2Id IN :modelos AND EstadoDeStock__c = :EM_STOCK
            WITH SYSTEM_MODE
            GROUP BY Product2Id
        ]) {
            emStock.put((Id) contagem.get('modelo'), (Integer) contagem.get('quantas'));
        }

        List<Product2> contados = new List<Product2>();
        for (Id modelo : emStock.keySet()) {
            contados.add(new Product2(Id = modelo, ViaturasEmStock__c = emStock.get(modelo)));
        }
        update as system contados;
    }
}
