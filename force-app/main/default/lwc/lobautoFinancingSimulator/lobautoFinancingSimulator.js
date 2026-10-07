import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { prestacaoMensal, valorFinanciado } from 'c/lobautoFinanciamento';

// Os prazos que o visitante pode escolher, em meses.
const PRAZOS = [24, 36, 48, 60, 72, 84];

const EUROS = new Intl.NumberFormat('pt-PT', { style: 'currency', currency: 'EUR', maximumFractionDigits: 0 });

/**
 * O simulador de financiamento da pagina de cada modelo. O visitante escolhe a
 * entrada e o prazo e ve a prestacao estimada; "Pedir proposta" leva-o aos
 * contactos com a simulacao ja escrita na mensagem. As contas estao no modulo
 * lobautoFinanciamento.
 */
export default class LobautoFinancingSimulator extends NavigationMixin(LightningElement) {
    @api preco;
    @api nomeDoModelo = '';
    // Taxa anual nominal, em %. Vem como texto do Experience Builder.
    @api taxaAnual = '6.9';
    @api contactosUrl = '/contactos';

    entradaPct = 20;
    meses = 48;

    get taxa() {
        const valor = Number(this.taxaAnual);
        return Number.isFinite(valor) ? valor : 0;
    }

    get prestacao() {
        return prestacaoMensal(this.preco, this.entradaPct, this.meses, this.taxa);
    }

    get entradaTexto() {
        return EUROS.format(((this.preco || 0) * this.entradaPct) / 100);
    }

    get financiadoTexto() {
        return EUROS.format(valorFinanciado(this.preco, this.entradaPct));
    }

    get prestacaoTexto() {
        return EUROS.format(this.prestacao);
    }

    get taxaTexto() {
        return `${this.taxa.toLocaleString('pt-PT')} %`;
    }

    /** Os botoes dos prazos, com o escolhido marcado. */
    get prazos() {
        return PRAZOS.map((meses) => ({
            meses,
            classe: meses === this.meses ? 'sim__prazo sim__prazo--escolhido' : 'sim__prazo',
            escolhido: String(meses === this.meses)
        }));
    }

    handleEntrada(event) {
        this.entradaPct = Number(event.target.value);
    }

    handlePrazo(event) {
        this.meses = Number(event.currentTarget.dataset.meses);
    }

    handlePedido() {
        const mensagem =
            `Gostava de uma proposta de financiamento para o ${this.nomeDoModelo}: ` +
            `entrada de ${this.entradaTexto} (${this.entradaPct} %), ${this.meses} meses, ` +
            `prestação estimada de ${this.prestacaoTexto} por mês.`;
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: `${this.contactosUrl}?mensagem=${encodeURIComponent(mensagem)}` }
        });
    }
}
