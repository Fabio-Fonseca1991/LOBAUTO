import { LightningElement, api } from 'lwc';

// Um cartao do Catalogo: imagem, nome, codigo, familia e preco.
// Ao clicar avisa o pai com o evento "productselect" e o id do produto.
export default class LobautoProductTile extends LightningElement {
    @api product;
    @api selected = false;

    // O endereco de uma imagem que ja falhou, para nao a tentar mostrar outra vez.
    failedImageUrl = null;

    get tileClass() {
        if (this.selected) {
            return 'c-tile c-tile_selected';
        }
        return 'c-tile';
    }

    // "true" ou "false" em texto, que e o que o atributo aria-pressed espera.
    get pressedState() {
        if (this.selected) {
            return 'true';
        }
        return 'false';
    }

    get showImage() {
        return Boolean(this.product.imageUrl) && this.product.imageUrl !== this.failedImageUrl;
    }

    get hasPrice() {
        return this.product.price !== null && this.product.price !== undefined;
    }

    // Se o endereco da imagem falhar, mostra-se o icone em vez de uma imagem partida.
    handleImageError() {
        this.failedImageUrl = this.product.imageUrl;
    }

    handleClick() {
        this.dispatchEvent(new CustomEvent('productselect', { detail: this.product.id }));
    }
}
