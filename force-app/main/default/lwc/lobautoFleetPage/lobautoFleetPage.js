import { LightningElement, api } from 'lwc';
import { FOTOS } from 'c/lobautoFotos';

/**
 * A pagina de Frotas do site: so contacto. Um cartao de abertura, as tres
 * vantagens de comprar a frota a Lobauto e o formulario que cria a lead de
 * empresa (lobautoFleetForm). Nao mostra catalogo: uma empresa recebe a
 * proposta feita a medida pelo gestor de frotas.
 */
export default class LobautoFleetPage extends LightningElement {
    @api heroEyebrow = 'Gestão de frotas Mercedes-Benz';
    @api heroHeadline = 'A frota certa. O custo certo. Sempre a rolar.';
    @api heroSubheadline =
        'Ligeiros, comerciais e pesados Mercedes-Benz, com compra, leasing ou renting e manutenção num só contrato.';
    @api heroImageUrl = FOTOS.bannerFrota;
    @api returnUrl = '/';

    vantagens = [
        {
            chave: 'pagamento',
            titulo: 'Compra, leasing ou renting',
            texto: 'Pague a pronto, com crédito, ou em leasing e renting Lobauto, com a mensalidade calculada na proposta.'
        },
        {
            chave: 'manutencao',
            titulo: 'Manutenção integral',
            texto: 'Planos de manutenção de 36 a 60 meses para toda a frota, feitos na oficina Lobauto.'
        },
        {
            chave: 'gestor',
            titulo: 'Gestor de frota dedicado',
            texto: 'Um só contacto da proposta à entrega das viaturas, e depois em cada revisão.'
        }
    ];
}
