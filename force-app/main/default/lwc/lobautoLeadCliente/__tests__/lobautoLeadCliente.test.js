import { createElement } from 'lwc';
import LobautoLeadCliente from 'c/lobautoLeadCliente';
import { getRecord } from 'lightning/uiRecordApi';
import getCliente from '@salesforce/apex/LobautoClienteDaLeadController.getCliente';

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
    '@salesforce/apex/LobautoClienteDaLeadController.getCliente',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

const CONTA = '001000000000001';
const NEGOCIO = '006000000000001';

// A lead como o getRecord a devolve, so com o campo que o cartao pede.
function lead(empresa) {
    return { apiName: 'Lead', fields: { Company: { value: empresa } } };
}

function cliente() {
    return {
        contaId: CONTA,
        nomeDaConta: 'Torre de Palma',
        negocios: [
            {
                Id: NEGOCIO,
                Name: 'Torre de Palma - frota 2026',
                StageName: 'Closed Won',
                Amount: 192500,
                CloseDate: '2026-03-10'
            }
        ],
        viaturas: [
            {
                Id: '02i000000000001',
                Name: 'Classe A 180 d - AB-12-CD',
                Matricula__c: 'AB-12-CD',
                Product2: { Name: 'Mercedes-Benz Classe A 180 d' },
                ContratoFrota__r: { EndDate: '2030-03-09' }
            }
        ],
        contratos: [
            {
                Id: '810000000000001',
                Name: 'Manutenção Torre de Palma',
                StartDate: '2026-03-10',
                EndDate: '2030-03-09'
            }
        ]
    };
}

function criarCartao() {
    const elemento = createElement('c-lobauto-lead-cliente', { is: LobautoLeadCliente });
    elemento.recordId = '00Q000000000001';
    document.body.appendChild(elemento);
    return elemento;
}

// Deixa o LWC voltar a desenhar depois de uma mudanca.
async function esperarDesenho() {
    await Promise.resolve();
    await Promise.resolve();
}

function texto(elemento) {
    return elemento.shadowRoot.textContent;
}

describe('c-lobauto-lead-cliente', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('pede ao servidor a empresa que esta na lead', async () => {
        criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();

        expect(getCliente.getLastConfig().empresa).toBe('Torre de Palma');
    });

    it('uma empresa sem conta aparece como empresa nova', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Empresa Nova, Lda.'));
        await esperarDesenho();
        getCliente.emit(null);
        await esperarDesenho();

        expect(texto(elemento)).toContain('Empresa nova: ainda não é cliente da Lobauto.');
    });

    it('um cliente mostra a conta, os negocios, as viaturas e os contratos', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();
        getCliente.emit(cliente());
        await esperarDesenho();

        const conteudo = texto(elemento);
        expect(conteudo).toContain('Negócios (1)');
        expect(conteudo).toContain('Torre de Palma - frota 2026');
        expect(conteudo).toContain('Closed Won');
        expect(conteudo).toContain('Viaturas (1)');
        expect(conteudo).toContain('AB-12-CD');
        expect(conteudo).toContain('Mercedes-Benz Classe A 180 d');
        expect(conteudo).toContain('Contratos de manutenção (1)');
        expect(conteudo).toContain('Manutenção Torre de Palma');
        const conta = elemento.shadowRoot.querySelector('lightning-button');
        expect(conta.label).toBe('Torre de Palma');
    });

    it('um cliente sem negocios, viaturas nem contratos diz isso em cada parte', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();
        getCliente.emit({ contaId: CONTA, nomeDaConta: 'Torre de Palma', negocios: [], viaturas: [], contratos: [] });
        await esperarDesenho();

        const conteudo = texto(elemento);
        expect(conteudo).toContain('Sem negócios.');
        expect(conteudo).toContain('Sem viaturas.');
        expect(conteudo).toContain('Sem contratos de manutenção.');
    });

    it('um erro do servidor aparece no cartao', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();
        getCliente.error({ message: 'Sem acesso as contas' });
        await esperarDesenho();

        expect(texto(elemento)).toContain('Sem acesso as contas');
    });

    it('clicar na conta abre a conta', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();
        getCliente.emit(cliente());
        await esperarDesenho();

        elemento.shadowRoot.querySelector('lightning-button').click();

        expect(mockNavigate).toHaveBeenCalledWith({
            type: 'standard__recordPage',
            attributes: { recordId: CONTA, actionName: 'view' }
        });
    });

    it('clicar num negocio abre o negocio', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();
        getCliente.emit(cliente());
        await esperarDesenho();

        elemento.shadowRoot.querySelector(`button[data-id="${NEGOCIO}"]`).click();

        expect(mockNavigate).toHaveBeenCalledWith({
            type: 'standard__recordPage',
            attributes: { recordId: NEGOCIO, actionName: 'view' }
        });
    });

    it('se a empresa mudar na lead, pede a nova e esquece a anterior', async () => {
        const elemento = criarCartao();
        getRecord.emit(lead('Torre de Palma'));
        await esperarDesenho();
        getCliente.emit(cliente());
        await esperarDesenho();

        getRecord.emit(lead('Outra Empresa, Lda.'));
        await esperarDesenho();

        expect(getCliente.getLastConfig().empresa).toBe('Outra Empresa, Lda.');
        expect(texto(elemento)).not.toContain('Torre de Palma - frota 2026');
        expect(elemento.shadowRoot.querySelector('lightning-spinner')).not.toBeNull();
    });
});
