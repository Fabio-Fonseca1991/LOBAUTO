import { prestacaoMensal, valorFinanciado } from 'c/lobautoFinanciamento';

describe('c-lobauto-financiamento', () => {
    it('tira a entrada ao preço', () => {
        expect(valorFinanciado(50000, 20)).toBe(40000);
    });

    it('calcula a prestação de um empréstimo com juro (prestação constante)', () => {
        // 40 000 € a 48 meses com 6,9 % ao ano: cerca de 956 € por mês.
        expect(prestacaoMensal(50000, 20, 48, 6.9)).toBeCloseTo(955.99, 1);
    });

    it('sem juro divide só o valor pelos meses', () => {
        expect(prestacaoMensal(48000, 0, 48, 0)).toBe(1000);
    });

    it('com a entrada toda não há prestação', () => {
        expect(prestacaoMensal(50000, 100, 48, 6.9)).toBe(0);
    });

    it('sem preço não calcula', () => {
        expect(prestacaoMensal(null, 20, 48, 6.9)).toBe(0);
    });
});
