/**
 * Acao "Consultar Catalogo de Frota" do agente Consultor de Frota: da-lhe o
 * catalogo de frota da Lobauto, para ele so sugerir modelos que existem.
 *
 * O catalogo e o price book "Pricebook B2B Grandes Frotas". Cada modelo vai
 * numa linha com a gama, o preco de frota e quantas viaturas dele estao em
 * stock. Uma viatura e um Asset e so conta se o Estado de Stock for "Em Stock".
 * Os planos de manutencao nao sao viaturas: vao marcados como extra opcional.
 *
 * O resultado e texto simples porque quem o le e o agente. As consultas correm
 * WITH USER_MODE: o agente corre como o comercial que carrega no botao e so
 * pode ver o que esse comercial ve.
 */
public with sharing class ConsultarCatalogoDeFrota {
    private static final String CATALOGO = 'Pricebook B2B Grandes Frotas';
    private static final String EM_STOCK = 'Em Stock';
    private static final String PLANOS_DE_MANUTENCAO = 'Planos de Manutenção';

    @InvocableMethod(
        label='Consultar Catálogo de Frota'
        description='Devolve o catálogo de frota da Lobauto: uma linha por modelo com a gama, o preço de frota e quantas viaturas estão em stock, e os planos de manutenção como extra opcional.'
    )
    public static List<Resposta> consultar() {
        List<PricebookEntry> entradas = [
            SELECT UnitPrice, Product2Id, Product2.Name, Product2.Family
            FROM PricebookEntry
            WHERE Pricebook2.Name = :CATALOGO AND IsActive = TRUE
            WITH USER_MODE
            ORDER BY Product2.Family, Product2.Name
        ];

        Resposta resposta = new Resposta();
        if (entradas.isEmpty()) {
            resposta.catalogo = 'Não foi encontrado o catálogo de frota "' + CATALOGO + '".';
            return new List<Resposta>{ resposta };
        }

        Map<Id, Integer> emStockPorModelo = contarViaturasEmStock(entradas);
        List<String> linhas = new List<String>();
        for (PricebookEntry entrada : entradas) {
            if (entrada.Product2.Family == PLANOS_DE_MANUTENCAO) {
                linhas.add(linhaDoPlano(entrada));
            } else {
                linhas.add(linhaDoModelo(entrada, emStockPorModelo));
            }
        }
        resposta.catalogo = String.join(linhas, '\n');
        return new List<Resposta>{ resposta };
    }

    /** Quantas viaturas de cada modelo do catalogo estao em stock. */
    private static Map<Id, Integer> contarViaturasEmStock(List<PricebookEntry> entradas) {
        Set<Id> modelos = new Set<Id>();
        for (PricebookEntry entrada : entradas) {
            modelos.add(entrada.Product2Id);
        }

        Map<Id, Integer> emStockPorModelo = new Map<Id, Integer>();
        for (Asset viatura : [
            SELECT Product2Id
            FROM Asset
            WHERE Product2Id IN :modelos AND EstadoDeStock__c = :EM_STOCK
            WITH USER_MODE
        ]) {
            Integer contadas = emStockPorModelo.get(viatura.Product2Id);
            if (contadas == null) {
                contadas = 0;
            }
            emStockPorModelo.put(viatura.Product2Id, contadas + 1);
        }
        return emStockPorModelo;
    }

    private static String linhaDoModelo(PricebookEntry entrada, Map<Id, Integer> emStockPorModelo) {
        Integer emStock = emStockPorModelo.get(entrada.Product2Id);
        if (emStock == null) {
            emStock = 0;
        }
        return entrada.Product2.Family +
            ' | ' +
            entrada.Product2.Name +
            ' | preço de frota ' +
            preco(entrada) +
            ' | em stock: ' +
            emStock;
    }

    private static String linhaDoPlano(PricebookEntry entrada) {
        return PLANOS_DE_MANUTENCAO +
            ' | ' +
            entrada.Product2.Name +
            ' | ' +
            preco(entrada) +
            ' por viatura | extra opcional';
    }

    private static String preco(PricebookEntry entrada) {
        return entrada.UnitPrice.setScale(2) + ' EUR';
    }

    public class Resposta {
        @InvocableVariable(
            label='Catálogo'
            description='O catálogo de frota, uma linha por modelo ou plano de manutenção.'
        )
        public String catalogo;
    }
}
