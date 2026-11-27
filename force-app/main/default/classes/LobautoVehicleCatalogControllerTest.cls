@IsTest
private class LobautoVehicleCatalogControllerTest {
    private static Id recordTypeId(String developerName) {
        return Product2.SObjectType.getDescribe()
            .getRecordTypeInfosByDeveloperName()
            .get(developerName)
            .getRecordTypeId();
    }

    @TestSetup
    static void seed() {
        // Image fields (ImagemURL__c / DisplayUrl) are intentionally NOT written
        // through DML here: when this class is deployed together with the new
        // ImagemURL__c field the running user may not yet hold field-level
        // access to it, which makes an all-or-none insert fail. The image
        // coalescing logic is covered by the in-memory unit test below instead.
        List<Product2> records = new List<Product2>();

        records.add(
            new Product2(
                Name = 'Mercedes-Benz C 220 d',
                RecordTypeId = recordTypeId('Ligeiro'),
                IsActive = true,
                ProductCode = 'C220D',
                SerieModeloMercedes__c = 'Classe C',
                Segmento__c = 'Sedan',
                Combustivel__c = 'Diesel',
                Transmissao__c = 'Automática',
                Tracao__c = 'Traseira',
                PotenciaCv__c = 200,
                PrecoPVPFabrica__c = 52000,
                AnoDoModelo__c = 2025,
                NumeroDeLugares__c = 5,
                NumeroDePortas__c = '4',
                EmissoesCO2GKm__c = 128,
                ConsumoCombinadoL100km__c = 4.9,
                GarantiaMeses__c = 24,
                ViaturasEmStock__c = 3
            )
        );

        records.add(
            new Product2(
                Name = 'Mercedes-Benz Vito Tourer',
                RecordTypeId = recordTypeId('Comercial_Ligeiro'),
                IsActive = true,
                SerieModeloMercedes__c = 'Vito',
                Combustivel__c = 'Diesel',
                PotenciaCv__c = 163,
                PrecoPVPFabrica__c = 48000,
                AnoDoModelo__c = 2024
            )
        );

        records.add(
            new Product2(
                Name = 'Mercedes-Benz Actros 1845',
                RecordTypeId = recordTypeId('Comercial_Pesado'),
                IsActive = true,
                SerieModeloMercedes__c = 'Actros',
                TipoDeCarrocaria__c = 'Caixa Aberta',
                Combustivel__c = 'Diesel',
                PotenciaCv__c = 449,
                PrecoPVPFabrica__c = 110000,
                AnoDoModelo__c = 2023
            )
        );

        // Inactive car -> must never be returned.
        records.add(
            new Product2(
                Name = 'Mercedes-Benz A 180 (descontinuado)',
                RecordTypeId = recordTypeId('Ligeiro'),
                IsActive = false,
                SerieModeloMercedes__c = 'Classe A',
                PrecoPVPFabrica__c = 34000
            )
        );

        // Maintenance material (no model series) -> must be excluded even though
        // it sits on the Ligeiro record type, like the real SRV-* rows.
        records.add(
            new Product2(
                Name = 'Kit de revisão - comercial ligeiro',
                RecordTypeId = recordTypeId('Ligeiro'),
                IsActive = true,
                ProductCode = 'SRV-099'
            )
        );

        insert records;
    }

    @IsTest
    static void returnsOnlyActiveVehiclesExcludingMaterials() {
        Test.startTest();
        List<LobautoVehicleCatalogController.VehicleDTO> rows = LobautoVehicleCatalogController.getVehicles(null);
        Test.stopTest();

        System.assertEquals(3, rows.size(), 'Three active vehicles; material and inactive car excluded');
        for (LobautoVehicleCatalogController.VehicleDTO row : rows) {
            System.assert(row.modelo != null, 'Every returned row is a real vehicle');
            System.assert(!row.name.startsWith('Kit'), 'Maintenance material leaked in');
        }
    }

    @IsTest
    static void fleetAndAllReturnEveryVehicle() {
        Test.startTest();
        Integer fleet = LobautoVehicleCatalogController.getVehicles('fleet').size();
        Integer all = LobautoVehicleCatalogController.getVehicles('all').size();
        Integer blank = LobautoVehicleCatalogController.getVehicles('').size();
        Test.stopTest();

        System.assertEquals(3, fleet, 'Fleet audience = cars + vans + trucks');
        System.assertEquals(3, all, '"all" = every vehicle');
        System.assertEquals(3, blank, 'blank = every vehicle');
    }

    @IsTest
    static void b2cReturnsPassengerCarsOnly() {
        Test.startTest();
        List<LobautoVehicleCatalogController.VehicleDTO> cars = LobautoVehicleCatalogController.getVehicles('b2c');
        Test.stopTest();

        System.assertEquals(1, cars.size(), 'Only the active Ligeiro car');
        System.assertEquals('Mercedes-Benz C 220 d', cars[0].name);
        System.assertEquals('car', cars[0].vehicleType);
    }

    @IsTest
    static void exactRecordTypeStillWorks() {
        Test.startTest();
        List<LobautoVehicleCatalogController.VehicleDTO> vans = LobautoVehicleCatalogController.getVehicles(
            'Comercial_Ligeiro'
        );
        Test.stopTest();

        System.assertEquals(1, vans.size());
        System.assertEquals('van', vans[0].vehicleType);
    }

