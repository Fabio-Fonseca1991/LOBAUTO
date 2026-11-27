import { createElement } from 'lwc';
import LobautoFinancingSimulator from 'c/lobautoFinancingSimulator';

// A navegacao de teste do Salesforce nao guarda nada; esta regista cada pedido
// para o teste poder ver para onde o botao mandou o visitante.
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

function criar(props) {
    const element = createElement('c-lobauto-financing-simulator', { is: LobautoFinancingSimulator });
    Object.assign(element, props);
    document.body.appendChild(element);
    return element;
}

function texto(element, selector) {
    return element.shadowRoot.querySelector(selector).textContent;
}

describe('c-lobauto-financing-simulator', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('mostra a prestação com 20 % de entrada e 48 meses por omissão', () => {
        const element = criar({ preco: 50000, nomeDoModelo: 'Mercedes-Benz C 220 d', taxaAnual: '6.9' });

        // 40 000 € a 48 meses e 6,9 %: 956 € por mês.
        expect(texto(element, '.sim__prestacao').replace(/\s/g, '')).toContain('956');
        expect(texto(element, '.sim__entrada').replace(/\s/g, '')).toContain('10000');
    });

    it('recalcula quando o visitante muda a entrada', async () => {
        const element = criar({ preco: 50000, nomeDoModelo: 'Mercedes-Benz C 220 d', taxaAnual: '6.9' });

        const cursor = element.shadowRoot.querySelector('input[name="entrada"]');
        cursor.value = '50';
        cursor.dispatchEvent(new CustomEvent('input'));
        await Promise.resolve();

        // 25 000 € a 48 meses e 6,9 %: 597 € por mês.
        expect(texto(element, '.sim__prestacao').replace(/\s/g, '')).toContain('597');
    });

    it('pedir proposta leva aos contactos com a simulação na mensagem', () => {
        const element = criar({ preco: 50000, nomeDoModelo: 'Mercedes-Benz C 220 d', taxaAnual: '6.9' });

        element.shadowRoot.querySelector('.sim__pedido').click();

        const pageReference = mockNavigate.mock.calls[0][0];
        expect(pageReference.type).toBe('standard__webPage');
        const url = decodeURIComponent(pageReference.attributes.url);
        expect(url.startsWith('/contactos?mensagem=')).toBe(true);
        expect(url).toContain('Mercedes-Benz C 220 d');
        expect(url).toContain('48 meses');
    });
});
