/**
 * PERCURSO DAS PROPOSTAS, parte 5 de 5: os metodos de teste (so chamam os segmentos).
 *
 * TESTE DESCARTAVEL do passo 0 da escrita das propostas. E @IsTest(SeeAllData=true)
 * porque o percurso depende do catalogo, do stock e das automatizacoes reais da
 * Lobauto (como PercursoComercialB2BTest). Cada metodo faz um segmento da viagem
 * como Ricardo e como Fabio, no negocio de cada um e no do outro, e termina com
 * Assert.fail(relatorio): o relatorio vem na mensagem da falha, no resultado do deploy.
 * Falhar assim e de proposito: nao ha nada a afirmar, ha a observar.
 *
 * UM TESTE DESFAZ TUDO e um deploy so de validacao (--dry-run) nao grava nada:
 * nenhum registo, nenhuma encomenda, nenhum email, nenhum PDF fica no org. Nao ha
 * chamadas externas. Nunca se faz deploy a valer destas classes (ver LEIA-ME.md).
 */
@IsTest(SeeAllData=true)
private with sharing class PercursoPropostasTest {
    // Cada segmento corre uma vez por pagina do relatorio (a plataforma corta a mensagem aos 750 caracteres).

    /** construir: Ricardo no negocio dele. Pagina 1. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 2. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 3. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 4. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 5. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 6. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 7. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio dele. Pagina 8. */
    @IsTest
    static void construirRicardoNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 1. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 2. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 3. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 4. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 5. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 6. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 7. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Ricardo no negocio do Fabio. Pagina 8. */
    @IsTest
    static void construirRicardoNoNegocioDoFabio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 1. */
    @IsTest
    static void construirFabioNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 2. */
    @IsTest
    static void construirFabioNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 3. */
    @IsTest
    static void construirFabioNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 4. */
    @IsTest
    static void construirFabioNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 5. */
    @IsTest
    static void construirFabioNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 6. */
    @IsTest
    static void construirFabioNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 7. */
    @IsTest
    static void construirFabioNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio dele. Pagina 8. */
    @IsTest
    static void construirFabioNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 1. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 2. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 3. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 4. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 5. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 6. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 7. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** construir: Fabio no negocio do Ricardo. Pagina 8. */
    @IsTest
    static void construirFabioNoNegocioDoRicardo_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.construir(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 1. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 2. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 3. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 4. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 5. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 6. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 7. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio dele. Pagina 8. */
    @IsTest
    static void fecharRicardoNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 1. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 2. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 3. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 4. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 5. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 6. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 7. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Ricardo no negocio do Fabio. Pagina 8. */
    @IsTest
    static void fecharRicardoNoNegocioDoFabio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 1. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 2. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 3. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 4. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 5. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 6. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 7. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio dele. Pagina 8. */
    @IsTest
    static void fecharFabioNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 1. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 2. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 3. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 4. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 5. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 6. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 7. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** fechar: Fabio no negocio do Ricardo. Pagina 8. */
    @IsTest
    static void fecharFabioNoNegocioDoRicardo_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.fechar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 1. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 2. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 3. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 4. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 5. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 6. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 7. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio dele. Pagina 8. */
    @IsTest
    static void semStockRicardoNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 1. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 2. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 3. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 4. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 5. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 6. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 7. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Ricardo no negocio do Fabio. Pagina 8. */
    @IsTest
    static void semStockRicardoNoNegocioDoFabio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 1. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 2. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 3. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 4. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 5. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 6. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 7. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio dele. Pagina 8. */
    @IsTest
    static void semStockFabioNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 1. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 2. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 3. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 4. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 5. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 6. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 7. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** semStock: Fabio no negocio do Ricardo. Pagina 8. */
    @IsTest
    static void semStockFabioNoNegocioDoRicardo_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasSegmentos.semStock(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 1. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 2. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 3. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 4. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 5. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 6. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 7. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio dele. Pagina 8. */
    @IsTest
    static void aprovarRicardoNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 1. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 2. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 3. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 4. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 5. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 6. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 7. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Ricardo no negocio do Fabio. Pagina 8. */
    @IsTest
    static void aprovarRicardoNoNegocioDoFabio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 1. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 2. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 3. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 4. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 5. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 6. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 7. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio dele. Pagina 8. */
    @IsTest
    static void aprovarFabioNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 1. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 2. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 3. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 4. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 5. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 6. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 7. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** aprovar: Fabio no negocio do Ricardo. Pagina 8. */
    @IsTest
    static void aprovarFabioNoNegocioDoRicardo_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.aprovar(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 1. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 2. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 3. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 4. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 5. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 6. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 7. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio dele. Pagina 8. */
    @IsTest
    static void rejeitarERecolherRicardoNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 1. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 2. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 3. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 4. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 5. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 6. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 7. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Ricardo no negocio do Fabio. Pagina 8. */
    @IsTest
    static void rejeitarERecolherRicardoNoNegocioDoFabio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 1. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 2. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 3. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 4. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 5. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 6. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 7. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio dele. Pagina 8. */
    @IsTest
    static void rejeitarERecolherFabioNoSeuNegocio_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 1. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 2. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 3. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 4. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 5. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 6. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 7. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p7() {
        PercursoPropostasBase.pagina = 7;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** rejeitarERecolher: Fabio no negocio do Ricardo. Pagina 8. */
    @IsTest
    static void rejeitarERecolherFabioNoNegocioDoRicardo_p8() {
        PercursoPropostasBase.pagina = 8;
        PercursoPropostasAprovacao.rejeitarERecolher(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio dele. Pagina 1. */
    @IsTest
    static void perdaRicardoNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio dele. Pagina 2. */
    @IsTest
    static void perdaRicardoNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio dele. Pagina 3. */
    @IsTest
    static void perdaRicardoNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio dele. Pagina 4. */
    @IsTest
    static void perdaRicardoNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio dele. Pagina 5. */
    @IsTest
    static void perdaRicardoNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio dele. Pagina 6. */
    @IsTest
    static void perdaRicardoNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Ricardo no negocio do Fabio. Pagina 1. */
    @IsTest
    static void perdaRicardoNoNegocioDoFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Ricardo no negocio do Fabio. Pagina 2. */
    @IsTest
    static void perdaRicardoNoNegocioDoFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Ricardo no negocio do Fabio. Pagina 3. */
    @IsTest
    static void perdaRicardoNoNegocioDoFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Ricardo no negocio do Fabio. Pagina 4. */
    @IsTest
    static void perdaRicardoNoNegocioDoFabio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Ricardo no negocio do Fabio. Pagina 5. */
    @IsTest
    static void perdaRicardoNoNegocioDoFabio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Ricardo no negocio do Fabio. Pagina 6. */
    @IsTest
    static void perdaRicardoNoNegocioDoFabio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.RICARDO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio dele. Pagina 1. */
    @IsTest
    static void perdaFabioNoSeuNegocio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio dele. Pagina 2. */
    @IsTest
    static void perdaFabioNoSeuNegocio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio dele. Pagina 3. */
    @IsTest
    static void perdaFabioNoSeuNegocio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio dele. Pagina 4. */
    @IsTest
    static void perdaFabioNoSeuNegocio_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio dele. Pagina 5. */
    @IsTest
    static void perdaFabioNoSeuNegocio_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio dele. Pagina 6. */
    @IsTest
    static void perdaFabioNoSeuNegocio_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.FABIO);
    }

    /** perda: Fabio no negocio do Ricardo. Pagina 1. */
    @IsTest
    static void perdaFabioNoNegocioDoRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Fabio no negocio do Ricardo. Pagina 2. */
    @IsTest
    static void perdaFabioNoNegocioDoRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Fabio no negocio do Ricardo. Pagina 3. */
    @IsTest
    static void perdaFabioNoNegocioDoRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Fabio no negocio do Ricardo. Pagina 4. */
    @IsTest
    static void perdaFabioNoNegocioDoRicardo_p4() {
        PercursoPropostasBase.pagina = 4;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Fabio no negocio do Ricardo. Pagina 5. */
    @IsTest
    static void perdaFabioNoNegocioDoRicardo_p5() {
        PercursoPropostasBase.pagina = 5;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** perda: Fabio no negocio do Ricardo. Pagina 6. */
    @IsTest
    static void perdaFabioNoNegocioDoRicardo_p6() {
        PercursoPropostasBase.pagina = 6;
        PercursoPropostasSegmentos.perda(PercursoPropostasBase.Quem.FABIO, PercursoPropostasBase.Quem.RICARDO);
    }

    /** O Ricardo cria a cotacao; o Fabio (administrador) tenta envia-la. Pagina 1. */
    @IsTest
    static void cruzadoCotacaoDoRicardoEnviadaPeloFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.cruzado(PercursoPropostasBase.Quem.RICARDO);
    }

    /** O Ricardo cria a cotacao; o Fabio (administrador) tenta envia-la. Pagina 2. */
    @IsTest
    static void cruzadoCotacaoDoRicardoEnviadaPeloFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.cruzado(PercursoPropostasBase.Quem.RICARDO);
    }

    /** O Ricardo cria a cotacao; o Fabio (administrador) tenta envia-la. Pagina 3. */
    @IsTest
    static void cruzadoCotacaoDoRicardoEnviadaPeloFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.cruzado(PercursoPropostasBase.Quem.RICARDO);
    }

    /** O Fabio cria a cotacao; o Ricardo tenta envia-la. Pagina 1. */
    @IsTest
    static void cruzadoCotacaoDoFabioEnviadaPeloRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.cruzado(PercursoPropostasBase.Quem.FABIO);
    }

    /** O Fabio cria a cotacao; o Ricardo tenta envia-la. Pagina 2. */
    @IsTest
    static void cruzadoCotacaoDoFabioEnviadaPeloRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.cruzado(PercursoPropostasBase.Quem.FABIO);
    }

    /** O Fabio cria a cotacao; o Ricardo tenta envia-la. Pagina 3. */
    @IsTest
    static void cruzadoCotacaoDoFabioEnviadaPeloRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.cruzado(PercursoPropostasBase.Quem.FABIO);
    }

    /** Apresentar num savepoint e voltar atras, como o Ricardo. Pagina 1. */
    @IsTest
    static void ensaioDeApresentarRicardo_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.ensaioApresentar(PercursoPropostasBase.Quem.RICARDO);
    }

    /** Apresentar num savepoint e voltar atras, como o Ricardo. Pagina 2. */
    @IsTest
    static void ensaioDeApresentarRicardo_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.ensaioApresentar(PercursoPropostasBase.Quem.RICARDO);
    }

    /** Apresentar num savepoint e voltar atras, como o Ricardo. Pagina 3. */
    @IsTest
    static void ensaioDeApresentarRicardo_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.ensaioApresentar(PercursoPropostasBase.Quem.RICARDO);
    }

    /** Apresentar num savepoint e voltar atras, como o Fabio. Pagina 1. */
    @IsTest
    static void ensaioDeApresentarFabio_p1() {
        PercursoPropostasBase.pagina = 1;
        PercursoPropostasAprovacao.ensaioApresentar(PercursoPropostasBase.Quem.FABIO);
    }

    /** Apresentar num savepoint e voltar atras, como o Fabio. Pagina 2. */
    @IsTest
    static void ensaioDeApresentarFabio_p2() {
        PercursoPropostasBase.pagina = 2;
        PercursoPropostasAprovacao.ensaioApresentar(PercursoPropostasBase.Quem.FABIO);
    }

    /** Apresentar num savepoint e voltar atras, como o Fabio. Pagina 3. */
    @IsTest
    static void ensaioDeApresentarFabio_p3() {
        PercursoPropostasBase.pagina = 3;
        PercursoPropostasAprovacao.ensaioApresentar(PercursoPropostasBase.Quem.FABIO);
    }
}
