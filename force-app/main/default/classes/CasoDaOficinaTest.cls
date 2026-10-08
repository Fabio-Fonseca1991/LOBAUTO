/**
 * Os comerciais acompanham os casos da oficina dos seus clientes: a comercial de
 * particulares os casos dos particulares, o comercial de frotas os das empresas.
 * Cada um tem de conseguir levar um caso pelo Path "Caso da Oficina" ate
 * Resolvido, e nao pode mexer nos casos do outro segmento.
 *
 * Corre como os comerciais e nao como administrador, porque um administrador ve
 * tudo e por isso nunca apanharia uma permissao em falta. As alteracoes usam
 * "update as user", que respeita as permissoes do objeto e dos campos; um update
 * normal ignora-as. O "with sharing" faz o mesmo para a partilha.
 *
 * Usa os dados reais da org e a Salesforce desfaz tudo no fim de cada teste.
 */
@IsTest(SeeAllData=true)
private with sharing class CasoDaOficinaTest {
    private static User comercial(String perfil) {
        return [SELECT Id FROM User WHERE Profile.Name = :perfil AND IsActive = TRUE LIMIT 1];
    }

    /** Uma viatura de um cliente: de um particular ou de uma empresa (fora o stock do stand). */
    private static Asset viaturaDeCliente(Boolean particular) {
        return [
            SELECT Id
            FROM Asset
            WHERE Account.IsPersonAccount = :particular AND Account.Type != 'Other'
            LIMIT 1
        ];
    }

    /** Um caso novo na viatura, aberto pela oficina como os casos reais (o cliente vem da viatura). */
    private static Case casoNovo(Asset viatura) {
        Case caso = new Case(Subject = 'Ruído ao travar', AssetId = viatura.Id, Status = 'Novo', Origin = 'Phone');
        insert caso;
        return caso;
    }

    /** Leva o caso pelos passos do Path ate Resolvido, preenchendo o que cada passo pede. */
    private static void levarAteResolvido(Id caso) {
        update as user new Case(
            Id = caso,
            Status = 'Em diagnóstico',
            Type = 'Avaria',
            Priority = 'High',
            Reason = 'Travões e Suspensão',
            Description = 'Pastilhas da frente gastas.'
        );
        update as user new Case(Id = caso, Status = 'Aguarda peças', Comments = 'Pastilhas chegam amanhã.');
        update as user new Case(Id = caso, Status = 'Em reparação');
        update as user new Case(Id = caso, Status = 'Resolvido', Comments = 'Pastilhas substituídas.');
    }

    private static void assertResolvido(Id caso) {
        Case fechado = [SELECT Status, IsClosed FROM Case WHERE Id = :caso];
        Assert.areEqual('Resolvido', fechado.Status);
        Assert.isTrue(fechado.IsClosed, 'Resolvido fecha o caso.');
    }

    @IsTest
    static void aComercialB2CLevaUmCasoDeUmParticularAteResolvido() {
        Case caso = casoNovo(viaturaDeCliente(true));
        System.runAs(comercial('Comercial B2C Lobauto')) {
            levarAteResolvido(caso.Id);
        }
        assertResolvido(caso.Id);
    }

    @IsTest
    static void oComercialB2BLevaUmCasoDeUmaEmpresaAteResolvido() {
        Case caso = casoNovo(viaturaDeCliente(false));
        System.runAs(comercial('Comercial B2B Lobauto')) {
            levarAteResolvido(caso.Id);
        }
        assertResolvido(caso.Id);
    }

    @IsTest
    static void aComercialB2CNaoMexeNosCasosDasEmpresas() {
        Case caso = casoNovo(viaturaDeCliente(false));
        System.runAs(comercial('Comercial B2C Lobauto')) {
            try {
                update as user new Case(Id = caso.Id, Status = 'Em diagnóstico');
                Assert.fail('A comercial de particulares não devia mexer num caso de uma empresa.');
            } catch (DmlException e) {
                // Nem sequer ve o caso: a regra de partilha so lhe da as contas de particulares.
                Assert.areEqual(StatusCode.INSUFFICIENT_ACCESS_ON_CROSS_REFERENCE_ENTITY, e.getDmlType(0));
            }
        }
        Assert.areEqual('Novo', [SELECT Status FROM Case WHERE Id = :caso.Id].Status);
    }
}
