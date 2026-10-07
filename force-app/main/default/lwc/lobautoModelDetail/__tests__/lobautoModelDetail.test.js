import { createElement } from 'lwc';
import LobautoModelDetail from 'c/lobautoModelDetail';
import { CurrentPageReference } from 'lightning/navigation';
import getVehicles from '@salesforce/apex/LobautoVehicleCatalogController.getVehicles';

jest.mock(
    '@salesforce/apex/LobautoVehicleCatalogController.getVehicles',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

const MODELOS = [
    {
        id: '01tAAA',
        name: 'Mercedes-Benz C 220 d',
        modelo: 'Classe C',
        segmento: 'Sedan',
        combustivel: 'Diesel',
        transmissao: 'Automática',
        potenciaCv: 200,
        precoPvp: 52000,
        consumo: 4.9,
        emissoesCo2: 128,
        lugares: 5,
        portas: '4',
        garantiaMeses: 24,
        anoModelo: 2025,
        emStock: 3
    },
    { id: '01tBBB', name: 'Mercedes-Benz GLA 200', modelo: 'GLA', precoPvp: 48000, emStock: 0 }
];

function criarNaPagina(id) {
    const element = createElement('c-lobauto-model-detail', { is: LobautoModelDetail });
    document.body.appendChild(element);
    CurrentPageReference.emit({ type: 'comm__namedPage', state: { id } });
    getVehicles.emit(MODELOS);
    return element;
}

describe('c-lobauto-model-detail', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('mostra o modelo do endereço, com o preço e o stock', async () => {
        const element = criarNaPagina('01tAAA');
        await Promise.resolve();

        const raiz = element.shadowRoot;
        expect(raiz.querySelector('.md__nome').textContent).toBe('Mercedes-Benz C 220 d');
        expect(raiz.querySelector('.md__preco').textContent.replace(/\s/g, '')).toContain('52000');
        expect(raiz.querySelector('.md__disponibilidade').textContent).toContain('3 em stock');
        expect(raiz.textContent).toContain('200 cv');
    });

    it('passa o preço e o nome ao simulador', async () => {
        const element = criarNaPagina('01tAAA');
        await Promise.resolve();

        const simulador = element.shadowRoot.querySelector('c-lobauto-financing-simulator');
        expect(simulador.preco).toBe(52000);
        expect(simulador.nomeDoModelo).toBe('Mercedes-Benz C 220 d');
    });

    it('os botões levam aos contactos com o modelo na mensagem', async () => {
        const element = criarNaPagina('01tAAA');
        await Promise.resolve();

        const testDrive = element.shadowRoot.querySelector('a[data-acao="test-drive"]');
        expect(decodeURIComponent(testDrive.getAttribute('href'))).toContain('test drive ao Mercedes-Benz C 220 d');
    });

    it('sem stock diz que é por encomenda', async () => {
        const element = criarNaPagina('01tBBB');
        await Promise.resolve();

        expect(element.shadowRoot.querySelector('.md__disponibilidade').textContent).toContain('Por encomenda');
    });

    it('um modelo que não existe diz que não foi encontrado', async () => {
        const element = criarNaPagina('01tZZZ');
        await Promise.resolve();

        expect(element.shadowRoot.textContent).toContain('Modelo não encontrado');
    });
});
