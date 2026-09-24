import { emptyFilters, filterProducts, buildFilterOptions } from '../productFilters';

const CARRO = {
    id: '01t000000000001',
    name: 'GLC 300 e 4MATIC',
    productCode: 'GLC300E',
    family: 'Mercedes-Benz Cars',
    price: 68500,
    isVehicle: true,
    tipoDeViatura: 'Ligeiro',
    serie: 'GLC',
    segmento: 'SUV',
    combustivel: 'Híbrido Plug-in',
    transmissao: 'Automática',
    potenciaCv: 313,
    anoModelo: 2026
};

const CARRINHA = {
    id: '01t000000000002',
    name: 'Vito Tourer 116 CDI',
    productCode: 'VITO116',
    family: 'Mercedes-Benz Vans',
    price: 45900,
    isVehicle: true,
    tipoDeViatura: 'Comercial Ligeiro',
    serie: 'Vito',
    segmento: null,
    combustivel: 'Diesel',
    transmissao: 'Manual',
    potenciaCv: 136,
    anoModelo: 2025
};

const PECA = {
    id: '01t000000000003',
    name: 'Kit de Travões (dianteiro)',
    productCode: 'SRV-001',
    family: 'Peças e Serviços',
    price: 45.5,
    isVehicle: false,
    tipoDeViatura: null,
    serie: null,
    segmento: null,
    combustivel: null,
    transmissao: null,
    potenciaCv: null,
    anoModelo: null
};

const PLANO_SEM_PRECO = {
    id: '01t000000000004',
    name: 'Manutenção Integral 36 meses',
    productCode: 'PLN-036',
    family: 'Planos de Manutenção',
    price: null,
    isVehicle: false,
    tipoDeViatura: null,
    serie: null,
    segmento: null,
    combustivel: null,
    transmissao: null,
    potenciaCv: null,
    anoModelo: null
};

const TODOS = [CARRO, CARRINHA, PECA, PLANO_SEM_PRECO];

// Os filtros vazios com so as alteracoes que o teste quer.
function comFiltros(alteracoes) {
    return { ...emptyFilters(), ...alteracoes };
}

function nomes(produtos) {
    return produtos.map((produto) => produto.name);
}

describe('filterProducts', () => {
    it('sem filtros devolve todos os produtos', () => {
        expect(filterProducts(TODOS, emptyFilters())).toEqual(TODOS);
    });

    it('pesquisa no nome sem ligar a maiusculas', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'glc' })))).toEqual([CARRO.name]);
    });

    it('pesquisa no codigo do produto', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'srv-' })))).toEqual([PECA.name]);
    });

    it('ignora os espacos a volta da pesquisa', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: '  vito  ' })))).toEqual([CARRINHA.name]);
    });

    it('pesquisa sem acentos encontra nomes com acentos', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'travoes' })))).toEqual([PECA.name]);
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'manutencao' })))).toEqual([PLANO_SEM_PRECO.name]);
    });

    it('pesquisa com acentos tambem encontra', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: 'Travões' })))).toEqual([PECA.name]);
    });

    it('procura simbolos como texto normal', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ searchTerm: '(dianteiro' })))).toEqual([PECA.name]);
        expect(filterProducts(TODOS, comFiltros({ searchTerm: '%' }))).toEqual([]);
        expect(filterProducts(TODOS, comFiltros({ searchTerm: '*' }))).toEqual([]);
    });

    it('varias opcoes do mesmo grupo combinam com OU', () => {
        const filtros = comFiltros({ families: ['Mercedes-Benz Cars', 'Peças e Serviços'] });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRO.name, PECA.name]);
    });

    it('grupos diferentes combinam com E', () => {
        const filtros = comFiltros({
            families: ['Mercedes-Benz Cars', 'Mercedes-Benz Vans'],
            combustiveis: ['Diesel']
        });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRINHA.name]);
    });

    it('os limites de preco incluem as pontas', () => {
        const filtros = comFiltros({ priceMin: 45.5, priceMax: 45900 });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRINHA.name, PECA.name]);
    });

    it('com um limite de preco, o produto sem preco fica de fora', () => {
        const filtros = comFiltros({ priceMax: 100000 });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRO.name, CARRINHA.name, PECA.name]);
    });

    it('um minimo maior que o maximo nao devolve nada', () => {
        expect(filterProducts(TODOS, comFiltros({ priceMin: 1000, priceMax: 10 }))).toEqual([]);
    });

    it('a Serie vazia quer dizer Todas', () => {
        expect(filterProducts(TODOS, comFiltros({ serie: '' }))).toEqual(TODOS);
        expect(nomes(filterProducts(TODOS, comFiltros({ serie: 'Vito' })))).toEqual([CARRINHA.name]);
    });

    it('qualquer filtro de viatura tira as pecas e os planos', () => {
        const filtros = comFiltros({ combustiveis: ['Diesel', 'Híbrido Plug-in'] });
        expect(nomes(filterProducts(TODOS, filtros))).toEqual([CARRO.name, CARRINHA.name]);
    });

    it('o tipo de viatura filtra pelo tipo de registo das viaturas', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ tiposDeViatura: ['Ligeiro'] })))).toEqual([CARRO.name]);
    });

    it('o ano compara com o texto das caixas de escolha', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ anos: ['2026'] })))).toEqual([CARRO.name]);
    });

    it('a potencia usa minimo e maximo', () => {
        expect(nomes(filterProducts(TODOS, comFiltros({ potenciaMin: 200 })))).toEqual([CARRO.name]);
        expect(nomes(filterProducts(TODOS, comFiltros({ potenciaMax: 136 })))).toEqual([CARRINHA.name]);
    });
});

describe('buildFilterOptions', () => {
    it('tira os valores distintos, ordenados e sem vazios', () => {
        const opcoes = buildFilterOptions(TODOS);

        expect(opcoes.families).toEqual([
            { label: 'Mercedes-Benz Cars', value: 'Mercedes-Benz Cars' },
            { label: 'Mercedes-Benz Vans', value: 'Mercedes-Benz Vans' },
            { label: 'Peças e Serviços', value: 'Peças e Serviços' },
            { label: 'Planos de Manutenção', value: 'Planos de Manutenção' }
        ]);
        expect(opcoes.segmentos).toEqual([{ label: 'SUV', value: 'SUV' }]);
        expect(opcoes.anos).toEqual([
            { label: '2025', value: '2025' },
            { label: '2026', value: '2026' }
        ]);
        expect(opcoes.series).toEqual([
            { label: 'GLC', value: 'GLC' },
            { label: 'Vito', value: 'Vito' }
        ]);
    });

    it('sem produtos devolve listas vazias', () => {
        const opcoes = buildFilterOptions([]);
        expect(opcoes.families).toEqual([]);
        expect(opcoes.series).toEqual([]);
        expect(opcoes.anos).toEqual([]);
    });
});

describe('emptyFilters', () => {
    it('devolve um objecto novo de cada vez', () => {
        const primeiro = emptyFilters();
        const segundo = emptyFilters();
        expect(primeiro).toEqual(segundo);
        expect(primeiro).not.toBe(segundo);
        expect(primeiro.families).not.toBe(segundo.families);
    });
});
