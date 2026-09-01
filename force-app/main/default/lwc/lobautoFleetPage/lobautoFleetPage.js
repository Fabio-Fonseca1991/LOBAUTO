import { LightningElement, api } from 'lwc';

/**
 * Turn-key "Frotas" page for the Lobauto LWR site: a fleet-oriented banner on top
 * of the vehicle catalogue pre-filtered to the fleet audience (cars + vans +
 * trucks, maintenance materials excluded). Drop it on the /frotas page and wire
 * the landing-page "Soluções de frota" button to that URL.
 */
export default class LobautoFleetPage extends LightningElement {
    // ---- Hero ----
    @api heroEyebrow = 'Gestão de frotas Mercedes-Benz';
    @api heroHeadline = 'A frota certa. O custo certo. Sempre a rolar.';
    @api heroSubheadline =
        'Aquisição, manutenção, seguros e valor residual num único contrato — com viaturas ligeiras, comerciais e pesadas Mercedes-Benz.';
    @api heroPrimaryLabel = 'Pedir proposta de frota';
    @api heroPrimaryUrl = '/contacto';
    @api heroSecondaryLabel = 'Falar com um gestor';
    @api heroSecondaryUrl = '/contacto';

    // ---- Catalogue ----
    @api catalogHeading = 'Viaturas para frota';
    @api columnsDesktop = 3;
    @api pageSize = 9;
    @api showFilters = false;
    @api detailNavigation = false;
    @api ctaLabel = 'Pedir proposta';
    @api ctaUrlPattern = '/contacto?modelo={id}';

    // ---- Branding ----
    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#00ADEF';
    @api textColorDark = '#F4F6F7';
    @api textColorLight = '#12161A';
}
