/**
 * Da ao separador Catalogo (componente lobautoProductExplorer) a lista dos
 * produtos activos, cada um com o seu preco no Standard Price Book.
 *
 * So carrega os dados. Os filtros correm no browser, dentro do componente,
 * porque o catalogo e pequeno (47 produtos em Setembro de 2026).
 *
 * O preco e o do Standard Price Book porque e o unico que todos os produtos
 * tem: o PVP de fabrica so existe nas viaturas.
 *
 * A consulta corre WITH USER_MODE, com as permissoes de quem esta a ver. Por
 * isso so pede campos que o conjunto de permissoes Vendas Base deixa ler: um
 * campo que o comercial nao possa ler faz a consulta inteira falhar. O teste
 * que corre como a comercial B2C apanha isso antes do deploy.
 */
public with sharing class LobautoProductExplorerController {
    // As familias que sao viaturas. As pecas e os planos tambem estao no tipo
    // de registo Ligeiro, por isso e a familia que separa uma coisa da outra.
    private static final Set<String> FAMILIAS_DE_VIATURAS = new Set<String>{
        'Mercedes-Benz Cars',
        'Mercedes-Benz Vans',
        'Mercedes-Benz Trucks'
    };

    @AuraEnabled(cacheable=true)
    public static List<ProductDTO> getProducts() {
        List<Product2> produtos = [
            SELECT
                Id,
                Name,
                ProductCode,
                Family,
                ImagemURL__c,
                SerieModeloMercedes__c,
                Segmento__c,
                Combustivel__c,
                Transmissao__c,
                PotenciaCv__c,
                AnoDoModelo__c,
                RecordType.Name,
                (SELECT UnitPrice FROM PricebookEntries WHERE Pricebook2.IsStandard = TRUE AND IsActive = TRUE LIMIT 1)
            FROM Product2
            WHERE IsActive = TRUE
            WITH USER_MODE
            ORDER BY Family, Name
            LIMIT 2000
        ];

        List<ProductDTO> resultado = new List<ProductDTO>();
        for (Product2 produto : produtos) {
            resultado.add(new ProductDTO(produto));
        }
        return resultado;
    }

    /** O preco no Standard Price Book, ou null quando o produto nao o tem. */
    private static Decimal precoStandard(Product2 produto) {
        if (produto.PricebookEntries.isEmpty()) {
            return null;
        }
        return produto.PricebookEntries[0].UnitPrice;
    }

    /** Um produto, tal como o componente o recebe. */
    public class ProductDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String productCode;
        @AuraEnabled
        public String family;
        @AuraEnabled
        public String imageUrl;
        @AuraEnabled
        public Decimal price;
        @AuraEnabled
        public Boolean isVehicle;
        @AuraEnabled
        public String tipoDeViatura;
        @AuraEnabled
        public String serie;
        @AuraEnabled
        public String segmento;
        @AuraEnabled
        public String combustivel;
        @AuraEnabled
        public String transmissao;
        @AuraEnabled
        public Decimal potenciaCv;
        @AuraEnabled
        public Integer anoModelo;

        public ProductDTO(Product2 produto) {
            this.id = produto.Id;
            this.name = produto.Name;
            this.productCode = produto.ProductCode;
            this.family = produto.Family;
            this.imageUrl = produto.ImagemURL__c;
            this.price = precoStandard(produto);
            this.isVehicle = FAMILIAS_DE_VIATURAS.contains(produto.Family);

            // O tipo de registo so diz algo nas viaturas: as pecas e os planos
            // tambem estao no tipo Ligeiro.
            if (this.isVehicle && produto.RecordType != null) {
                this.tipoDeViatura = produto.RecordType.Name;
            }

            this.serie = produto.SerieModeloMercedes__c;
            this.segmento = produto.Segmento__c;
            this.combustivel = produto.Combustivel__c;
            this.transmissao = produto.Transmissao__c;
            this.potenciaCv = produto.PotenciaCv__c;
            if (produto.AnoDoModelo__c != null) {
                this.anoModelo = produto.AnoDoModelo__c.intValue();
            }
        }
    }
}
