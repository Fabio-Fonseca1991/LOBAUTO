/**
 * As contas do simulador de financiamento do site (componente
 * lobautoFinancingSimulator). Ficam aqui, sem nada de ecra, para se poderem
 * testar e explicar sozinhas.
 *
 * E uma simulacao indicativa: a prestacao e a de um credito com prestacao
 * constante (o "sistema frances"), com a taxa anual nominal que o site indica.
 */

/** O valor que fica a financiar depois de pagar a entrada (em % do preco). */
export function valorFinanciado(preco, entradaPct) {
    if (!preco) {
        return 0;
    }
    return preco - (preco * entradaPct) / 100;
}

/**
 * A prestacao mensal. Com juro, e a formula da prestacao constante:
 * valor x taxa do mes / (1 - (1 + taxa do mes) elevado a -meses).
 * Sem juro, e so o valor a dividir pelos meses.
 */
export function prestacaoMensal(preco, entradaPct, meses, taxaAnualPct) {
    const valor = valorFinanciado(preco, entradaPct);
    if (valor <= 0 || !meses) {
        return 0;
    }
    const taxaDoMes = taxaAnualPct / 100 / 12;
    if (taxaDoMes === 0) {
        return valor / meses;
    }
    return (valor * taxaDoMes) / (1 - Math.pow(1 + taxaDoMes, -meses));
}
