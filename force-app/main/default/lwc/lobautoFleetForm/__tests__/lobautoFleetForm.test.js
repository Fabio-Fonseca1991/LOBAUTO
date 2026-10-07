import { createElement } from 'lwc';
import LobautoFleetForm from 'c/lobautoFleetForm';

function criarFormulario() {
    const elemento = createElement('c-lobauto-fleet-form', { is: LobautoFleetForm });
    document.body.appendChild(elemento);
    return elemento;
}

function campoEscondido(elemento, nome) {
    const campo = elemento.shadowRoot.querySelector(`input[type="hidden"][name="${nome}"]`);
    return campo ? campo.value : null;
}

describe('c-lobauto-fleet-form', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('cria uma lead de empresa (Empresa B2B) com origem Web', () => {
        const elemento = criarFormulario();

        expect(campoEscondido(elemento, 'recordType')).toBe('012gK000005lcN7');
        expect(campoEscondido(elemento, 'lead_source')).toBe('Web');
    });

    it('a empresa e obrigatoria', () => {
        const elemento = criarFormulario();

        const empresa = elemento.shadowRoot.querySelector('input[name="company"]');
        expect(empresa.required).toBe(true);
    });

    it('o tipo de frota escolhido define a gama de interesse', () => {
        const elemento = criarFormulario();

        const tipo = elemento.shadowRoot.querySelector('select[name="00NgK00004oQQ0D"]');
        tipo.value = 'Pesados';
        tipo.dispatchEvent(new CustomEvent('change'));

        return Promise.resolve().then(() => {
            expect(campoEscondido(elemento, '00NgK00004oQQ04')).toBe('Mercedes-Benz Trucks');
        });
    });

    it('uma frota mista nao escolhe gama', () => {
        const elemento = criarFormulario();

        const tipo = elemento.shadowRoot.querySelector('select[name="00NgK00004oQQ0D"]');
        tipo.value = 'Mista';
        tipo.dispatchEvent(new CustomEvent('change'));

        return Promise.resolve().then(() => {
            expect(campoEscondido(elemento, '00NgK00004oQQ04')).toBe('');
        });
    });
});
