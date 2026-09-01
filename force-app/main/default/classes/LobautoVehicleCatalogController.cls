/**
 * Supplies the Lobauto Experience Cloud vehicle catalogue (lobautoVehicleCatalog
 * LWC, plus the lobautoFleetPage / lobautoStandPage wrappers) with the list of
 * sellable vehicles held as Product2 records.
 *
 * Only actual vehicles are returned: Product2 rows without a Mercedes model
 * series (S_rie_Modelo_Mercedes__c) are spare parts / labour / consumables
 * (ProductCode SRV-*) and are always filtered out.
 *
 * The `filter` argument selects the audience:
 *   - 'b2c' / 'stand'            -> passenger cars only (record type Ligeiro)
 *   - 'fleet' / 'frotas' / 'all' -> every vehicle (cars + vans + trucks)
 *   - an exact RecordType DeveloperName -> just that record type
 * Anything unrecognised falls back to every vehicle.
 *
 * The org is a Developer Edition with a tiny file-storage quota, so vehicle
 * photos are never stored in Salesforce: each Product2 carries an external image
 * link in Imagem_URL__c (falling back to the standard DisplayUrl field). When
 * both are blank the LWC renders a generated placeholder.
 *
 * Guest / member access: the site's user profile or permission set needs Read on
 * Product2, field-level Read on every field selected below, and Apex class access
 * to this class - the same setup that LobautoNavigationController relies on.
 */