    @IsTest
    static void mapsScalarFields() {
        Map<String, LobautoVehicleCatalogController.VehicleDTO> byName = new Map<String, LobautoVehicleCatalogController.VehicleDTO>();

        Test.startTest();
        for (LobautoVehicleCatalogController.VehicleDTO row : LobautoVehicleCatalogController.getVehicles('all')) {
            byName.put(row.name, row);
        }
        Test.stopTest();

        LobautoVehicleCatalogController.VehicleDTO car = byName.get('Mercedes-Benz C 220 d');
        System.assertEquals('Classe C', car.modelo);
        System.assertEquals('Sedan', car.segmento);
        System.assertEquals('Diesel', car.combustivel);
        System.assertEquals('Automática', car.transmissao);
        System.assertEquals(200, car.potenciaCv);
        System.assertEquals(52000, car.precoPvp);
        System.assertEquals(2025, car.anoModelo);
        System.assertEquals(5, car.lugares);
        System.assertEquals('4', car.portas);
        System.assertEquals(24, car.garantiaMeses);
        System.assertEquals(3, car.emStock, 'O site mostra quantas viaturas do modelo estao em stock');
        System.assertEquals(null, car.imageUrl, 'No image fields set -> null');

        LobautoVehicleCatalogController.VehicleDTO truck = byName.get('Mercedes-Benz Actros 1845');
        System.assertEquals('truck', truck.vehicleType);
        System.assertEquals('Caixa Aberta', truck.carrocaria);
    }

    @IsTest
    static void unknownFilterFallsBackToAllVehicles() {
        Test.startTest();
        List<LobautoVehicleCatalogController.VehicleDTO> rows = LobautoVehicleCatalogController.getVehicles(
            'Nao_Existe'
        );
        Test.stopTest();

        System.assertEquals(3, rows.size(), 'Unrecognised filter shows every vehicle rather than nothing');
    }

    @IsTest
    static void resolveRecordTypesMapsAudiences() {
        System.assertEquals(new Set<String>{ 'Ligeiro' }, LobautoVehicleCatalogController.resolveRecordTypes('b2c'));
        System.assertEquals(new Set<String>{ 'Ligeiro' }, LobautoVehicleCatalogController.resolveRecordTypes('STAND'));
        System.assertEquals(3, LobautoVehicleCatalogController.resolveRecordTypes('fleet').size());
        System.assertEquals(3, LobautoVehicleCatalogController.resolveRecordTypes(null).size());
        System.assertEquals(
            new Set<String>{ 'Comercial_Pesado' },
            LobautoVehicleCatalogController.resolveRecordTypes('Comercial_Pesado')
        );
    }

    @IsTest
    static void dtoCoalescesImageUrl() {
        Product2 withCustom = new Product2(
            Name = 'x',
            ImagemURL__c = 'https://img.example.com/custom.jpg',
            DisplayUrl = 'https://img.example.com/display.jpg'
        );
        Product2 withDisplayOnly = new Product2(Name = 'y', DisplayUrl = 'https://img.example.com/display.jpg');
        Product2 withNeither = new Product2(Name = 'z');

        System.assertEquals(
            'https://img.example.com/custom.jpg',
            new LobautoVehicleCatalogController.VehicleDTO(withCustom).imageUrl
        );
        System.assertEquals(
            'https://img.example.com/display.jpg',
            new LobautoVehicleCatalogController.VehicleDTO(withDisplayOnly).imageUrl
        );
        System.assertEquals(null, new LobautoVehicleCatalogController.VehicleDTO(withNeither).imageUrl);
    }

    @IsTest
    static void searchVehiclesMatchesNameModelAndSegment() {
        Test.startTest();
        List<LobautoVehicleCatalogController.Suggestion> byName = LobautoVehicleCatalogController.searchVehicles(
            'Actros'
        );
        List<LobautoVehicleCatalogController.Suggestion> bySegment = LobautoVehicleCatalogController.searchVehicles(
            'Sedan'
        );
        Test.stopTest();

        System.assertEquals(1, byName.size());
        System.assertEquals('Mercedes-Benz Actros 1845', byName[0].label);
        System.assertEquals(1, bySegment.size(), 'Matches the C 220 d by its Sedan segment');
        System.assertEquals('Mercedes-Benz C 220 d', bySegment[0].label);
    }

    @IsTest
    static void searchVehiclesIgnoresShortTermsAndMaterials() {
        Test.startTest();
        Integer shortTerm = LobautoVehicleCatalogController.searchVehicles('a').size();
        Integer blank = LobautoVehicleCatalogController.searchVehicles(null).size();
        List<LobautoVehicleCatalogController.Suggestion> kit = LobautoVehicleCatalogController.searchVehicles('Kit');
        Test.stopTest();

        System.assertEquals(0, shortTerm, 'Terms under 2 chars return nothing');
        System.assertEquals(0, blank);
        System.assertEquals(0, kit.size(), 'Maintenance material is not searchable');
    }

    @IsTest
    static void vehicleTypeHelperDefaultsToCar() {
        System.assertEquals('car', LobautoVehicleCatalogController.toVehicleType(null));
        System.assertEquals('car', LobautoVehicleCatalogController.toVehicleType('Ligeiro'));
        System.assertEquals('car', LobautoVehicleCatalogController.toVehicleType('Qualquer_Outro'));
        System.assertEquals('van', LobautoVehicleCatalogController.toVehicleType('Comercial_Ligeiro'));
        System.assertEquals('truck', LobautoVehicleCatalogController.toVehicleType('Comercial_Pesado'));
    }

    @IsTest
    static void escapesLikeWildcards() {
        // A term of only wildcards must not turn into a match-everything pattern.
        System.assertEquals('\\%', LobautoVehicleCatalogController.escapeLikeWildcards('%'), 'Percent is escaped');
        System.assertEquals('\\_', LobautoVehicleCatalogController.escapeLikeWildcards('_'), 'Underscore is escaped');
        System.assertEquals(
            'Actros',
            LobautoVehicleCatalogController.escapeLikeWildcards('Actros'),
            'Plain text is untouched'
        );
    }
}
