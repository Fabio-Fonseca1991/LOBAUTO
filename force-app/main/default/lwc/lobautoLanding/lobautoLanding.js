import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

/**
 * Hero cinematográfico da landing page Lobauto.
 *
 * Os nomes curtos (headline, eyebrow, backgroundImageUrl, ...) são a API nova.
 * Os nomes hero* / accentColor são os que estão declarados no js-meta.xml e já
 * configurados na página Home do site, por isso continuam a funcionar como
 * fallback — é o que faz o texto atual da Home aparecer sem ter de mexer no site.
 *
 * As restantes propriedades no fundo do ficheiro sobraram da versão anterior
 * (intro, stats, split Frotas/Stand, closing). Já não fazem nada, mas o
 * Salesforce não deixa remover uma design property que esteja a ser usada por
 * uma instância publicada — saem todas assim que o site for publicado outra vez.
 */
export default class LobautoLanding extends NavigationMixin(LightningElement) {
    // ---- API nova ----
    @api variant = 'stand';
    @api eyebrow = '';
    @api headline = '';
    @api subheadline = '';
    @api primaryLabel = '';
    @api primaryUrl = '';
    @api secondaryLabel = '';
    @api secondaryUrl = '';
    @api backgroundImageUrl = 'https://www.instyleexecutive.co.nz/wp-content/uploads/2025/08/Instyle_Executive.webp';

    // ---- Nomes do Experience Builder (usados como fallback) ----
    @api heroEyebrow = '';
    @api heroHeadline = '';
    @api heroSubheadline = '';
    @api heroImageUrl = '';
    @api heroPrimaryLabel = '';
    @api heroPrimaryUrl = '';
    @api heroSecondaryLabel = '';
    @api heroSecondaryUrl = '';
    @api accentColor = '#D4B07A';

    // ================= Valores efetivos =================
    get resolvedEyebrow() {
        return this.eyebrow || this.heroEyebrow || '';
    }

    get resolvedHeadline() {
        return this.headline || this.heroHeadline || '';
    }

    get resolvedSubheadline() {
        return this.subheadline || this.heroSubheadline || '';
    }

    get resolvedPrimaryLabel() {
        return this.primaryLabel || this.heroPrimaryLabel || '';
    }

    get resolvedPrimaryUrl() {
        return this.primaryUrl || this.heroPrimaryUrl || '';
    }

    get resolvedSecondaryLabel() {
        return this.secondaryLabel || this.heroSecondaryLabel || '';
    }

    get resolvedSecondaryUrl() {
        return this.secondaryUrl || this.heroSecondaryUrl || '';
    }

    get hasPrimary() {
        return !!this.resolvedPrimaryLabel && !!this.resolvedPrimaryUrl;
    }

    get hasSecondary() {
        return !!this.resolvedSecondaryLabel && !!this.resolvedSecondaryUrl;
    }

    connectedCallback() {
        this.applyBrandTokens();
    }

    applyBrandTokens() {
        const image = this.heroImageUrl || this.backgroundImageUrl;
        const accent = '#DFE7EE';
        const hover = '#DFEAF8';

        if (image) {
            this.style.setProperty('--hero-bg-image', `url('${String(image).replace(/['"\\]/g, '')}')`);
        } else {
            this.style.removeProperty('--hero-bg-image');
        }

        this.style.setProperty('--color-accent', accent);
        this.style.setProperty('--color-accent-hover', hover);
    }

    handleNav(evt) {
        evt.preventDefault();
        const url = evt.currentTarget.dataset.url;
        if (!url) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url }
        });
    }

    // ================= Propriedades obsoletas =================
    // Declaradas apenas para o js-meta.xml continuar válido. Não são lidas.
    @api gradientFrom;
    @api gradientTo;
    @api textColorDark;
    @api textColorLight;
    @api tickerItems;
    @api introEyebrow;
    @api introHeading;
    @api introText;
    @api statsItems;
    @api segmentsHeading;
    @api fleetLabel;
    @api fleetText;
    @api fleetCtaLabel;
    @api fleetUrl;
    @api standLabel;
    @api standText;
    @api standCtaLabel;
    @api standUrl;
    @api closingText;
    @api closingCtaLabel;
    @api closingCtaUrl;
    @api enableMotion = false;
}
