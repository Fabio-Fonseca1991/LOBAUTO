import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import EMPRESA from '@salesforce/schema/Lead.Company';
import getCliente from '@salesforce/apex/LobautoClienteDaLeadController.getCliente';

// O cartao "Ja e cliente?" da lead de frota: se a empresa da lead ja e cliente
// da Lobauto, mostra a conta e o que ela ja tem (negocios, viaturas e contratos
// de manutencao). Se nao for, diz que e uma empresa nova.
export default class LobautoLeadCliente extends NavigationMixin(LightningElement) {
    @api recordId;

    // O nome da empresa na lead. Enquanto for undefined o Apex nao e chamado.
    empresa;
    // Passa a true quando o servidor responde. Uma resposta vazia (null) tambem
    // e resposta: quer dizer que a empresa ainda nao e cliente.
    respondeu = false;
    cliente;
    errorMessage;

    // Le a empresa da lead pelo Lightning Data Service: quando o comercial muda
    // a empresa e grava, este metodo corre outra vez e o cartao segue a nova.
    @wire(getRecord, { recordId: '$recordId', fields: [EMPRESA] })
    receiveLead({ data, error }) {
        if (data) {
            const empresa = getFieldValue(data, EMPRESA) || undefined;
            if (empresa !== this.empresa) {
                this.esquecerCliente();
            }
            this.empresa = empresa;
        } else if (error) {
            this.errorMessage = readErrorMessage(error);
        }
    }

    // Quando a empresa muda, o cartao esquece a anterior e mostra o spinner ate
    // chegar a resposta para a nova.
    esquecerCliente() {
        this.cliente = undefined;
        this.errorMessage = undefined;
        this.respondeu = false;
    }

    @wire(getCliente, { empresa: '$empresa' })
    receiveCliente({ data, error }) {
        if (error) {
            this.errorMessage = readErrorMessage(error);
            this.respondeu = true;
        } else if (data !== undefined) {
            this.cliente = data;
            this.respondeu = true;
        }
    }

    get empresaNova() {
        return this.respondeu && !this.cliente;
    }

    get negocios() {
        return this.cliente.negocios;
    }

    get hasNegocios() {
        return this.negocios.length > 0;
    }

    get negociosLabel() {
        return `Negócios (${this.negocios.length})`;
    }

    // A matricula (ou o nome, se nao houver matricula), o modelo e o fim do
    // contrato de manutencao da viatura, se ela tiver um.
    get viaturas() {
        return this.cliente.viaturas.map((viatura) => ({
            id: viatura.Id,
            titulo: viatura.Matricula__c || viatura.Name,
            modelo: viatura.Product2 ? viatura.Product2.Name : '',
            fimDoContrato: viatura.ContratoFrota__r ? viatura.ContratoFrota__r.EndDate : null
        }));
    }

    get hasViaturas() {
        return this.cliente.viaturas.length > 0;
    }

    get viaturasLabel() {
        return `Viaturas (${this.cliente.viaturas.length})`;
    }

    get contratos() {
        return this.cliente.contratos;
    }

    get hasContratos() {
        return this.contratos.length > 0;
    }

    get contratosLabel() {
        return `Contratos de manutenção (${this.contratos.length})`;
    }

    handleOpen(event) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: event.currentTarget.dataset.id, actionName: 'view' }
        });
    }
}

// A mensagem de um erro do Apex ou do Lightning Data Service.
function readErrorMessage(error) {
    if (error && error.body && error.body.message) {
        return error.body.message;
    }
    return 'Não foi possível saber se a empresa já é cliente.';
}
