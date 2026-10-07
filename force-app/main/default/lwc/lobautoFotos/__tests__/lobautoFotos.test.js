import { FOTOS, fundoCss } from 'c/lobautoFotos';

describe('c/lobautoFotos', () => {
    it('todas as fotografias vem do Unsplash, nada fica no org', () => {
        Object.values(FOTOS).forEach((endereco) => {
            expect(endereco.startsWith('https://images.unsplash.com/')).toBe(true);
        });
    });

    it('transforma o endereco num url() de CSS', () => {
        expect(fundoCss('https://exemplo.pt/a.jpg')).toBe("url('https://exemplo.pt/a.jpg')");
    });

    it('sem endereco nao ha fotografia', () => {
        expect(fundoCss('')).toBe('');
        expect(fundoCss('   ')).toBe('');
        expect(fundoCss(undefined)).toBe('');
    });

    it('as aspas nao conseguem fechar o url()', () => {
        expect(fundoCss("a.jpg');color:red;('")).toBe("url('a.jpg);color:red;(')");
    });
});
