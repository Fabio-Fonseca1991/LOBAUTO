import { createElement } from 'lwc';
import LobautoVehicleCard from 'c/lobautoVehicleCard';

const CARRO = { id: '01tAAA', name: 'Mercedes-Benz C 220 d', modelo: 'Classe C', precoPvp: 52000 };

function criar(props) {
    const element = createElement('c-lobauto-vehicle-card', { is: LobautoVehicleCard });
    Object.assign(element, { vehicle: CARRO, detailNavigation: true }, props);
    document.body.appendChild(element);
    return element;
}

describe('c-lobauto-vehicle-card', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('"Ver detalhes" abre a página do modelo no site', () => {
        const element = criar();

        const detalhes = element.shadowRoot.querySelector('.card__link');
        expect(detalhes.getAttribute('href')).toBe('/modelo?id=01tAAA');
    });

    it('mostra o preço à portuguesa, como a página do modelo', () => {
        const element = criar();

        const preco = element.shadowRoot.querySelector('.card__price-valor');
        // O Intl separa os milhares com um espaço especial: normalizamos para comparar.
        expect(preco.textContent.replace(/\s/g, ' ')).toBe('52 000 €');
    });

    it('o botão pode levar o nome do modelo para os contactos', () => {
        const element = criar({ ctaLabel: 'Tenho interesse', ctaUrl: '/contactos?mensagem=Tenho interesse no {name}' });

        const botao = element.shadowRoot.querySelector('.card__cta');
        expect(decodeURIComponent(botao.getAttribute('href'))).toBe(
            '/contactos?mensagem=Tenho interesse no Mercedes-Benz C 220 d'
        );
    });
});
