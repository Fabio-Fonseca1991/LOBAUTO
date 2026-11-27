import { LightningElement, api } from 'lwc';

// Endereco do Web-to-Lead e identificadores do org, como no formulario de
// particulares (lobautoWebToLead).
const WEB_TO_LEAD_URL = 'https://webto.salesforce.com/servlet/servlet.WebToLead?encoding=UTF-8';
const ORG_ID = '00DgK00000VcU2D';
// Lead > tipo de registo "Empresa B2B". O fluxo "Marcar o Tipo das Leads da
// Web" volta a pô-lo, porque o Web-to-Lead nao o grava: uma lead com empresa
// fica Empresa B2B e vai para o comercial de frotas.
const RECORD_TYPE_B2B = '012gK000005lcN7';

// A gama de interesse (Lead.InteresseComercial__c) que cada tipo de frota pede.
// Uma frota mista pode juntar gamas, por isso fica sem gama.
const GAMA_DO_TIPO = {
    Ligeiros: 'Mercedes-Benz Cars',
    'Comerciais Ligeiros': 'Mercedes-Benz Vans',
    Pesados: 'Mercedes-Benz Trucks'
};

/**
 * Formulario de contacto de frotas (empresas) do site Lobauto. Faz um POST
 * directo para o Web-to-Lead, como um formulario HTML normal: o componente nao
 * chama Apex nem grava nada por si. Cria uma lead Empresa B2B, que o
 * comercial de frotas qualifica.
 */
export default class LobautoFleetForm extends LightningElement {
    @api returnUrl = '/';

    tipoDeFrota = '';

    get formAction() {
        return `${WEB_TO_LEAD_URL}&orgId=${ORG_ID}`;
    }

    get orgId() {
        return ORG_ID;
    }

    get recordTypeId() {
        return RECORD_TYPE_B2B;
    }

    /** O Web-to-Lead pede um endereco completo para onde voltar depois de enviar. */
    get returnUrlValue() {
        return new URL(this.returnUrl || '/', window.location.origin).href;
    }

    get gamaDeInteresse() {
        return GAMA_DO_TIPO[this.tipoDeFrota] || '';
    }

    handleTipoDeFrota(event) {
        this.tipoDeFrota = event.target.value;
    }
}
