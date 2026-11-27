import { LightningElement, api } from 'lwc';
import { FOTOS } from 'c/lobautoFotos';

/**
 * Pagina de catalogo pronta a usar do site Lobauto: um banner por cima da
 * grelha de viaturas. Substitui os antigos lobautoStandPage e lobautoFleetPage,
 * que eram identicos tirando duas palavras.
 *
 * A propriedade `variant` escolhe o publico:
 *   'stand'  -> /stand,  so ligeiros de passageiros
 *   'frotas' -> /frotas, ligeiros + comerciais + pesados
 */
const AUDIENCE_BY_VARIANT = {
    stand: 'b2c',
    frotas: 'fleet'
};

export default class LobautoCatalogPage extends LightningElement {
    // ---- Publico ----
    @api variant = 'stand';

    // ---- Banner ----
    @api heroEyebrow = '';
    @api heroHeadline = '';
    @api heroSubheadline = '';
    @api heroPrimaryLabel = '';
    @api heroPrimaryUrl = '/contactos';
    @api heroSecondaryLabel = '';
    @api heroSecondaryUrl = '/contactos';
    @api heroImageUrl = FOTOS.bannerStand;

    // ---- Grelha ----
    @api catalogHeading = 'Modelos disponíveis';
    @api columnsDesktop = 3;
    @api pageSize = 9;
    // As @api Boolean tem de comecar a false (regra do LWC); os defaults "on"
    // para o administrador ficam no js-meta.xml.
    @api showFilters = false;
    @api detailNavigation = false;
    @api ctaLabel = 'Pedir proposta';
    @api ctaUrlPattern = '/contactos?mensagem=Tenho%20interesse%20no%20{name}.';

    // ---- Marca ----
    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#00ADEF';
    @api textColorDark = '#F4F6F7';
    @api textColorLight = '#12161A';

    // 'stand' e o valor por omissao: qualquer coisa desconhecida cai la.
    get heroVariant() {
        return this.variant === 'frotas' ? 'fleet' : 'stand';
    }

    // Filtro que o Apex recebe para decidir que record types devolve.
    get audience() {
        return AUDIENCE_BY_VARIANT[this.variant] || AUDIENCE_BY_VARIANT.stand;
    }
}
