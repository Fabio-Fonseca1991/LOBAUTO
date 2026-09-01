import { LightningElement, api } from 'lwc';

/**
 * Turn-key "Stand" page for the Lobauto LWR site: a sporty B2C banner on top of
 * the vehicle catalogue pre-filtered to passenger cars (record type Ligeiro,
 * maintenance materials excluded). Drop it on the /stand page and wire the
 * landing-page "Explorar o stand" button to that URL.
 */
export default class LobautoStandPage extends LightningElement {
    // ---- Hero ----
    @api heroEyebrow = 'Stand Mercedes-Benz Lobauto';
    @api heroHeadline = 'O seu próximo Mercedes começa aqui.';
    @api heroSubheadline =
        'Modelos novos e usados certificados, financiamento à medida e test drive quando lhe der jeito.';
    @api heroPrimaryLabel = 'Marcar test drive';
    @api heroPrimaryUrl = '/contacto';
    @api heroSecondaryLabel = 'Simular financiamento';
    @api heroSecondaryUrl = '/contacto';

    // ---- Catalogue ----
    @api catalogHeading = 'Modelos disponíveis';
    @api columnsDesktop = 3;
    @api pageSize = 9;
    @api showFilters = false;
    @api detailNavigation = false;
    @api ctaLabel = 'Tenho interesse';
    @api ctaUrlPattern = '/contacto?modelo={id}';

    // ---- Branding ----
    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#00ADEF';
    @api textColorDark = '#F4F6F7';
    @api textColorLight = '#12161A';
}
