import { createElement } from '@lwc/engine-dom';
import LobautoLandingPage from 'c/lobautoLandingPage';

describe('c-lobauto-landing-page', () => {
    afterEach(() => {
        // The jsdom instance is shared across test cases in a single file so reset the DOM
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('mostra o título escrito no Experience Builder', () => {
        const element = createElement('c-lobauto-landing-page', {
            is: LobautoLandingPage
        });
        element.heroHeadline = 'Tudo Mercedes-Benz, no mesmo sítio.';

        document.body.appendChild(element);

        const headline = element.shadowRoot.querySelector('.hero__headline');
        expect(headline.textContent).toBe('Tudo Mercedes-Benz, no mesmo sítio.');
    });

    it('esconde um botão que não tenha destino', () => {
        const element = createElement('c-lobauto-landing-page', {
            is: LobautoLandingPage
        });
        element.heroSecondaryUrl = '';

        document.body.appendChild(element);

        expect(element.shadowRoot.querySelector('.btn--ghost')).toBeNull();
    });
});
