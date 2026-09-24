import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

// Os campos que o detalhe mostra. As viaturas tem caracteristicas tecnicas;
// as pecas e os planos tem descricao e duracao do plano.
const VEHICLE_FIELDS = [
    'Family',
    'ProductCode',
    'SerieModeloMercedes__c',
    'Segmento__c',
    'TipoDeCarrocaria__c',
    'Combustivel__c',
    'Transmissao__c',
    'Tracao__c',
    'PotenciaCv__c',
    'AnoDoModelo__c',
    'NumeroDeLugares__c',
    'NumeroDePortas__c',
    'ConsumoCombinadoL100km__c',
    'EmissoesCO2GKm__c',
    'GarantiaMeses__c'
];
const OTHER_FIELDS = ['Family', 'ProductCode', 'Description', 'DuracaoDoPlanoMeses__c'];

// O painel da direita do Catalogo: mostra o produto escolhido. Os campos vem
// pelo lightning-record-view-form, que respeita as permissoes de campo sem
// precisar de Apex.
export default class LobautoProductDetail extends NavigationMixin(LightningElement) {
    @api product;

    // O endereco de uma imagem que ja falhou, para nao a tentar mostrar outra vez.
    failedImageUrl = null;

    get fieldNames() {
        if (this.product.isVehicle) {
            return VEHICLE_FIELDS;
        }
        return OTHER_FIELDS;
    }

    get showImage() {
        return Boolean(this.product.imageUrl) && this.product.imageUrl !== this.failedImageUrl;
    }

    get hasPrice() {
        return this.product.price !== null && this.product.price !== undefined;
    }

    // Se o endereco da imagem falhar, mostra-se o icone em vez de uma imagem partida.
    handleImageError() {
        this.failedImageUrl = this.product.imageUrl;
    }

    handleOpenRecord() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.product.id,
                objectApiName: 'Product2',
                actionName: 'view'
            }
        });
    }
}
