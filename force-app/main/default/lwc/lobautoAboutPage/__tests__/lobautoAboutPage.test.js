import { createElement } from 'lwc';
import LobautoAboutPage from 'c/lobautoAboutPage';

function criar(props) {
    const elemento = createElement('c-lobauto-about-page', { is: LobautoAboutPage });
    Object.assign(elemento, props);
    document.body.appendChild(elemento);
    return elemento;
}

describe('c-lobauto-about-page', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('apresenta o stand, a oficina e as frotas', () => {
        const elemento = criar();

        const servicos = elemento.shadowRoot.querySelectorAll('.ab__servico');
        expect(servicos.length).toBe(3);
        expect(elemento.shadowRoot.textContent).toContain('Oficina');
    });

    it('o mapa e o link do Google Maps usam a morada da propriedade', () => {
        const elemento = criar({ morada: 'Lobauto, S.A.\nRua de Teste 1\n1000-001 Lisboa' });

        const mapa = elemento.shadowRoot.querySelector('iframe.ab__mapa');
        expect(mapa.getAttribute('src')).toContain('output=embed');
        expect(decodeURIComponent(mapa.getAttribute('src'))).toContain('Rua de Teste 1, 1000-001 Lisboa');

        const link = elemento.shadowRoot.querySelector('a.ab__abrir-mapa');
        expect(decodeURIComponent(link.getAttribute('href'))).toContain('Rua de Teste 1, 1000-001 Lisboa');
    });

    it('o banner e os cartões têm fotografia', () => {
        const elemento = criar();

        const abertura = elemento.shadowRoot.querySelector('.ab__abertura');
        expect(abertura.getAttribute('style')).toContain('images.unsplash.com');
        const fotos = elemento.shadowRoot.querySelectorAll('.ab__servico-foto');
        expect(fotos.length).toBe(3);
        fotos.forEach((foto) => expect(foto.getAttribute('style')).toContain('images.unsplash.com'));
    });

    it('sem fotografia o banner fica só com o degradé', () => {
        const elemento = criar({ heroImageUrl: '' });

        const abertura = elemento.shadowRoot.querySelector('.ab__abertura');
        expect(abertura.getAttribute('style')).toBe('--ab-foto:none');
    });

    it('mostra cada linha da morada', () => {
        const elemento = criar({ morada: 'Lobauto, S.A.\nRua de Teste 1\n1000-001 Lisboa' });

        const linhas = elemento.shadowRoot.querySelectorAll('.ab__morada-linha');
        expect(linhas.length).toBe(3);
    });
});
