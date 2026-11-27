import { createElement } from 'lwc';
import LobautoWebToLead from 'c/lobautoWebToLead';
import { CurrentPageReference } from 'lightning/navigation';

// Cria o componente e poe-no na pagina, que e o que faz o LWC desenha-lo.
function criarFormulario() {
    const elemento = createElement('c-lobauto-web-to-lead', {
        is: LobautoWebToLead
    });
    document.body.appendChild(elemento);
    return elemento;
}

// Le o valor de um campo escondido pelo nome com que segue para o Salesforce.
function valorDoCampoEscondido(elemento, nome) {
    const campo = elemento.shadowRoot.querySelector(`input[type="hidden"][name="${nome}"]`);
    return campo ? campo.value : null;
}

describe('c-lobauto-web-to-lead', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    // O componente ja rebentou no construtor uma vez e a pagina ficava vazia.
    // Este teste garante que ele desenha sempre o formulario.
    it('desenha o formulario', () => {
        const elemento = criarFormulario();

        const formulario = elemento.shadowRoot.querySelector('form');
        expect(formulario).not.toBeNull();
        expect(formulario.method).toBe('post');
        expect(formulario.getAttribute('action')).toContain('webto.salesforce.com');
    });

    it('envia os campos tecnicos que o Web-to-Lead precisa', () => {
        const elemento = criarFormulario();

        expect(valorDoCampoEscondido(elemento, 'oid')).toBe('00DgK00000VcU2D');
        expect(valorDoCampoEscondido(elemento, 'recordType')).toBe('012gK000005lcN8');
        expect(valorDoCampoEscondido(elemento, 'lead_source')).toBe('Web');
    });

    // O Web-to-Lead precisa de um endereco completo. Um caminho como "/" deixava
    // o visitante numa pagina em branco do salesforce.com depois de enviar.
    it('transforma a pagina de agradecimento num endereco completo', () => {
        const elemento = criarFormulario();

        const retorno = valorDoCampoEscondido(elemento, 'retURL');
        expect(retorno).toBe(`${window.location.origin}/`);
    });

    it('so pede a matricula depois de ligar a retoma', () => {
        const elemento = criarFormulario();

        // O LWC reescreve os "id", por isso procuramos pelo nome do campo.
        const matricula = 'input[name="00NgK00004oQQ05"]';
        expect(elemento.shadowRoot.querySelector(matricula)).toBeNull();

        const interruptor = elemento.shadowRoot.querySelector('.switch__input');
        interruptor.checked = true;
        interruptor.dispatchEvent(new CustomEvent('change'));

        return Promise.resolve().then(() => {
            expect(elemento.shadowRoot.querySelector(matricula)).not.toBeNull();
        });
    });

    // Zero no cursor significa "prefiro nao indicar": nesse caso nao pode seguir
    // valor nenhum para o Lead.
    it('nao envia orcamento enquanto o cursor estiver a zero', () => {
        const elemento = criarFormulario();

        expect(valorDoCampoEscondido(elemento, '00NgK00004oQQ09')).toBe('');

        const cursor = elemento.shadowRoot.querySelector('.slider');
        cursor.value = '45000';
        cursor.dispatchEvent(new CustomEvent('input'));

        return Promise.resolve().then(() => {
            expect(valorDoCampoEscondido(elemento, '00NgK00004oQQ09')).toBe('45000');
        });
    });

    // A pagina de um modelo e o simulador abrem os contactos com a mensagem ja
    // escrita no endereco (?mensagem=...). O visitante so tem de a confirmar.
    it('preenche a mensagem que vem no endereco da pagina', () => {
        const elemento = criarFormulario();
        CurrentPageReference.emit({
            type: 'comm__namedPage',
            state: { mensagem: 'Tenho interesse no Mercedes-Benz C 220 d.' }
        });

        return Promise.resolve().then(() => {
            const mensagem = elemento.shadowRoot.querySelector('textarea[name="description"]');
            expect(mensagem.value).toBe('Tenho interesse no Mercedes-Benz C 220 d.');
        });
    });
});
