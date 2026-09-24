import { createElement } from 'lwc';
import LobautoProductExplorer from 'c/lobautoProductExplorer';
import getProducts from '@salesforce/apex/LobautoProductExplorerController.getProducts';
import { emptyFilters } from '../productFilters';

jest.mock(
    '@salesforce/apex/LobautoProductExplorerController.getProducts',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

// Uma lista de produtos de teste: o primeiro e uma peca, os outros sao carros.
// 14 produtos chegam para duas paginas de 12.
function produtos(quantidade) {
    const lista = [];
    for (let numero = 1; numero <= quantidade; numero++) {
        let familia = 'Mercedes-Benz Cars';
        if (numero === 1) {
            familia = 'Peças e Serviços';
        }
        lista.push({
            id: `01t00000000000${numero}`,
            name: `Produto ${numero}`,
            productCode: `P${numero}`,
            family: familia,
            price: 1000 * numero,
            imageUrl: null,
            isVehicle: numero !== 1
        });
    }
    return lista;
}

function criarCatalogo() {
    const elemento = createElement('c-lobauto-product-explorer', { is: LobautoProductExplorer });
    document.body.appendChild(elemento);
    return elemento;
}

// Deixa o LWC voltar a desenhar depois de uma mudanca.
async function esperarDesenho() {
    await Promise.resolve();
    await Promise.resolve();
}

function cartoes(elemento) {
    return elemento.shadowRoot.querySelectorAll('c-lobauto-product-tile');
}

function botao(elemento, texto) {
    return Array.from(elemento.shadowRoot.querySelectorAll('lightning-button')).find(
        (encontrado) => encontrado.label === texto
    );
}

function filtrar(elemento, alteracoes) {
    const filtros = elemento.shadowRoot.querySelector('c-lobauto-product-filter');
    filtros.dispatchEvent(new CustomEvent('filterchange', { detail: { ...emptyFilters(), ...alteracoes } }));
}

describe('c-lobauto-product-explorer', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('mostra um spinner enquanto carrega', () => {
        const elemento = criarCatalogo();

        expect(elemento.shadowRoot.querySelector('lightning-spinner')).not.toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-card').title).toBe('Produtos');
    });

    it('mostra 12 cartoes na primeira pagina e o total no titulo', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        expect(cartoes(elemento).length).toBe(12);
        expect(elemento.shadowRoot.querySelector('lightning-card').title).toBe('14 produtos');
        expect(elemento.shadowRoot.textContent).toContain('Página 1 de 2');
        expect(botao(elemento, 'Anterior').disabled).toBe(true);
    });

    it('passa para a pagina seguinte e volta', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        botao(elemento, 'Seguinte').click();
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(2);
        expect(elemento.shadowRoot.textContent).toContain('Página 2 de 2');
        expect(botao(elemento, 'Seguinte').disabled).toBe(true);

        botao(elemento, 'Anterior').click();
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(12);
    });

    it('um filtro volta a pagina 1 e reduz a lista', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        botao(elemento, 'Seguinte').click();
        await esperarDesenho();

        filtrar(elemento, { families: ['Mercedes-Benz Cars'] });
        await esperarDesenho();

        expect(elemento.shadowRoot.querySelector('lightning-card').title).toBe('13 produtos');
        expect(elemento.shadowRoot.textContent).toContain('Página 1 de 2');
        expect(cartoes(elemento).length).toBe(12);
    });

    it('passa as opcoes dos filtros tiradas dos produtos', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(3));
        await esperarDesenho();

        const filtros = elemento.shadowRoot.querySelector('c-lobauto-product-filter');
        expect(filtros.options.families).toEqual([
            { label: 'Mercedes-Benz Cars', value: 'Mercedes-Benz Cars' },
            { label: 'Peças e Serviços', value: 'Peças e Serviços' }
        ]);
    });

    it('sem resultados mostra a mensagem, e Limpar filtros repoe tudo', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        filtrar(elemento, { priceMin: 1000, priceMax: 10 });
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(0);
        expect(elemento.shadowRoot.textContent).toContain('Nenhum produto corresponde aos filtros.');

        botao(elemento, 'Limpar filtros').click();
        await esperarDesenho();
        expect(cartoes(elemento).length).toBe(12);
    });

    it('o evento clear dos filtros repoe tudo', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        filtrar(elemento, { searchTerm: 'nada disto' });
        await esperarDesenho();

        elemento.shadowRoot.querySelector('c-lobauto-product-filter').dispatchEvent(new CustomEvent('clear'));
        await esperarDesenho();

        expect(cartoes(elemento).length).toBe(12);
        expect(elemento.shadowRoot.querySelector('c-lobauto-product-filter').value).toEqual(emptyFilters());
    });

    it('mostra o erro do servidor', async () => {
        const elemento = criarCatalogo();
        getProducts.error({ message: 'Sem acesso ao catálogo' });
        await esperarDesenho();

        expect(elemento.shadowRoot.querySelector('lightning-spinner')).toBeNull();
        expect(elemento.shadowRoot.querySelector('.slds-text-color_error').textContent).toBe('Sem acesso ao catálogo');
    });

    it('clicar num cartao mostra o produto no detalhe e marca o cartao', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();

        cartoes(elemento)[1].dispatchEvent(new CustomEvent('productselect', { detail: '01t000000000002' }));
        await esperarDesenho();

        const detalhe = elemento.shadowRoot.querySelector('c-lobauto-product-detail');
        expect(detalhe.product.id).toBe('01t000000000002');
        expect(cartoes(elemento)[1].selected).toBe(true);
        expect(cartoes(elemento)[0].selected).toBe(false);
    });

    it('o produto escolhido fica no detalhe mesmo que um filtro o esconda', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        cartoes(elemento)[1].dispatchEvent(new CustomEvent('productselect', { detail: '01t000000000002' }));
        await esperarDesenho();

        filtrar(elemento, { families: ['Peças e Serviços'] });
        await esperarDesenho();

        expect(cartoes(elemento).length).toBe(1);
        const detalhe = elemento.shadowRoot.querySelector('c-lobauto-product-detail');
        expect(detalhe.product.id).toBe('01t000000000002');
    });

    // Num portatil, depois de descer na grelha, o topo do detalhe fica acima do ecra.
    it('se o detalhe estiver fora do ecra, a pagina desliza ate ele', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        const detalhe = elemento.shadowRoot.querySelector('c-lobauto-product-detail');
        detalhe.getBoundingClientRect = () => ({ top: -400 });
        detalhe.scrollIntoView = jest.fn();

        cartoes(elemento)[7].dispatchEvent(new CustomEvent('productselect', { detail: '01t000000000008' }));
        await esperarDesenho();

        expect(detalhe.scrollIntoView).toHaveBeenCalledWith({ behavior: 'smooth', block: 'start' });
    });

    it('se o detalhe ja estiver a vista, a pagina nao mexe', async () => {
        const elemento = criarCatalogo();
        getProducts.emit(produtos(14));
        await esperarDesenho();
        const detalhe = elemento.shadowRoot.querySelector('c-lobauto-product-detail');
        detalhe.getBoundingClientRect = () => ({ top: 250 });
        detalhe.scrollIntoView = jest.fn();

        cartoes(elemento)[0].dispatchEvent(new CustomEvent('productselect', { detail: '01t000000000001' }));
        await esperarDesenho();

        expect(detalhe.scrollIntoView).not.toHaveBeenCalled();
    });
});
