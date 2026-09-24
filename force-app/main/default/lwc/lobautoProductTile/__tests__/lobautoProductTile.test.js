import { createElement } from 'lwc';
import LobautoProductTile from 'c/lobautoProductTile';

const CARRO = {
    id: '01t000000000001',
    name: 'GLC 300 e 4MATIC',
    productCode: 'GLC300E',
    family: 'Mercedes-Benz Cars',
    price: 68500,
    imageUrl: null
};

// Um produto acabado de criar a mao: sem codigo, sem familia e sem preco.
const PRODUTO_INCOMPLETO = {
    id: '01t000000000009',
    name: 'Produto novo',
    productCode: null,
    family: null,
    price: null,
    imageUrl: undefined
};

function criarCartao(produto, selecionado) {
    const elemento = createElement('c-lobauto-product-tile', { is: LobautoProductTile });
    elemento.product = produto;
    elemento.selected = selecionado;
    document.body.appendChild(elemento);
    return elemento;
}

describe('c-lobauto-product-tile', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('mostra o nome, o codigo e a familia', () => {
        const elemento = criarCartao(CARRO, false);

        const texto = elemento.shadowRoot.textContent;
        expect(texto).toContain('GLC 300 e 4MATIC');
        expect(texto).toContain('GLC300E');
        expect(elemento.shadowRoot.querySelector('lightning-badge').label).toBe('Mercedes-Benz Cars');
    });

    it('mostra o preco em euros', () => {
        const elemento = criarCartao(CARRO, false);

        const preco = elemento.shadowRoot.querySelector('lightning-formatted-number');
        expect(preco.value).toBe(68500);
        expect(preco.formatStyle).toBe('currency');
        expect(preco.currencyCode).toBe('EUR');
    });

    it('um produto incompleto nao mostra "undefined", "null" nem um distintivo vazio', () => {
        const elemento = criarCartao(PRODUTO_INCOMPLETO, false);

        const texto = elemento.shadowRoot.textContent;
        expect(texto).toContain('Sem preço');
        expect(texto).not.toContain('undefined');
        expect(texto).not.toContain('null');
        expect(elemento.shadowRoot.querySelector('lightning-badge')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-formatted-number')).toBeNull();
    });

    it('sem imagem mostra o icone de produto', () => {
        const elemento = criarCartao(CARRO, false);

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon').iconName).toBe('standard:product');
    });

    it('com imagem mostra a imagem', () => {
        const elemento = criarCartao({ ...CARRO, imageUrl: 'https://example.com/glc.jpg' }, false);

        const imagem = elemento.shadowRoot.querySelector('img');
        expect(imagem.getAttribute('src')).toBe('https://example.com/glc.jpg');
    });

    // O nome ja esta escrito no cartao; se a imagem tambem o dissesse,
    // o leitor de ecra lia o nome duas vezes.
    it('a imagem e decorativa, com o texto alternativo vazio', () => {
        const elemento = criarCartao({ ...CARRO, imageUrl: 'https://example.com/glc.jpg' }, false);

        expect(elemento.shadowRoot.querySelector('img').getAttribute('alt')).toBe('');
    });

    it('se a imagem falhar volta ao icone', async () => {
        const elemento = criarCartao({ ...CARRO, imageUrl: 'https://example.com/nao-existe.jpg' }, false);

        elemento.shadowRoot.querySelector('img').dispatchEvent(new CustomEvent('error'));
        await Promise.resolve();

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon')).not.toBeNull();
    });

    it('avisa o pai com o id quando se clica', () => {
        const elemento = criarCartao(CARRO, false);
        const aoEscolher = jest.fn();
        elemento.addEventListener('productselect', aoEscolher);

        elemento.shadowRoot.querySelector('button').click();

        expect(aoEscolher).toHaveBeenCalledTimes(1);
        expect(aoEscolher.mock.calls[0][0].detail).toBe('01t000000000001');
    });

    it('marca o cartao escolhido', () => {
        const elemento = criarCartao(CARRO, true);

        const botao = elemento.shadowRoot.querySelector('button');
        expect(botao.getAttribute('aria-pressed')).toBe('true');
        expect(botao.classList).toContain('c-tile_selected');
    });

    it('um cartao nao escolhido nao esta marcado', () => {
        const elemento = criarCartao(CARRO, false);

        const botao = elemento.shadowRoot.querySelector('button');
        expect(botao.getAttribute('aria-pressed')).toBe('false');
        expect(botao.classList).not.toContain('c-tile_selected');
    });
});
