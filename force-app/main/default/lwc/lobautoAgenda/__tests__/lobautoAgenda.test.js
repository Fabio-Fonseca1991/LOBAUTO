import { createElement } from 'lwc';
import LobautoAgenda from 'c/lobautoAgenda';
import getGrupos from '@salesforce/apex/AgendaComercial.grupos';

jest.mock(
    '@salesforce/apex/AgendaComercial.grupos',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

const PROPOSTA = '0Q0000000000001';
const NEGOCIO = '006000000000001';

function item(tipo, titulo, registoId, quando) {
    return {
        tipo,
        titulo,
        detalhe: 'Frota Delta',
        icone: 'standard:quotes',
        registoId,
        quando,
        chave: registoId + '-' + tipo
    };
}

// A agenda como o Apex a devolve: um grupo de atrasados e um dia.
function agenda() {
    return [
        {
            titulo: 'Atrasado',
            atrasado: true,
            renovar: false,
            itens: [item('Proposta expirou', 'Frota Delta', PROPOSTA, '02/10')]
        },
        {
            titulo: 'qui 08/10',
            atrasado: false,
            renovar: false,
            itens: [item('Entrega', 'Delta- 5 carrinhas', NEGOCIO, '08/10')]
        }
    ];
}

function criarAgenda() {
    const elemento = createElement('c-lobauto-agenda', { is: LobautoAgenda });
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

describe('c-lobauto-agenda', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('mostra cada grupo com as suas linhas, e cada linha abre o registo', async () => {
        const elemento = criarAgenda();
        getGrupos.emit(agenda());
        await esperarDesenho();

        const conteudo = texto(elemento);
        expect(conteudo).toContain('Atrasado');
        expect(conteudo).toContain('qui 08/10');
        expect(conteudo).toContain('Frota Delta');
        expect(conteudo).toContain('Delta- 5 carrinhas');
        const ligacoes = [...elemento.shadowRoot.querySelectorAll('a')].map((a) => a.getAttribute('href'));
        expect(ligacoes).toContain('/lightning/r/' + PROPOSTA + '/view');
        expect(ligacoes).toContain('/lightning/r/' + NEGOCIO + '/view');
    });

    it('os atrasados aparecem a vermelho e com a data em que passaram', async () => {
        const elemento = criarAgenda();
        getGrupos.emit(agenda());
        await esperarDesenho();

        const titulos = [...elemento.shadowRoot.querySelectorAll('h3')];
        const atrasado = titulos.find((h3) => h3.textContent === 'Atrasado');
        expect(atrasado.className).toContain('slds-text-color_error');
        expect(texto(elemento)).toContain('Proposta expirou · 02/10');
        // Num dia normal a data ja esta no titulo do grupo.
        expect(texto(elemento)).not.toContain('Entrega · 08/10');
    });

    it('sem nada marcado diz que a agenda esta livre', async () => {
        const elemento = criarAgenda();
        getGrupos.emit([]);
        await esperarDesenho();

        expect(texto(elemento)).toContain('Nada marcado para os próximos 14 dias.');
    });

    it('um erro do servidor aparece no cartao', async () => {
        const elemento = criarAgenda();
        getGrupos.error({ message: 'Sem acesso' });
        await esperarDesenho();

        expect(texto(elemento)).toContain('Sem acesso');
    });
});
