import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { FOTOS, fundoCss } from 'c/lobautoFotos';

/**
 * Fotografia do stand, guardada no org como recurso estatico "LobautoStand".
 *
 * E pedida pelo endereco publico do site em vez de um import de
 * @salesforce/resourceUrl de proposito: assim o componente faz deploy mesmo
 * antes de a imagem existir e passa a mostra-la mal ela seja carregada. Para
 * usar outra imagem escreve-se um URL na propriedade "Imagem de fundo (URL)".
 */
const DEFAULT_BACKGROUND = '/sfsites/c/resource/LobautoStand';

/**
 * Pagina de entrada do site Lobauto.
 *
 * E so apresentacao: uma fotografia grande com o titulo por cima e os tres
 * servicos (Stand, Frotas, Oficina). Nao le dados do org - os textos que mudam
 * com frequencia sao propriedades do Experience Builder e o resto do texto
 * esta no proprio template.
 */
export default class LobautoLandingPage extends NavigationMixin(LightningElement) {
    // ---- Imagem ----
    @api backgroundImageUrl = '';

    // ---- Faixa de entrada ----
    @api heroEyebrow = 'Concessionário e oficina Mercedes-Benz';
    @api heroHeadline = 'A casa do seu Mercedes-Benz.';
    @api heroLede =
        'Stand, oficina e gestão de frotas na mesma morada — e a mesma equipa do primeiro contacto à entrega.';
    @api heroPrimaryLabel = 'Ver viaturas';
    @api heroPrimaryUrl = '/veiculos';
    @api heroSecondaryLabel = 'Falar connosco';
    @api heroSecondaryUrl = '/contactos';

    // ---- Destinos dos tres cartoes "o que fazemos" ----
    @api standUrl = '/veiculos';
    @api empresasUrl = '/frota';
    @api oficinaUrl = '/contactos';

    // ---- Fotografias dos tres cartoes (em branco = so o degrade) ----
    @api standImageUrl = FOTOS.stand;
    @api empresasImageUrl = FOTOS.frotas;
    @api oficinaImageUrl = FOTOS.oficina;

    get fotoStand() {
        return `--card-foto:${fundoCss(this.standImageUrl) || 'none'}`;
    }

    get fotoEmpresas() {
        return `--card-foto:${fundoCss(this.empresasImageUrl) || 'none'}`;
    }

    get fotoOficina() {
        return `--card-foto:${fundoCss(this.oficinaImageUrl) || 'none'}`;
    }

    /**
     * As aspas e a barra invertida sao removidas do URL para nao poderem fechar
     * o url(...) do CSS e injectar outra regra.
     */
    get backgroundImage() {
        return String(this.backgroundImageUrl || DEFAULT_BACKGROUND).replace(/['"\\]/g, '');
    }

    // A imagem passa para o CSS como custom property.
    get heroStyle() {
        return `--lp-image:url('${this.backgroundImage}')`;
    }

    // Um botao so aparece se tiver texto e destino.
    get hasPrimary() {
        return !!this.heroPrimaryLabel && !!this.heroPrimaryUrl;
    }

    get hasSecondary() {
        return !!this.heroSecondaryLabel && !!this.heroSecondaryUrl;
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
    // A faixa final ("Vamos falar da sua proxima viatura?") saiu da pagina e
    // estas tres propriedades ja nao sao lidas em lado nenhum. Continuam
    // declaradas porque o Salesforce recusa remover uma design property que uma
    // instancia publicada do site ainda refira: o deploy falha com "You can't
    // remove the property tag(s)". Para as apagar a serio:
    //   1. Tirar o componente da Home, publicar o site, voltar a po-lo e
    //      publicar outra vez - assim nenhuma instancia as refere;
    //   2. Apagar este bloco e as <property> correspondentes no js-meta.xml.
    @api closingHeadline;
    @api closingLabel;
    @api closingUrl;
}