public with sharing class LobautoVehicleCatalogController {
    private static final Set<String> ALL_VEHICLE_RT = new Set<String>{
        'Ligeiro',
        'Comercial_Ligeiro',
        'Comercial_Pesado'
    };

    @AuraEnabled(cacheable=true)
    public static List<VehicleDTO> getVehicles(String filter) {
        Set<String> types = resolveRecordTypes(filter);

        List<Product2> records = [
            SELECT
                Id,
                Name,
                ProductCode,
                Family,
                DisplayUrl,
                Imagem_URL__c,
                S_rie_Modelo_Mercedes__c,
                Segmento__c,
                Combust_vel__c,
                Transmiss_o__c,
                Tra_o__c,
                Tipo_de_Carro_aria__c,
                Pot_ncia_cv__c,
                Preco_PVP_Fabrica__c,
                Ano_do_Modelo__c,
                N_de_Lugares__c,
                N_de_Portas__c,
                Emiss_es_CO2_g_km__c,
                Consumo_Combinado_l_100km__c,
                Garantia_meses__c,
                RecordType.DeveloperName
            FROM Product2
            WHERE IsActive = TRUE AND S_rie_Modelo_Mercedes__c != NULL AND RecordType.DeveloperName IN :types
            ORDER BY Name
            LIMIT 2000
        ];

        // Silently drop fields the running user cannot read rather than throwing,
        // so a half-configured site still renders something useful.
        SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, records);

        List<VehicleDTO> result = new List<VehicleDTO>();
        for (Product2 p : (List<Product2>) decision.getRecords()) {
            result.add(new VehicleDTO(p));
        }
        return result;
    }

    /**
     * Type-ahead search for the navbar. Matches the term against the vehicle
     * name, model series and segment; returns a short list of suggestions.
     * Maintenance materials are excluded, same as getVehicles.
     */
    @AuraEnabled(cacheable=true)
    public static List<Suggestion> searchVehicles(String term) {
        String trimmed = term == null ? '' : term.trim();
        if (trimmed.length() < 2) {
            return new List<Suggestion>();
        }
        String pattern = '%' + escapeLikeWildcards(trimmed) + '%';

        List<Product2> rows = [
            SELECT Id, Name, S_rie_Modelo_Mercedes__c, Segmento__c
            FROM Product2
            WHERE
                IsActive = TRUE
                AND S_rie_Modelo_Mercedes__c != NULL
                AND RecordType.DeveloperName IN :ALL_VEHICLE_RT
                AND (Name LIKE :pattern
                OR S_rie_Modelo_Mercedes__c LIKE :pattern
                OR Segmento__c LIKE :pattern)
            ORDER BY Name
            LIMIT 8
        ];

        SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, rows);

        List<Suggestion> results = new List<Suggestion>();
        for (Product2 p : (List<Product2>) decision.getRecords()) {
            Suggestion s = new Suggestion();
            s.id = p.Id;
            s.label = p.Name;
            s.sublabel = String.isNotBlank(p.Segmento__c) ? p.Segmento__c : p.S_rie_Modelo_Mercedes__c;
            results.add(s);
        }
        return results;
    }

    /**
     * Escapes the SOQL LIKE wildcards so the term is matched literally: without
     * this, someone typing "%" or "_" would silently match every vehicle.
     */
    @TestVisible
    private static String escapeLikeWildcards(String value) {
        return value.replace('\\', '\\\\').replace('%', '\\%').replace('_', '\\_');
    }

    public class Suggestion {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String sublabel;
    }

    /** Resolves the audience/record-type filter to a non-empty set of record types. */
    @TestVisible
    private static Set<String> resolveRecordTypes(String filter) {
        String audience = filter == null ? '' : filter.trim();

        // An exact RecordType DeveloperName wins: it is case-sensitive, so it is
        // compared before the audience keywords are lower-cased.
        if (ALL_VEHICLE_RT.contains(audience)) {
            return new Set<String>{ audience };
        }
        if (audience.toLowerCase() == 'b2c' || audience.toLowerCase() == 'stand') {
            return new Set<String>{ 'Ligeiro' };
        }
        // 'fleet', 'frotas', 'all', 'todos', blank or anything unknown.
        return ALL_VEHICLE_RT;
    }

    public class VehicleDTO {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String name;
        @AuraEnabled
        public String productCode;
        @AuraEnabled
        public String modelo;
        @AuraEnabled
        public String segmento;
        @AuraEnabled
        public String carrocaria;
        @AuraEnabled
        public String combustivel;
        @AuraEnabled
        public String transmissao;
        @AuraEnabled
        public String tracao;
        @AuraEnabled
        public Decimal potenciaCv;
        @AuraEnabled
        public Decimal precoPvp;
        @AuraEnabled
        public Integer anoModelo;
        @AuraEnabled
        public Integer lugares;
        @AuraEnabled
        public String portas;
        @AuraEnabled
        public Decimal emissoesCo2;
        @AuraEnabled
        public Decimal consumo;
        @AuraEnabled
        public Integer garantiaMeses;
        @AuraEnabled
        public String imageUrl;
        @AuraEnabled
        public String recordType;
        @AuraEnabled
        public String vehicleType;

        public VehicleDTO() {
        }

        public VehicleDTO(Product2 p) {
            this.id = p.Id;
            this.name = p.Name;
            this.productCode = p.ProductCode;
            this.modelo = p.S_rie_Modelo_Mercedes__c;
            this.segmento = p.Segmento__c;
            this.carrocaria = p.Tipo_de_Carro_aria__c;
            this.combustivel = p.Combust_vel__c;
            this.transmissao = p.Transmiss_o__c;
            this.tracao = p.Tra_o__c;
            this.potenciaCv = p.Pot_ncia_cv__c;
            this.precoPvp = p.Preco_PVP_Fabrica__c;
            this.anoModelo = p.Ano_do_Modelo__c == null ? null : p.Ano_do_Modelo__c.intValue();
            this.lugares = p.N_de_Lugares__c == null ? null : p.N_de_Lugares__c.intValue();
            this.portas = p.N_de_Portas__c;
            this.emissoesCo2 = p.Emiss_es_CO2_g_km__c;
            this.consumo = p.Consumo_Combinado_l_100km__c;
            this.garantiaMeses = p.Garantia_meses__c == null ? null : p.Garantia_meses__c.intValue();
            this.imageUrl = String.isNotBlank(p.Imagem_URL__c) ? p.Imagem_URL__c : p.DisplayUrl;
            this.recordType = p.RecordType == null ? null : p.RecordType.DeveloperName;
            this.vehicleType = toVehicleType(this.recordType);
        }
    }

    /** Maps the Product2 record type onto the three silhouettes the LWC draws. */
    @TestVisible
    private static String toVehicleType(String recordTypeName) {
        if (recordTypeName == 'Comercial_Pesado') {
            return 'truck';
        }
        if (recordTypeName == 'Comercial_Ligeiro') {
            return 'van';
        }
        return 'car';
    }
}
