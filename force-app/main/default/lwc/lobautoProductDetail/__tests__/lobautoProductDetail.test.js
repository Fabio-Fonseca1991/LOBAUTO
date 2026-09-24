import { createElement } from 'lwc';
import LobautoProductDetail from 'c/lobautoProductDetail';

const CARRO = {
    id: '01t000000000001',
    name: 'GLC 300 e 4MATIC',
    price: 68500,
    imageUrl: null,
    isVehicle: true
};

const PECA_SEM_PRECO = {
    id: '01t000000000003',
    name: 'Kit de Travões',
    price: null,
    imageUrl: null,
    isVehicle: false
};

function criarDetalhe(produto) {
    const elemento = createElement('c-lobauto-product-detail', { is: LobautoProductDetail });
    elemento.product = produto;
    document.body.appendChild(elemento);
    return elemento;
}

function camposMostrados(elemento) {
    return Array.from(elemento.shadowRoot.querySelectorAll('lightning-output-field')).map((campo) => campo.fieldName);
}

describe('c-lobauto-product-detail', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('sem produto pede para escolher um', () => {
        const elemento = criarDetalhe(undefined);

        expect(elemento.shadowRoot.textContent).toContain('Seleciona um produto para ver os detalhes.');
        expect(elemento.shadowRoot.querySelector('lightning-record-view-form')).toBeNull();
    });

    it('numa viatura mostra as caracteristicas tecnicas', () => {
        const elemento = criarDetalhe(CARRO);

        const formulario = elemento.shadowRoot.querySelector('lightning-record-view-form');
        expect(formulario.recordId).toBe('01t000000000001');
        expect(formulario.objectApiName).toBe('Product2');
        expect(camposMostrados(elemento)).toEqual([
            'Family',
            'ProductCode',
            'SerieModeloMercedes__c',
            'Segmento__c',
            'TipoDeCarrocaria__c',
            'Combustivel__c',
            'Transmissao__c',
            'Tracao__c',
            'PotenciaCv__c',
            'AnoDoModelo__c',
            'NumeroDeLugares__c',
            'NumeroDePortas__c',
            'ConsumoCombinadoL100km__c',
            'EmissoesCO2GKm__c',
            'GarantiaMeses__c'
        ]);
    });

    it('numa peca ou plano mostra codigo, descricao e duracao', () => {
        const elemento = criarDetalhe(PECA_SEM_PRECO);

        expect(camposMostrados(elemento)).toEqual(['Family', 'ProductCode', 'Description', 'DuracaoDoPlanoMeses__c']);
    });

    it('mostra o nome e o preco em euros', () => {
        const elemento = criarDetalhe(CARRO);

        expect(elemento.shadowRoot.querySelector('h2').textContent).toBe('GLC 300 e 4MATIC');
        const preco = elemento.shadowRoot.querySelector('lightning-formatted-number');
        expect(preco.value).toBe(68500);
        expect(preco.currencyCode).toBe('EUR');
    });

    it('sem preco diz "Sem preço"', () => {
        const elemento = criarDetalhe(PECA_SEM_PRECO);

        expect(elemento.shadowRoot.textContent).toContain('Sem preço');
        expect(elemento.shadowRoot.querySelector('lightning-formatted-number')).toBeNull();
    });

    it('tem o botao para abrir o registo', () => {
        const elemento = criarDetalhe(CARRO);

        const botao = elemento.shadowRoot.querySelector('lightning-button');
        expect(botao.label).toBe('Abrir registo');
    });

    it('se a imagem falhar volta ao icone', async () => {
        const elemento = criarDetalhe({ ...CARRO, imageUrl: 'https://example.com/nao-existe.jpg' });

        elemento.shadowRoot.querySelector('img').dispatchEvent(new CustomEvent('error'));
        await Promise.resolve();

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon').iconName).toBe('standard:product');
    });
});
