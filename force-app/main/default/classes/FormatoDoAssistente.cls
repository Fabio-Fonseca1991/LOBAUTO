/**
 * O formato comum das respostas das accoes do Assistente Comercial (agente
 * Agentforce): quantas linhas devolver e como escrever valores, datas e
 * listas.
 *
 * As accoes devolvem texto simples, uma linha por registo, porque quem o le e
 * o agente, que depois o escreve ao utilizador.
 */
public with sharing class FormatoDoAssistente {
    /** Nunca mais de 50 linhas: a resposta do agente tem de se ler num ecra. */
    public static final Integer QUANTIDADE_MAXIMA = 50;

    /** A quantidade pedida; sem pedido, ou com um numero que nao serve, a quantidade por defeito. */
    public static Integer quantidade(Integer pedida, Integer porDefeito) {
        if (pedida == null || pedida <= 0) {
            return porDefeito;
        }
        return Math.min(pedida, QUANTIDADE_MAXIMA);
    }

    /** Um cabecalho e, por baixo, as linhas numeradas: "1. ...", "2. ...". */
    public static String lista(String cabecalho, List<String> linhas) {
        List<String> texto = new List<String>{ cabecalho };
        for (Integer i = 0; i < linhas.size(); i++) {
            texto.add((i + 1) + '. ' + linhas[i]);
        }
        return String.join(texto, '\n');
    }

    /** Um valor em euros, sem casas decimais. */
    public static String euros(Decimal valor) {
        if (valor == null) {
            return 'por definir';
        }
        return valor.setScale(0).format() + ' €';
    }

    /** Uma data como 07/10/2026. */
    public static String data(Date dia) {
        if (dia == null) {
            return 'por definir';
        }
        return String.valueOf(dia.day()).leftPad(2, '0') +
            '/' +
            String.valueOf(dia.month()).leftPad(2, '0') +
            '/' +
            dia.year();
    }

    /** "frota" para os registos de empresas; "particular" para os outros. */
    public static String funil(String tipoDeRegisto) {
        if (tipoDeRegisto == 'Frota_B2B' || tipoDeRegisto == 'Empresa_B2B') {
            return 'frota';
        }
        return 'particular';
    }

    /** O texto, ou a frase dada quando o campo esta vazio. */
    public static String ouSeVazio(String texto, String seVazio) {
        if (String.isBlank(texto)) {
            return seVazio;
        }
        return texto;
    }
}
