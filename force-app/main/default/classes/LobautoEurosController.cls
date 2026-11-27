/**
 * Controlador do componente LobautoEuros: escreve um valor em euros nos
 * emails da Lobauto, por exemplo "54 600 €".
 *
 * Num modelo de email Visualforce, o formato {0, number, ...} sai sempre a
 * inglesa ("54,600.00") e o apex:outputField mete JavaScript no email. Por
 * isso o valor e escrito aqui, com o mesmo formato do Assistente Comercial,
 * que segue a lingua e o pais de quem envia o email.
 */
public with sharing class LobautoEurosController {
    public Decimal valorDoEmail { get; set; }

    public String getTexto() {
        return FormatoDoAssistente.euros(valorDoEmail);
    }
}
