import { createElement } from 'lwc';
import LobautoPageHero from 'c/lobautoPageHero';

function criar(props) {
    const elemento = createElement('c-lobauto-page-hero', { is: LobautoPageHero });
    Object.assign(elemento, { headline: 'Titulo' }, props);
    document.body.appendChild(elemento);
    return elemento;
}

describe('c-lobauto-page-hero', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('com fotografia, poe-na por baixo do degrade', () => {
        const elemento = criar({ imageUrl: 'https://images.unsplash.com/photo-1?w=1600' });

        expect(elemento.shadowRoot.querySelector('.hero__foto')).not.toBeNull();
        const banner = elemento.shadowRoot.querySelector('.hero');
        expect(banner.getAttribute('style')).toContain("--ph-foto:url('https://images.unsplash.com/photo-1?w=1600')");
    });

    it('sem fotografia fica so o degrade', () => {
        const elemento = criar({ imageUrl: '' });

        expect(elemento.shadowRoot.querySelector('.hero__foto')).toBeNull();
        expect(elemento.shadowRoot.querySelector('.hero').getAttribute('style')).not.toContain('--ph-foto');
    });
});
