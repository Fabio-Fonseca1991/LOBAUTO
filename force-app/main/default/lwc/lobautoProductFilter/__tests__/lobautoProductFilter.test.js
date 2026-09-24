import { createElement } from 'lwc';
import LobautoProductFilter from 'c/lobautoProductFilter';

const OPCOES = {
    families: [{ label: 'Mercedes-Benz Cars', value: 'Mercedes-Benz Cars' }],
    tiposDeViatura: [{ label: 'Ligeiro', value: 'Ligeiro' }],
    series: [{ label: 'GLC', value: 'GLC' }],
    segmentos: [{ label: 'SUV', value: 'SUV' }],
    combustiveis: [{ label: 'Diesel', value: 'Diesel' }],
    transmissoes: [{ label: 'Automática', value: 'Automática' }],
    anos: [{ label: '2026', value: '2026' }]
};

// O mesmo formato que emptyFilters() no componente pai.
const SEM_FILTROS = {
    searchTerm: '',
    families: [],
    priceMin: null,
    priceMax: null,
    tiposDeViatura: [],
    serie: '',
    segmentos: [],
    combustiveis: [],
    transmissoes: [],
    anos: [],
    potenciaMin: null,
    potenciaMax: null
};

function criarFiltros() {
    const elemento = createElement('c-lobauto-product-filter', { is: LobautoProductFilter });
    elemento.options = OPCOES;
    elemento.value = SEM_FILTROS;
    document.body.appendChild(elemento);
    return elemento;
}

// O campo do filtro com este nome (o atributo data-name).
function campo(elemento, nome) {
    return elemento.shadowRoot.querySelector(`[data-name="${nome}"]`);
}

function mudar(elementoDoCampo, valor) {
    elementoDoCampo.dispatchEvent(new CustomEvent('change', { detail: { value: valor } }));
}

describe('c-lobauto-product-filter', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('envia o estado completo quando se escolhe uma familia', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'families'), ['Mercedes-Benz Cars']);

        expect(aoMudar).toHaveBeenCalledTimes(1);
        expect(aoMudar.mock.calls[0][0].detail).toEqual({ ...SEM_FILTROS, families: ['Mercedes-Benz Cars'] });
    });

    it('envia o texto da pesquisa', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'searchTerm'), 'glc');

        expect(aoMudar.mock.calls[0][0].detail.searchTerm).toBe('glc');
    });

    it('envia a Serie escolhida', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'serie'), 'GLC');

        expect(aoMudar.mock.calls[0][0].detail.serie).toBe('GLC');
    });

    it('transforma o preco em numero e o campo vazio em null', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'priceMin'), '1000');
        mudar(campo(elemento, 'priceMin'), '');

        expect(aoMudar.mock.calls[0][0].detail.priceMin).toBe(1000);
        expect(aoMudar.mock.calls[1][0].detail.priceMin).toBeNull();
    });

    it('transforma a potencia em numero', () => {
        const elemento = criarFiltros();
        const aoMudar = jest.fn();
        elemento.addEventListener('filterchange', aoMudar);

        mudar(campo(elemento, 'potenciaMax'), '300');

        expect(aoMudar.mock.calls[0][0].detail.potenciaMax).toBe(300);
    });

    it('a Serie tem a opcao Todas primeiro', () => {
        const elemento = criarFiltros();

        const opcoes = campo(elemento, 'serie').options;
        expect(opcoes[0]).toEqual({ label: 'Todas', value: '' });
        expect(opcoes[1]).toEqual({ label: 'GLC', value: 'GLC' });
    });

    it('mostra todos os grupos de filtros', () => {
        const elemento = criarFiltros();

        const nomes = ['searchTerm', 'families', 'priceMin', 'priceMax', 'tiposDeViatura', 'serie', 'segmentos'];
        const maisNomes = ['combustiveis', 'transmissoes', 'anos', 'potenciaMin', 'potenciaMax'];
        [...nomes, ...maisNomes].forEach((nome) => {
            expect(campo(elemento, nome)).not.toBeNull();
        });
    });

    it('o botao Limpar envia o evento clear', () => {
        const elemento = criarFiltros();
        const aoLimpar = jest.fn();
        elemento.addEventListener('clear', aoLimpar);

        elemento.shadowRoot.querySelector('lightning-button').click();

        expect(aoLimpar).toHaveBeenCalledTimes(1);
    });
});
