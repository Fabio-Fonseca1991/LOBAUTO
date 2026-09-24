/**
 * Da ao cartao "Modelo de interesse" da lead (LWC lobautoLeadModelStock) o
 * modelo que o cliente quer e as viaturas desse modelo que estao em stock.
 *
 * Uma viatura e um Asset: o modelo de catalogo dela e o Product2Id, e so conta
 * se o Estado de Stock for "Em Stock" (as reservadas e as vendidas ficam de fora).
 *
 * As consultas correm WITH USER_MODE, por isso so se pedem campos que a
 * comercial B2C pode ler: um campo que ela nao possa ler faz a consulta inteira
 * falhar. O teste que corre como ela e a guarda contra isso.
 */
public with sharing class LobautoModelStockController {
    private static final String EM_STOCK = 'Em Stock';

    @AuraEnabled(cacheable=true)
    public static ModelStock getModelStock(Id modelId) {
        if (modelId == null) {
            return null;
        }

        List<Product2> modelos = [
            SELECT Id, Name, ImagemURL__c, SerieModeloMercedes__c, Combustivel__c, PotenciaCv__c
            FROM Product2
            WHERE Id = :modelId
            WITH USER_MODE
        ];
        if (modelos.isEmpty()) {
            return null;
        }

        // Os novos primeiro (ordem da lista de valores da Condicao), e dentro de
        // cada condicao os mais baratos primeiro.
        List<Asset> viaturas = [
            SELECT Id, Name, Matricula__c, Condicao__c, CorExterior__c, Quilometragem__c, LocalizacaoStand__c, Price
            FROM Asset
            WHERE Product2Id = :modelId AND EstadoDeStock__c = :EM_STOCK
            WITH USER_MODE
            ORDER BY Condicao__c, Price
            LIMIT 50
        ];

        return new ModelStock(modelos[0], viaturas);
    }

    /** O modelo de interesse e as viaturas dele em stock. */
    public class ModelStock {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String imageUrl;
        @AuraEnabled
        public String serie;
        @AuraEnabled
        public String combustivel;
        @AuraEnabled
        public Decimal potenciaCv;
        @AuraEnabled
        public List<StockCar> cars = new List<StockCar>();

        public ModelStock(Product2 modelo, List<Asset> viaturas) {
            this.id = modelo.Id;
            this.name = modelo.Name;
            this.imageUrl = modelo.ImagemURL__c;
            this.serie = modelo.SerieModeloMercedes__c;
            this.combustivel = modelo.Combustivel__c;
            this.potenciaCv = modelo.PotenciaCv__c;
            for (Asset viatura : viaturas) {
                this.cars.add(new StockCar(viatura));
            }
        }
    }

    /** Uma viatura em stock, com o que o comercial precisa de ver na lista. */
    public class StockCar {
        @AuraEnabled
        public Id id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String matricula;
        @AuraEnabled
        public String condicao;
        @AuraEnabled
        public String corExterior;
        @AuraEnabled
        public Decimal quilometragem;
        @AuraEnabled
        public String localizacao;
        @AuraEnabled
        public Decimal price;

        public StockCar(Asset viatura) {
            this.id = viatura.Id;
            this.name = viatura.Name;
            this.matricula = viatura.Matricula__c;
            this.condicao = viatura.Condicao__c;
            this.corExterior = viatura.CorExterior__c;
            this.quilometragem = viatura.Quilometragem__c;
            this.localizacao = viatura.LocalizacaoStand__c;
            this.price = viatura.Price;
        }
    }
}
