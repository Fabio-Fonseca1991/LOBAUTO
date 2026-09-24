import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';
import MODELO_DE_INTERESSE from '@salesforce/schema/Lead.ModeloDeInteresse__c';
import getModelStock from '@salesforce/apex/LobautoModelStockController.getModelStock';

// Quantas viaturas se mostram antes do botao "Mostrar todas".
const VIATURAS_VISIVEIS = 5;

// O cartao "Modelo de interesse" da lead: a fotografia e os dados do modelo que
// o cliente quer, e as viaturas desse modelo que estao em stock.
export default class LobautoLeadModelStock extends NavigationMixin(LightningElement) {
    @api recordId;

    // O Id do modelo escolhido na lead. Enquanto for undefined o Apex nao e chamado.
    modelId;
    leadLoaded = false;
    model;
    cars = [];
    errorMessage;
    showAll = false;
    // O endereco de uma fotografia que ja falhou, para nao a tentar mostrar outra vez.
    failedImageUrl = null;

    // Le o modelo da lead pelo Lightning Data Service: quando o comercial muda o
    // modelo e grava, este metodo corre outra vez e o cartao segue o novo modelo.
    @wire(getRecord, { recordId: '$recordId', fields: [MODELO_DE_INTERESSE] })
    receiveLead({ data, error }) {
        if (data) {
            this.leadLoaded = true;
            const modelId = getFieldValue(data, MODELO_DE_INTERESSE) || undefined;
            if (modelId !== this.modelId) {
                this.forgetModel();
            }
            this.modelId = modelId;
        } else if (error) {
            this.errorMessage = readErrorMessage(error);
        }
    }

    // Quando o modelo muda, o cartao esquece o anterior (e um erro que ele tenha
    // dado) e mostra o spinner ate chegar o novo.
    forgetModel() {
        this.model = undefined;
        this.cars = [];
        this.errorMessage = undefined;
        this.showAll = false;
        this.failedImageUrl = null;
    }

    @wire(getModelStock, { modelId: '$modelId' })
    receiveModelStock({ data, error }) {
        if (data) {
            this.errorMessage = undefined;
            this.model = data;
            this.cars = data.cars.map((car) => ({ ...car, detail: describeCar(car) }));
        } else if (error) {
            this.model = undefined;
            this.errorMessage = readErrorMessage(error);
        }
    }

    get noModel() {
        return this.leadLoaded && !this.modelId;
    }

    get showImage() {
        return Boolean(this.model.imageUrl) && this.model.imageUrl !== this.failedImageUrl;
    }

    // Serie · combustivel · potencia, so com o que estiver preenchido.
    get modelDetails() {
        const partes = [this.model.serie, this.model.combustivel];
        if (this.model.potenciaCv) {
            partes.push(`${this.model.potenciaCv} cv`);
        }
        return partes.filter(Boolean).join(' · ');
    }

    get hasCars() {
        return this.cars.length > 0;
    }

    get stockLabel() {
        if (this.cars.length === 1) {
            return '1 viatura em stock';
        }
        return `${this.cars.length} viaturas em stock`;
    }

    get visibleCars() {
        if (this.showAll) {
            return this.cars;
        }
        return this.cars.slice(0, VIATURAS_VISIVEIS);
    }

    get showToggle() {
        return this.cars.length > VIATURAS_VISIVEIS;
    }

    get toggleLabel() {
        if (this.showAll) {
            return 'Mostrar menos';
        }
        return `Mostrar todas (${this.cars.length})`;
    }

    handleToggle() {
        this.showAll = !this.showAll;
    }

    // Se a fotografia falhar, mostra-se o icone em vez de uma imagem partida.
    handleImageError() {
        this.failedImageUrl = this.model.imageUrl;
    }

    handleOpenModel() {
        this.openRecord(this.model.id);
    }

    handleOpenCar(event) {
        this.openRecord(event.currentTarget.dataset.id);
    }

    openRecord(recordId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId, actionName: 'view' }
        });
    }
}

// Cor · quilometragem · local, so com o que estiver preenchido.
function describeCar(car) {
    const partes = [car.corExterior];
    if (car.quilometragem !== null && car.quilometragem !== undefined) {
        partes.push(`${car.quilometragem} km`);
    }
    partes.push(car.localizacao);
    return partes.filter(Boolean).join(' · ');
}

// A mensagem de um erro do Apex ou do Lightning Data Service.
function readErrorMessage(error) {
    if (error && error.body && error.body.message) {
        return error.body.message;
    }
    return 'Não foi possível carregar o stock.';
}
