// Poe uma fotografia em cada produto do catalogo (campo Imagem (URL), ImagemURL__c).
// O Catalogo e o site publico mostram a mesma fotografia.
//
// As fotografias estao no Unsplash (licenca Unsplash: uso gratuito, sem pedir
// autorizacao nem dar credito). A Org guarda so o link, por isso nao gasta
// espaco de ficheiros. Ao lado de cada link fica o autor, para referencia.
//
// Pode correr-se mais do que uma vez: volta a escrever os mesmos links.
// Correr com:
//   sf apex run --target-org LobautoOrg --file scripts/apex/definir-imagens-produtos.apex

// Codigo do produto -> link da fotografia.
Map<String, String> imagemPorCodigo = new Map<String, String>();

// Mercedes-Benz Cars
// Classe A 180 d (foto de Peter Plashkin)
imagemPorCodigo.put(
    'VLG-001',
    'https://images.unsplash.com/photo-1571224237891-bfb45fcf0920?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTZ8fG1lcmNlZGVzJTIwYy1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE3fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Classe B 200 (foto de JavyGo)
imagemPorCodigo.put(
    'VLG-002',
    'https://images.unsplash.com/photo-1627028412055-ad5c429acdc5?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjF8fG1lcmNlZGVzJTIwZ2xhfGVufDB8MHx8fDE3OTAyNTE4MTl8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Classe C 220 d (foto de Andre Ouellet)
imagemPorCodigo.put(
    'VLG-003',
    'https://images.unsplash.com/photo-1551836989-b4622a17a792?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTV8fG1lcmNlZGVzJTIwYy1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE3fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Classe C 300 e (foto de Kyle Bushnell)
imagemPorCodigo.put(
    'VLG-004',
    'https://images.unsplash.com/photo-1616932312541-3dbdd74f6c50?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8Mjd8fG1lcmNlZGVzJTIwYy1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE3fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Classe E 220 d (foto de Alexis AMZ DA CRUZ)
imagemPorCodigo.put(
    'VLG-005',
    'https://images.unsplash.com/photo-1623927932009-9d23724d77eb?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MzB8fG1lcmNlZGVzJTIwZS1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE3fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Classe S 450 d 4MATIC (foto de Dekler Ph)
imagemPorCodigo.put(
    'VLG-006',
    'https://images.unsplash.com/photo-1680446983373-853872fb667a?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTZ8fG1lcmNlZGVzJTIwYS1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE2fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// CLA 200 (foto de Philipp Katzenberger)
imagemPorCodigo.put(
    'VLG-007',
    'https://images.unsplash.com/photo-1565534271200-2b76c39be938?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MzB8fG1lcmNlZGVzJTIwYy1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE3fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// GLA 200 d (foto de Mr Dibo)
imagemPorCodigo.put(
    'VLG-008',
    'https://images.unsplash.com/photo-1651049413978-3f18a21a4771?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8M3x8bWVyY2VkZXMlMjBnbGF8ZW58MHwwfHx8MTc5MDI1MTgxOXww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// GLC 300 e 4MATIC (foto de Александр Бендус)
imagemPorCodigo.put(
    'VLG-009',
    'https://images.unsplash.com/photo-1684239725236-5f3b6e9f02c3?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjF8fG1lcmNlZGVzJTIwYy1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE3fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// GLE 350 de 4MATIC (foto de Dekler Ph)
imagemPorCodigo.put(
    'VLG-010',
    'https://images.unsplash.com/photo-1669221817458-63a3da4ddecb?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MzB8fG1lcmNlZGVzJTIwYS1jbGFzc3xlbnwwfDB8fHwxNzkwMjUxODE2fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);

// Mercedes-Benz Vans
// Citan 110 CDI Furgão Compacta (foto de Autotrader UK)
imagemPorCodigo.put(
    'VCL-001',
    'https://images.unsplash.com/photo-1768930744322-06994cb65a3b?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MXx8bWVyY2VkZXMlMjBjaXRhbnxlbnwwfDB8fHwxNzkwMjUxODIwfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Citan 112 CDI Furgão Longa (foto de Richard Stachmann)
imagemPorCodigo.put(
    'VCL-002',
    'https://images.unsplash.com/photo-1694715669993-ea0022b470f7?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjZ8fGRlbGl2ZXJ5JTIwdmFufGVufDB8MHx8fDE3OTAyNTIxMjJ8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Vito 114 CDI Furgão Longa (foto de Mikel Huarte)
imagemPorCodigo.put(
    'VCL-003',
    'https://images.unsplash.com/photo-1638313929075-07b292785dd7?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjN8fG1lcmNlZGVzJTIwdmFufGVufDB8MHx8fDE3OTAyNTE4MjJ8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Vito 116 CDI Furgão Extra-longa (foto de Emma Binder)
imagemPorCodigo.put(
    'VCL-004',
    'https://images.unsplash.com/photo-1651423364017-c279a170df72?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MXx8bWVyY2VkZXMlMjB2aXRvfGVufDB8MHx8fDE3OTAyNTE4MjF8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Vito 119 CDI 4MATIC Furgão (foto de Baptiste Buisson)
imagemPorCodigo.put(
    'VCL-005',
    'https://images.unsplash.com/photo-1628347496893-fa6ad6769952?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MXx8bWVyY2VkZXMlMjB2YW58ZW58MHwwfHx8MTc5MDI1MTgyMnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// eVito Furgão Longa (foto de Ye Massa)
imagemPorCodigo.put(
    'VCL-006',
    'https://images.unsplash.com/photo-1565340380388-6ecb7426fc63?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8Nnx8bWVyY2VkZXMlMjB2YW58ZW58MHwwfHx8MTc5MDI1MTgyMnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Sprinter 315 CDI Furgão L2H2 (foto de Mathias Reding)
imagemPorCodigo.put(
    'VCL-007',
    'https://images.unsplash.com/photo-1641199788912-9a7385a35c82?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8M3x8ZGVsaXZlcnklMjB2YW58ZW58MHwwfHx8MTc5MDI1MjEyMnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Sprinter 317 CDI Furgão L3H2 (foto de Negley Stockman)
imagemPorCodigo.put(
    'VCL-008',
    'https://images.unsplash.com/photo-1688619103602-35c5b27a6619?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8Mnx8bWVyY2VkZXMlMjBzcHJpbnRlcnxlbnwwfDB8fHwxNzkwMjUxODIxfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Sprinter 319 CDI Furgão L3H3 (foto de Negley Stockman)
imagemPorCodigo.put(
    'VCL-009',
    'https://images.unsplash.com/photo-1688619104878-1f5bc6293785?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8OHx8bWVyY2VkZXMlMjBzcHJpbnRlcnxlbnwwfDB8fHwxNzkwMjUxODIxfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// eSprinter Furgão L2H2 (foto de Jason Leung)
imagemPorCodigo.put(
    'VCL-010',
    'https://images.unsplash.com/photo-1520532240459-395dc4a823b1?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTF8fGRlbGl2ZXJ5JTIwdmFufGVufDB8MHx8fDE3OTAyNTIxMjJ8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);

// Mercedes-Benz Trucks
// Atego 1218 L (foto de World of Magic)
imagemPorCodigo.put(
    'VCP-001',
    'https://images.unsplash.com/photo-1642009661519-a7fd93d2e1ab?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8N3x8bWVyY2VkZXMlMjB0cnVja3xlbnwwfDB8fHwxNzkwMjUxODIzfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Atego 1224 L (foto de Sergi Kabrera)
imagemPorCodigo.put(
    'VCP-002',
    'https://images.unsplash.com/photo-1555276533-a3f3b70c9159?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MzB8fG1lcmNlZGVzJTIwdHJ1Y2t8ZW58MHwwfHx8MTc5MDI1MTgyM3ww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Atego 1530 L Frigorífico (foto de Ruben Mavarez)
imagemPorCodigo.put(
    'VCP-003',
    'https://images.unsplash.com/photo-1765833541491-c7a5b1f91b18?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTB8fGJveCUyMHRydWNrfGVufDB8MHx8fDE3OTAyNTIxMjB8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Actros 1845 LS (foto de proudlyswazi)
imagemPorCodigo.put(
    'VCP-004',
    'https://images.unsplash.com/photo-1776521759511-1d117573a561?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTl8fG1lcmNlZGVzJTIwdHJ1Y2t8ZW58MHwwfHx8MTc5MDI1MTgyM3ww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Actros 1851 LS (foto de Dextar Studio)
imagemPorCodigo.put(
    'VCP-005',
    'https://images.unsplash.com/photo-1780172168795-decc9e244af6?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTl8fHJlZnJpZ2VyYXRlZCUyMHRydWNrfGVufDB8MHx8fDE3OTAyNTIxMjF8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Actros 2545 L Cisterna (foto de proudlyswazi)
imagemPorCodigo.put(
    'VCP-006',
    'https://images.unsplash.com/photo-1776521893668-9b34e2ba8287?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8M3x8bWVyY2VkZXMlMjBhY3Ryb3N8ZW58MHwwfHx8MTc5MDI1MTgyMnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Actros 2653 LS 6x4 (foto de Levi Meir Clancy)
imagemPorCodigo.put(
    'VCP-007',
    'https://images.unsplash.com/photo-1620844621455-fe8698f241d6?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjB8fHNlbWklMjB0cnVja3xlbnwwfDB8fHwxNzkwMjUyMTIxfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Arocs 3243 K 8x4 Basculante (foto de Vincenzo Biancamano)
imagemPorCodigo.put(
    'VCP-008',
    'https://images.unsplash.com/photo-1618906460527-05607b30f84b?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8N3x8ZHVtcCUyMHRydWNrfGVufDB8MHx8fDE3OTAyNTIxMTl8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Arocs 4142 B 8x4 Betoneira (foto de Floris Andréa)
imagemPorCodigo.put(
    'VCP-009',
    'https://images.unsplash.com/photo-1695414628474-d21608bbe0c7?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8NHx8Y29uY3JldGUlMjBtaXhlciUyMHRydWNrfGVufDB8MHx8fDE3OTAyNTIxMjB8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Econic 2630 6x2 (foto de Jack Blueberry)
imagemPorCodigo.put(
    'VCP-010',
    'https://images.unsplash.com/photo-1635691315495-ff39debe5764?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8Mnx8Z2FyYmFnZSUyMHRydWNrfGVufDB8MHx8fDE3OTAyNTIxMjB8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);

// Peças e Serviços
// Mão de obra - Mecânica Pesados (hora) (foto de Mehmet Talha Onuk)
imagemPorCodigo.put(
    'SRV-001',
    'https://images.unsplash.com/photo-1727893294198-e85137574f5b?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTF8fGNhciUyMHNlcnZpY2V8ZW58MHwwfHx8MTc5MDI1MTgzNnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Óleo motor 10W-40 (litro) (foto de Robert Laursoo)
imagemPorCodigo.put(
    'SRV-002',
    'https://images.unsplash.com/photo-1590227763209-821c686b932f?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MXx8bW90b3IlMjBvaWx8ZW58MHwwfHx8MTc5MDI1MTgzMnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Kit de filtros - Actros (foto de Fady O)
imagemPorCodigo.put(
    'SRV-003',
    'https://images.unsplash.com/photo-1621829808217-69f1ecd48cb5?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjN8fG9pbCUyMGZpbHRlcnxlbnwwfDB8fHwxNzkwMjUxODM0fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Kit pastilhas + discos dianteiros (foto de Benjamin Brunner)
imagemPorCodigo.put(
    'SRV-004',
    'https://images.unsplash.com/photo-1613214150384-14921ff659b2?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MXx8YnJha2UlMjBkaXNjfGVufDB8MHx8fDE3OTAyNTE4MzJ8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Válvula de nivelamento da suspensão (foto de Erik Mclean)
imagemPorCodigo.put(
    'SRV-005',
    'https://images.unsplash.com/photo-1760317890353-5b156b3f9769?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTN8fGNhciUyMHN1c3BlbnNpb258ZW58MHwwfHx8MTc5MDI1MTgzNXww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Pneu 315/70 R22.5 (foto de Fer Troulik)
imagemPorCodigo.put(
    'SRV-006',
    'https://images.unsplash.com/photo-1646505463777-c1fec9bcf361?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTV8fHRydWNrJTIwdGlyZXxlbnwwfDB8fHwxNzkwMjUxODMxfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Montagem e equilibragem (foto de Tekton)
imagemPorCodigo.put(
    'SRV-007',
    'https://images.unsplash.com/photo-1593699199342-59b40e08f0ac?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTZ8fGNhciUyMHNlcnZpY2V8ZW58MHwwfHx8MTc5MDI1MTgzNnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Sensor NOx (foto de Wesley Tingey)
imagemPorCodigo.put(
    'SRV-008',
    'https://images.unsplash.com/photo-1764869427606-529d29e9c9a3?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjJ8fG1vdG9yJTIwb2lsfGVufDB8MHx8fDE3OTAyNTE4MzJ8MA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Consumíveis e verificações (foto de Dextar Studio)
imagemPorCodigo.put(
    'SRV-009',
    'https://images.unsplash.com/photo-1771340742493-52fbd5476ccb?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjF8fGNhciUyMHNlcnZpY2V8ZW58MHwwfHx8MTc5MDI1MTgzNnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Kit de embraiagem - comercial ligeiro (foto de Hari Perisetla)
imagemPorCodigo.put(
    'SRV-010',
    'https://images.unsplash.com/photo-1693291539335-0a289dead8e2?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8OXx8Y2FyJTIwcGFydHN8ZW58MHwwfHx8MTc5MDI1MTgzNHww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Pneu 235/65 R16C (foto de Frank Albrecht)
imagemPorCodigo.put(
    'SRV-011',
    'https://images.unsplash.com/photo-1559674697-7ebabb38c369?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTd8fGNhciUyMHRpcmV8ZW58MHwwfHx8MTc5MDI1MTgzMXww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Kit de distribuicao (foto de Garett Mizunaka)
imagemPorCodigo.put(
    'SRV-012',
    'https://images.unsplash.com/photo-1429772011165-0c2e054367b8?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTl8fGNhciUyMHNlcnZpY2V8ZW58MHwwfHx8MTc5MDI1MTgzNnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Kit de travoes - comercial ligeiro (foto de Erik Mclean)
imagemPorCodigo.put(
    'SRV-013',
    'https://images.unsplash.com/photo-1760317890314-e964ffd7e6a6?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MTl8fGJyYWtlJTIwZGlzY3xlbnwwfDB8fHwxNzkwMjUxODMyfDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Kit de revisao - comercial ligeiro (foto de Kate Ibragimova)
imagemPorCodigo.put(
    'SRV-014',
    'https://images.unsplash.com/photo-1625047509248-ec889cbff17f?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8Mnx8Y2FyJTIwc2VydmljZXxlbnwwfDB8fHwxNzkwMjUxODM2fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);

// Planos de Manutenção
// Manutenção Integral 36 meses (foto de Dextar Studio)
imagemPorCodigo.put(
    'PLN-036',
    'https://images.unsplash.com/photo-1771340012319-0b4fca008b54?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8Mjl8fGNhciUyMHNlcnZpY2V8ZW58MHwwfHx8MTc5MDI1MTgzNnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Manutenção Integral 48 meses (foto de Mehmet Talha Onuk)
imagemPorCodigo.put(
    'PLN-048',
    'https://images.unsplash.com/photo-1727893119356-1702fe921cf9?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8M3x8Y2FyJTIwc2VydmljZXxlbnwwfDB8fHwxNzkwMjUxODM2fDA&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);
// Manutenção Integral 60 meses (foto de Dextar Studio)
imagemPorCodigo.put(
    'PLN-060',
    'https://images.unsplash.com/photo-1771340012378-3c86cb649193?ixid=M3wxMDgxMDU0fDB8MXxzZWFyY2h8MjJ8fGNhciUyMHNlcnZpY2V8ZW58MHwwfHx8MTc5MDI1MTgzNnww&ixlib=rb-4.1.0&w=800&q=80&fm=jpg&fit=max'
);

List<Product2> produtos = [
    SELECT Id, ProductCode, ImagemURL__c
    FROM Product2
    WHERE ProductCode IN :imagemPorCodigo.keySet()
];
for (Product2 produto : produtos) {
    produto.ImagemURL__c = imagemPorCodigo.get(produto.ProductCode);
}
update produtos;

System.debug(produtos.size() + ' produtos ficaram com imagem.');
