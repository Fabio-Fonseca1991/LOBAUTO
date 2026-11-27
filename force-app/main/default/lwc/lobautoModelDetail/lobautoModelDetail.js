import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getVehicles from '@salesforce/apex/LobautoVehicleCatalogController.getVehicles';

const EUROS = new Intl.NumberFormat('pt-PT', { style: 'currency', currency: 'EUR', maximumFractionDigits: 0 });

/**
 * A pagina de um modelo do stand (/modelo?id=...): a fotografia, a ficha
 * tecnica, o preco, o stock, os botoes de contacto e o simulador de
 * financiamento.
 *
 * O modelo vem da mesma accao Apex do catalogo (getVehicles), que ja tem todos
 * os campos e fica em cache: abrir um modelo a partir do stand nao volta a ir
 * ao servidor. O Id vem do endereco da pagina.
 */
export default class LobautoModelDetail extends LightningElement {
    // Taxa anual nominal do simulador, em %.
    @api taxaAnual = '6.9';
    @api contactosUrl = '/contactos';
    @api standUrl = '/veiculos';

    modeloId;
    modelos;
    carregado = false;
    imagemFalhou = false;

    @wire(CurrentPageReference)
    lerEndereco(pagina) {
        this.modeloId = pagina && pagina.state ? pagina.state.id : undefined;
    }

    @wire(getVehicles, { filter: 'stand' })
    lerModelos({ data, error }) {
        if (data) {
            this.modelos = data;
            this.carregado = true;
        } else if (error) {
            this.modelos = [];
            this.carregado = true;
        }
    }

    // ---------- o modelo ----------
    get modelo() {
        return (this.modelos || []).find((modelo) => modelo.id === this.modeloId);
    }

    get aCarregar() {
        return !this.carregado;
    }

    get naoEncontrado() {
        return this.carregado && !this.modelo;
    }

    get mostrarImagem() {
        return !!this.modelo.imageUrl && !this.imagemFalhou;
    }

    handleImagemFalhou() {
        this.imagemFalhou = true;
    }

    /** O segmento e a carrocaria, como etiquetas sobre a fotografia. */
    get etiquetas() {
        return [this.modelo.segmento, this.modelo.carrocaria].filter((texto) => !!texto);
    }

    // ---------- preco e stock ----------
    get temPreco() {
        return this.modelo.precoPvp != null;
    }

    get precoTexto() {
        return this.temPreco ? EUROS.format(this.modelo.precoPvp) : 'Sob consulta';
    }

    get disponibilidade() {
        const emStock = this.modelo.emStock || 0;
        if (emStock > 0) {
            return `${emStock} em stock · entrega imediata`;
        }
        return 'Por encomenda · prazo sob consulta';
    }

    get disponibilidadeClasse() {
        const emStock = this.modelo.emStock || 0;
        return emStock > 0 ? 'md__disponibilidade md__disponibilidade--stock' : 'md__disponibilidade';
    }

    // ---------- ficha tecnica ----------
    /** Os campos agrupados como num folheto. Uma linha sem valor nao aparece. */
    get grupos() {
        const m = this.modelo;
        const grupos = [
            {
                titulo: 'Motor e desempenho',
                linhas: [
                    linha('Potência', m.potenciaCv, ' cv'),
                    linha('Combustível', m.combustivel),
                    linha('Transmissão', m.transmissao),
                    linha('Tração', m.tracao)
                ]
            },
            {
                titulo: 'Consumos e ambiente',
                linhas: [
                    linha('Consumo combinado', decimal(m.consumo), ' L/100 km'),
                    linha('Emissões de CO₂', m.emissoesCo2, ' g/km')
                ]
            },
            {
                titulo: 'Habitáculo',
                linhas: [
                    linha('Lugares', m.lugares),
                    linha('Portas', m.portas),
                    linha('Carroçaria', m.carrocaria),
                    linha('Segmento', m.segmento)
                ]
            },
            {
                titulo: 'Garantia e ano',
                linhas: [linha('Garantia', m.garantiaMeses, ' meses'), linha('Ano do modelo', m.anoModelo)]
            }
        ];
        return grupos
            .map((grupo) => ({ ...grupo, linhas: grupo.linhas.filter((l) => l !== null) }))
            .filter((grupo) => grupo.linhas.length > 0);
    }

    // ---------- contactos ----------
    get testDriveUrl() {
        return this.contactoCom(`Gostava de marcar um test drive ao ${this.modelo.name}.`);
    }

    get interesseUrl() {
        return this.contactoCom(`Tenho interesse no ${this.modelo.name}. Podem contactar-me?`);
    }

    contactoCom(mensagem) {
        return `${this.contactosUrl}?mensagem=${encodeURIComponent(mensagem)}`;
    }
}

/** Uma linha da ficha tecnica, ou null quando o campo esta vazio. */
function linha(rotulo, valor, unidade = '') {
    if (valor === null || valor === undefined || valor === '') {
        return null;
    }
    return { rotulo, valor: `${valor}${unidade}` };
}

/** Um numero com virgula decimal, como em Portugal (4,9). */
function decimal(valor) {
    return valor === null || valor === undefined ? null : Number(valor).toLocaleString('pt-PT');
}
