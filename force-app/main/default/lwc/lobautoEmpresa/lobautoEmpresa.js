import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

// Imagem usada quando a pagina nao define nenhuma. E um URL externo de
// proposito: o org e Developer Edition e nao tem quota para guardar media.
const DEFAULT_HERO_IMAGE = 'https://www.instyleexecutive.co.nz/wp-content/uploads/2025/08/Instyle_Executive.webp';

/**
 * Hero da landing page Lobauto.
 *
 * Desenha uma seccao unica: imagem de fundo, tres linhas de texto e ate dois
 * botoes. Todo o conteudo vem das propriedades configuradas no Experience
 * Builder; o componente nao le dados do org.
 */
export default class LobautoLanding extends NavigationMixin(LightningElement) {
    @api heroEyebrow = '';
    @api heroHeadline = '';
    @api heroSubheadline = '';
    @api heroImageUrl = '';
    @api heroPrimaryLabel = '';
    @api heroPrimaryUrl = '';
    @api heroSecondaryLabel = '';
    @api heroSecondaryUrl = '';
    @api accentColor = '#DFE7EE';

    // Um botao so aparece se tiver texto e destino.
    get hasPrimary() {
        return !!this.heroPrimaryLabel && !!this.heroPrimaryUrl;
    }

    get hasSecondary() {
        return !!this.heroSecondaryLabel && !!this.heroSecondaryUrl;
    }

    /**
     * As aspas e a barra invertida sao removidas do URL para nao poderem fechar
     * o url(...) do CSS e injectar outra regra.
     */
    get backgroundImage() {
        const url = this.heroImageUrl || DEFAULT_HERO_IMAGE;
        return String(url).replace(/['"\\]/g, '');
    }

    // Passa a imagem e a cor de destaque ao CSS como custom properties.
    get heroStyle() {
        return `--hero-bg-image:url('${this.backgroundImage}');--color-accent:${this.accentColor}`;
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
    // Sobraram da versao anterior deste componente (intro, stats, split
    // Frotas/Stand, closing) e nao sao lidas em lado nenhum. Continuam aqui
    // apenas porque o Salesforce recusa remover uma design property que uma
    // instancia publicada do site ainda refira - o deploy falha com
    // "You can't remove the property tag(s)". Para as apagar a serio:
    //   1. Publicar o site sem elas (o home/content.json ja nao as define);
    //   2. Apagar este bloco e as <property> correspondentes no js-meta.xml.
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
