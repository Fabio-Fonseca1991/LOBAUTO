/**
 * Supplies the Lobauto Experience Cloud vehicle catalogue (lobautoVehicleCatalog
 * LWC, plus the lobautoFleetPage / lobautoStandPage wrappers) with the list of
 * sellable vehicles held as Product2 records.
 *
 * Only actual vehicles are returned: Product2 rows without a Mercedes model
 * series (SerieModeloMercedes__c) are spare parts / labour / consumables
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
 * link in ImagemURL__c (falling back to the standard DisplayUrl field). When
 * both are blank the LWC renders a generated placeholder.
 *
 * Guest / member access: the site's user profile or permission set needs Read on
 * Product2, field-level Read on every field selected below, and Apex class access
 * to this class.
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
                ImagemURL__c,
                SerieModeloMercedes__c,
                Segmento__c,
                Combustivel__c,
                Transmissao__c,
                Tracao__c,
                TipoDeCarrocaria__c,
                PotenciaCv__c,
                PrecoPVPFabrica__c,
                AnoDoModelo__c,
                NumeroDeLugares__c,
                NumeroDePortas__c,
                EmissoesCO2GKm__c,
                ConsumoCombinadoL100km__c,
                GarantiaMeses__c,
                ViaturasEmStock__c,
                RecordType.DeveloperName
            FROM Product2
            WHERE IsActive = TRUE AND SerieModeloMercedes__c != NULL AND RecordType.DeveloperName IN :types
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
            SELECT Id, Name, SerieModeloMercedes__c, Segmento__c
            FROM Product2
            WHERE
                IsActive = TRUE
                AND SerieModeloMercedes__c != NULL
                AND RecordType.DeveloperName IN :ALL_VEHICLE_RT
                AND (Name LIKE :pattern
                OR SerieModeloMercedes__c LIKE :pattern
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
            s.sublabel = String.isNotBlank(p.Segmento__c) ? p.Segmento__c : p.SerieModeloMercedes__c;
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
        /** Quantas viaturas do modelo estao em stock (0 = por encomenda). */
        @AuraEnabled
        public Integer emStock;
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
            this.modelo = p.SerieModeloMercedes__c;
            this.segmento = p.Segmento__c;
            this.carrocaria = p.TipoDeCarrocaria__c;
            this.combustivel = p.Combustivel__c;
            this.transmissao = p.Transmissao__c;
            this.tracao = p.Tracao__c;
            this.potenciaCv = p.PotenciaCv__c;
            this.precoPvp = p.PrecoPVPFabrica__c;
            this.anoModelo = p.AnoDoModelo__c == null ? null : p.AnoDoModelo__c.intValue();
            this.lugares = p.NumeroDeLugares__c == null ? null : p.NumeroDeLugares__c.intValue();
            this.portas = p.NumeroDePortas__c;
            this.emissoesCo2 = p.EmissoesCO2GKm__c;
            this.consumo = p.ConsumoCombinadoL100km__c;
            this.garantiaMeses = p.GarantiaMeses__c == null ? null : p.GarantiaMeses__c.intValue();
            this.emStock = p.ViaturasEmStock__c == null ? 0 : p.ViaturasEmStock__c.intValue();
            this.imageUrl = String.isNotBlank(p.ImagemURL__c) ? p.ImagemURL__c : p.DisplayUrl;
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
