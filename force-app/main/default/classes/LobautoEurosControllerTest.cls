/**
 * Testa o componente LobautoEuros, que escreve um valor em euros nos emails
 * da Lobauto. Corre como a comercial de particulares, porque e ela que envia
 * o email do CPCV e o formato segue a lingua e o pais dela.
 */
@IsTest
private class LobautoEurosControllerTest {
    private static User comercialB2C() {
        return [SELECT Id FROM User WHERE Profile.Name = 'Comercial B2C Lobauto' AND IsActive = TRUE LIMIT 1];
    }

    @IsTest
    static void escreveOValorEmEuros() {
        LobautoEurosController componente = new LobautoEurosController();
        componente.valorDoEmail = 54600;

        String texto;
        System.runAs(comercialB2C()) {
            texto = componente.getTexto();
        }

        System.assert(texto.endsWith(' €'), 'O valor acaba no simbolo do euro. Veio: ' + texto);
        System.assertEquals('54600', texto.replaceAll('[^0-9]', ''), 'Os algarismos sao os do valor. Veio: ' + texto);
    }

    @IsTest
    static void semValorDizPorDefinir() {
        LobautoEurosController componente = new LobautoEurosController();

        System.assertEquals('por definir', componente.getTexto());
    }
}
