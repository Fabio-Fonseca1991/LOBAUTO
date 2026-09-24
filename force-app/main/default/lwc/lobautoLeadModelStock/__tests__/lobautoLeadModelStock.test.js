import { createElement } from 'lwc';
import LobautoLeadModelStock from 'c/lobautoLeadModelStock';
import { getRecord } from 'lightning/uiRecordApi';
import getModelStock from '@salesforce/apex/LobautoModelStockController.getModelStock';

// A navegacao de teste do Salesforce nao guarda nada; esta regista cada pedido
// para o teste poder ver que registo o cartao mandou abrir.
const mockNavigate = jest.fn();
jest.mock('lightning/navigation', () => {
    const Navigate = Symbol('Navigate');
    const NavigationMixin = (Base) =>
        class extends Base {
            [Navigate](pedido) {
                mockNavigate(pedido);
            }
        };
    NavigationMixin.Navigate = Navigate;
    return { NavigationMixin };
});

jest.mock(
    '@salesforce/apex/LobautoModelStockController.getModelStock',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

const MODELO_GLC = '01t000000000GLC';
const MODELO_CLASSE_A = '01t00000000000A';

// A lead como o getRecord a devolve, so com o campo que o cartao pede.
function lead(modeloId) {
    return { apiName: 'Lead', fields: { ModeloDeInteresse__c: { value: modeloId } } };
}

function viaturas(quantidade) {
    const lista = [];
    for (let numero = 1; numero <= quantidade; numero++) {
        lista.push({
            id: `02i00000000000${numero}`,
            name: `GLC 300 e - AA-00-0${numero}`,
            matricula: `AA-00-0${numero}`,
            condicao: 'Novo',
            corExterior: 'Branco Polar',
            quilometragem: 20,
            localizacao: 'Stand Lobauto Porto',
            price: 68200
        });
    }
    return lista;
}

function modelo(quantidade) {
    return {
        id: MODELO_GLC,
        name: 'Mercedes-Benz GLC 300 e 4MATIC',
        imageUrl: 'https://images.unsplash.com/photo-glc',
        serie: 'GLC',
        combustivel: 'Híbrido Plug-in',
        potenciaCv: 313,
        cars: viaturas(quantidade)
    };
}

function criarCartao() {
    const elemento = createElement('c-lobauto-lead-model-stock', { is: LobautoLeadModelStock });
    elemento.recordId = '00Q000000000001';
    document.body.appendChild(elemento);
    return elemento;
}

// Deixa o LWC voltar a desenhar depois de uma mudanca.
async function esperarDesenho() {
    await Promise.resolve();
    await Promise.resolve();
}

function linhas(elemento) {
    return elemento.shadowRoot.querySelectorAll('button.c-car');
}

function botao(elemento, texto) {
    return Array.from(elemento.shadowRoot.querySelectorAll('lightning-button')).find(
        (encontrado) => encontrado.label === texto
    );
}

describe('c-lobauto-lead-model-stock', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('sem modelo de interesse mostra a mensagem e nao pede o stock', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(null));
        await esperarDesenho();

        expect(elemento.shadowRoot.textContent).toContain('Este lead ainda não tem modelo de interesse.');
        expect(getModelStock.getLastConfig().modelId).toBeUndefined();
    });

    it('mostra a fotografia, o nome, os dados do modelo e as viaturas', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.emit(modelo(3));
        await esperarDesenho();

        expect(elemento.shadowRoot.querySelector('img').getAttribute('src')).toBe(
            'https://images.unsplash.com/photo-glc'
        );
        const texto = elemento.shadowRoot.textContent;
        expect(texto).toContain('GLC · Híbrido Plug-in · 313 cv');
        expect(texto).toContain('3 viaturas em stock');
        expect(texto).toContain('Branco Polar · 20 km · Stand Lobauto Porto');
        expect(botao(elemento, 'Mercedes-Benz GLC 300 e 4MATIC')).toBeDefined();
        expect(linhas(elemento)).toHaveLength(3);
    });

    it('com mais de 5 viaturas mostra 5 e o botao para ver todas', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.emit(modelo(7));
        await esperarDesenho();

        expect(linhas(elemento)).toHaveLength(5);

        botao(elemento, 'Mostrar todas (7)').click();
        await esperarDesenho();

        expect(linhas(elemento)).toHaveLength(7);
        expect(botao(elemento, 'Mostrar menos')).toBeDefined();
    });

    it('sem viaturas em stock diz isso mesmo', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.emit(modelo(0));
        await esperarDesenho();

        expect(elemento.shadowRoot.textContent).toContain('Sem viaturas deste modelo em stock.');
        expect(linhas(elemento)).toHaveLength(0);
    });

    it('se a fotografia falhar mostra o icone do produto', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.emit(modelo(1));
        await esperarDesenho();

        elemento.shadowRoot.querySelector('img').dispatchEvent(new CustomEvent('error'));
        await esperarDesenho();

        expect(elemento.shadowRoot.querySelector('img')).toBeNull();
        expect(elemento.shadowRoot.querySelector('lightning-icon').iconName).toBe('standard:product');
    });

    it('um erro do servidor aparece no cartao', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.error({ message: 'Sem acesso ao stock' });
        await esperarDesenho();

        expect(elemento.shadowRoot.textContent).toContain('Sem acesso ao stock');
    });

    it('clicar numa viatura abre o registo dela', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.emit(modelo(2));
        await esperarDesenho();

        linhas(elemento)[1].click();

        expect(mockNavigate).toHaveBeenCalledWith({
            type: 'standard__recordPage',
            attributes: { recordId: '02i000000000002', actionName: 'view' }
        });
    });

    it('se o modelo mudar na lead, o cartao pede o stock do novo modelo', async () => {
        criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        expect(getModelStock.getLastConfig().modelId).toBe(MODELO_GLC);

        getRecord.emit(lead(MODELO_CLASSE_A));
        await esperarDesenho();

        expect(getModelStock.getLastConfig().modelId).toBe(MODELO_CLASSE_A);
    });

    it('quando o modelo muda, esquece o anterior enquanto carrega o novo', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead(MODELO_GLC));
        await esperarDesenho();
        getModelStock.error({ message: 'Erro do modelo antigo' });
        await esperarDesenho();

        getRecord.emit(lead(MODELO_CLASSE_A));
        await esperarDesenho();

        expect(elemento.shadowRoot.textContent).not.toContain('Erro do modelo antigo');
        expect(elemento.shadowRoot.querySelector('lightning-spinner')).not.toBeNull();
    });
});
