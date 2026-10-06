import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getGrupos from '@salesforce/apex/AgendaComercial.grupos';

// A agenda da pagina inicial do comercial: o que tem marcado nos proximos 14
// dias, o que ja passou sem seguimento (Atrasado) e os contratos que acabam em
// breve (A renovar). Quem junta as datas dos varios registos e o Apex
// AgendaComercial; este cartao so as mostra, e cada linha abre o seu registo.
export default class LobautoAgenda extends LightningElement {
    // A resposta inteira do wire, que o botao Atualizar volta a pedir.
    resposta;
    grupos;
    errorMessage;

    @wire(getGrupos)
    receberGrupos(resposta) {
        this.resposta = resposta;
        const { data, error } = resposta;
        if (data) {
            this.grupos = data.map(prepararGrupo);
            this.errorMessage = undefined;
        } else if (error) {
            this.errorMessage = readErrorMessage(error);
        }
    }

    get carregando() {
        return !this.grupos && !this.errorMessage;
    }

    get vazia() {
        return Array.isArray(this.grupos) && this.grupos.length === 0;
    }

    atualizar() {
        return refreshApex(this.resposta);
    }
}

// O que o HTML precisa de cada grupo: a cor do titulo e, em cada linha, o
// endereco do registo e se mostra a data (num dia normal ela ja esta no titulo).
function prepararGrupo(grupo) {
    const mostraData = grupo.atrasado || grupo.renovar;
    return {
        ...grupo,
        classeDoTitulo: grupo.atrasado
            ? 'slds-text-title_caps slds-text-color_error slds-m-bottom_xx-small'
            : 'slds-text-title_caps slds-m-bottom_xx-small',
        itens: grupo.itens.map((item) => ({
            ...item,
            url: '/lightning/r/' + item.registoId + '/view',
            mostraData
        }))
    };
}

function readErrorMessage(error) {
    if (error && error.body && error.body.message) {
        return error.body.message;
    }
    return 'Não foi possível carregar a agenda.';
}
