import { createElement } from 'lwc';
import LobautoFleetPage from 'c/lobautoFleetPage';

describe('c-lobauto-fleet-page', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('e uma pagina de contacto: vantagens e formulario, sem catalogo', () => {
        const elemento = createElement('c-lobauto-fleet-page', { is: LobautoFleetPage });
        document.body.appendChild(elemento);

        const raiz = elemento.shadowRoot;
        expect(raiz.querySelectorAll('.fp__vantagem').length).toBe(3);
        expect(raiz.querySelector('c-lobauto-fleet-form')).not.toBeNull();
        expect(raiz.querySelector('c-lobauto-vehicle-catalog')).toBeNull();
    });

    it('o banner leva a fotografia da frota', () => {
        const elemento = createElement('c-lobauto-fleet-page', { is: LobautoFleetPage });
        document.body.appendChild(elemento);

        const banner = elemento.shadowRoot.querySelector('c-lobauto-page-hero');
        expect(banner.imageUrl).toContain('images.unsplash.com');
    });
});
