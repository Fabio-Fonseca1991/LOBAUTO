/**
 * A agenda da pagina inicial de cada comercial (LWC lobautoAgenda): as datas
 * dos proximos 14 dias que pedem uma accao dele, as que ja passaram sem accao
 * (Atrasado) e os contratos que acabam nos proximos 6 meses (A renovar).
 *
 * Junta datas que estao em registos diferentes, porque nenhum componente
 * standard da pagina inicial o faz:
 * - test drives, da lead e do negocio; o de uma lead que continua Test Drive
 *   Agendado depois do dia fica atrasado (falta dar-lhe seguimento);
 * - CPCV previsto: a data de fecho de um negocio aberto, porque um negocio
 *   fecha no dia em que o CPCV e assinado;
 * - entregas previstas, dos negocios abertos e dos ganhos ainda por entregar;
 * - propostas apresentadas que expiram, so de negocios ainda abertos (a de um
 *   negocio perdido fica apresentada, mas ja nao ha nada a fazer);
 * - encomendas a fabrica que devem chegar;
 * - tarefas por fazer e eventos do calendario (menos os eventos "Test Drive",
 *   que ja aparecem pela data do test drive);
 * - a parte, os contratos de leasing e renting e os planos de manutencao que
 *   acabam nos proximos 6 meses: e altura de propor a renovacao.
 *
 * So entram registos do proprio comercial (o dono e ele). Cada fonte so se le
 * se ele puder ler esse objeto e essa data: a comercial de particulares nao ve
 * propostas nem encomendas de frota, e ai essas fontes ficam de fora. As
 * consultas correm WITH USER_MODE.
 */
public with sharing class AgendaComercial {
    public static final Integer DIAS = 14;
    public static final Integer MESES_PARA_RENOVAR = 6;
    private static final String ATRASADO = 'Atrasado';
    private static final String A_RENOVAR = 'A renovar';
    private static final String TEST_DRIVE_AGENDADO = 'Test Drive Agendado';
    private static final String EVENTO_DE_TEST_DRIVE = 'Test Drive';
    private static final List<String> DIAS_DA_SEMANA = new List<String>{
        'seg',
        'ter',
        'qua',
        'qui',
        'sex',
        'sáb',
        'dom'
    };

    /** Uma linha da agenda: o que e, o registo que abre e o dia. */
    public class Item implements Comparable {
        @AuraEnabled
        public Date data;
        @AuraEnabled
        public String quando;
        @AuraEnabled
        public String tipo;
        @AuraEnabled
        public String icone;
        @AuraEnabled
        public String titulo;
        @AuraEnabled
        public String detalhe;
        @AuraEnabled
        public Id registoId;
        @AuraEnabled
        public Boolean atrasado;
        @AuraEnabled
        public String chave;

        /** Primeiro as datas mais cedo; no mesmo dia, por ordem alfabetica. */
        public Integer compareTo(Object outro) {
            Item outroItem = (Item) outro;
            if (data != outroItem.data) {
                return data < outroItem.data ? -1 : 1;
            }
            return String.valueOf(titulo).compareTo(String.valueOf(outroItem.titulo));
        }
    }

    /** Um bloco da agenda: Atrasado, um dia, ou A renovar. */
    public class Grupo {
        @AuraEnabled
        public String titulo;
        @AuraEnabled
        public Boolean atrasado = false;
        @AuraEnabled
        public Boolean renovar = false;
        @AuraEnabled
        public List<Item> itens = new List<Item>();
    }

    @AuraEnabled(cacheable=true)
    public static List<Grupo> grupos() {
        Date hoje = Date.today();
        Date fim = hoje.addDays(DIAS);
        Id eu = UserInfo.getUserId();

        List<Item> itens = new List<Item>();
        itens.addAll(testDrivesDeLeads(eu, hoje, fim));
        itens.addAll(testDrivesDeNegocios(eu, hoje, fim));
        itens.addAll(cpcvsPrevistos(eu, hoje, fim));
        itens.addAll(entregas(eu, hoje, fim));
        itens.addAll(propostasAExpirar(eu, hoje, fim));
        itens.addAll(encomendasAChegar(eu, hoje, fim));
        itens.addAll(tarefas(eu, hoje, fim));
        itens.addAll(eventos(eu, hoje, fim));

        Date limiteDaRenovacao = hoje.addMonths(MESES_PARA_RENOVAR);
        List<Item> aRenovar = new List<Item>();
        aRenovar.addAll(contratosATerminar(eu, hoje, limiteDaRenovacao));
        aRenovar.addAll(planosATerminar(eu, hoje, limiteDaRenovacao));

        return agrupar(itens, aRenovar);
    }

    /** "Hoje · ter 06/10", "Amanhã · qua 07/10", ou so "qui 08/10". */
    public static String tituloDoDia(Date dia) {
        String data = diaDaSemana(dia) + ' ' + dataCurta(dia);
        if (dia == Date.today()) {
            return 'Hoje · ' + data;
        }
        if (dia == Date.today().addDays(1)) {
            return 'Amanhã · ' + data;
        }
        return data;
    }

    private static List<Item> testDrivesDeLeads(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        if (!podeLer(Lead.SObjectType, Lead.DataTestDrive__c)) {
            return itens;
        }
        for (Lead lead : [
            SELECT Id, Name, DataTestDrive__c
            FROM Lead
            WHERE
                OwnerId = :eu
                AND IsConverted = FALSE
                AND DataTestDrive__c <= :fim
                AND (DataTestDrive__c >= :hoje
                OR Status = :TEST_DRIVE_AGENDADO)
            WITH USER_MODE
        ]) {
            itens.add(novoItem(lead.DataTestDrive__c, 'Test drive', 'standard:event', lead.Name, 'Lead', lead.Id));
        }
        return itens;
    }

    private static List<Item> testDrivesDeNegocios(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        if (!podeLer(Opportunity.SObjectType, Opportunity.DataTestDrive__c)) {
            return itens;
        }
        for (Opportunity negocio : [
            SELECT Id, Name, Account.Name, DataTestDrive__c
            FROM Opportunity
            WHERE OwnerId = :eu AND IsClosed = FALSE AND DataTestDrive__c >= :hoje AND DataTestDrive__c <= :fim
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(
                    negocio.DataTestDrive__c,
                    'Test drive',
                    'standard:event',
                    negocio.Name,
                    negocio.Account.Name,
                    negocio.Id
                )
            );
        }
        return itens;
    }

    /** O fecho previsto de um negocio aberto e o dia em que o CPCV deve ser assinado. */
    private static List<Item> cpcvsPrevistos(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        if (!podeLer(Opportunity.SObjectType, Opportunity.CloseDate)) {
            return itens;
        }
        for (Opportunity negocio : [
            SELECT Id, Name, Account.Name, CloseDate
            FROM Opportunity
            WHERE OwnerId = :eu AND IsClosed = FALSE AND StageName != 'CPCV' AND CloseDate <= :fim
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(
                    negocio.CloseDate,
                    'CPCV previsto',
                    'standard:opportunity',
                    negocio.Name,
                    negocio.Account.Name,
                    negocio.Id
                )
            );
        }
        return itens;
    }

    /** Entregas dos negocios abertos (atrasada se a data passou) e dos ganhos ainda por entregar. */
    private static List<Item> entregas(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        if (!podeLer(Opportunity.SObjectType, Opportunity.DataPrevistaDeEntrega__c)) {
            return itens;
        }
        for (Opportunity negocio : [
            SELECT Id, Name, Account.Name, DataPrevistaDeEntrega__c
            FROM Opportunity
            WHERE
                OwnerId = :eu
                AND DataPrevistaDeEntrega__c <= :fim
                AND (IsClosed = FALSE
                OR (IsWon = TRUE
                AND DataPrevistaDeEntrega__c >= :hoje))
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(
                    negocio.DataPrevistaDeEntrega__c,
                    'Entrega',
                    'standard:shipment',
                    negocio.Name,
                    negocio.Account.Name,
                    negocio.Id
                )
            );
        }
        return itens;
    }

    /** Propostas apresentadas de negocios abertos que expiram; atrasada se ja expirou e continua apresentada. */
    private static List<Item> propostasAExpirar(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        if (!podeLer(Quote.SObjectType, Quote.ExpirationDate)) {
            return itens;
        }
        for (Quote proposta : [
            SELECT Id, Name, QuoteNumber, ExpirationDate
            FROM Quote
            WHERE OwnerId = :eu AND Status = 'Presented' AND Opportunity.IsClosed = FALSE AND ExpirationDate <= :fim
            WITH USER_MODE
        ]) {
            String tipo = proposta.ExpirationDate < hoje ? 'Proposta expirou' : 'Proposta expira';
            itens.add(
                novoItem(
                    proposta.ExpirationDate,
                    tipo,
                    'standard:quotes',
                    proposta.Name,
                    'Cotação ' + proposta.QuoteNumber,
                    proposta.Id
                )
            );
        }
        return itens;
    }

    /** Encomendas a fabrica que devem chegar; atrasada se a data passou e ainda nao chegou. */
    private static List<Item> encomendasAChegar(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        if (
            !podeLer(Order.SObjectType, Order.DataPrevistaDeChegada__c) ||
            !podeLer(Order.SObjectType, Order.OpportunityId)
        ) {
            return itens;
        }
        for (Order encomenda : [
            SELECT Id, OrderNumber, Opportunity.Name, DataPrevistaDeChegada__c
            FROM Order
            WHERE OwnerId = :eu AND Status = 'Encomendada' AND DataPrevistaDeChegada__c <= :fim
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(
                    encomenda.DataPrevistaDeChegada__c,
                    'Encomenda chega',
                    'standard:orders',
                    'Encomenda ' + encomenda.OrderNumber,
                    encomenda.Opportunity.Name,
                    encomenda.Id
                )
            );
        }
        return itens;
    }

    private static List<Item> tarefas(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        for (Task tarefa : [
            SELECT Id, Subject, ActivityDate, What.Name
            FROM Task
            WHERE OwnerId = :eu AND IsClosed = FALSE AND ActivityDate != NULL AND ActivityDate <= :fim
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(tarefa.ActivityDate, 'Tarefa', 'standard:task', tarefa.Subject, tarefa.What.Name, tarefa.Id)
            );
        }
        return itens;
    }

    private static List<Item> eventos(Id eu, Date hoje, Date fim) {
        List<Item> itens = new List<Item>();
        for (Event evento : [
            SELECT Id, Subject, ActivityDate, What.Name
            FROM Event
            WHERE OwnerId = :eu AND ActivityDate >= :hoje AND ActivityDate <= :fim AND Subject != :EVENTO_DE_TEST_DRIVE
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(evento.ActivityDate, 'Evento', 'standard:event', evento.Subject, evento.What.Name, evento.Id)
            );
        }
        return itens;
    }

    /** Contratos de leasing ou renting activos que acabam em breve. */
    private static List<Item> contratosATerminar(Id eu, Date hoje, Date limite) {
        List<Item> itens = new List<Item>();
        if (!podeLer(Contract.SObjectType, Contract.EndDate)) {
            return itens;
        }
        for (Contract contrato : [
            SELECT Id, Name, ContractNumber, EndDate
            FROM Contract
            WHERE OwnerId = :eu AND Status = 'Activated' AND EndDate >= :hoje AND EndDate <= :limite
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(
                    contrato.EndDate,
                    'Contrato termina',
                    'standard:contract',
                    String.isBlank(contrato.Name) ? 'Contrato ' + contrato.ContractNumber : contrato.Name,
                    'Propor a renovação',
                    contrato.Id
                )
            );
        }
        return itens;
    }

    /** Planos de manutencao (contratos de servico) que acabam em breve. */
    private static List<Item> planosATerminar(Id eu, Date hoje, Date limite) {
        List<Item> itens = new List<Item>();
        if (!podeLer(ServiceContract.SObjectType, ServiceContract.EndDate)) {
            return itens;
        }
        for (ServiceContract plano : [
            SELECT Id, Name, EndDate
            FROM ServiceContract
            WHERE OwnerId = :eu AND EndDate >= :hoje AND EndDate <= :limite
            WITH USER_MODE
        ]) {
            itens.add(
                novoItem(
                    plano.EndDate,
                    'Plano de manutenção termina',
                    'standard:service_contract',
                    plano.Name,
                    'Propor a renovação',
                    plano.Id
                )
            );
        }
        return itens;
    }

    /** Atrasado primeiro, depois um grupo por dia, por ordem, e no fim A renovar. */
    private static List<Grupo> agrupar(List<Item> itens, List<Item> aRenovar) {
        itens.sort();
        Grupo atrasados = new Grupo();
        atrasados.titulo = ATRASADO;
        atrasados.atrasado = true;
        Map<Date, Grupo> grupoDoDia = new Map<Date, Grupo>();
        List<Date> dias = new List<Date>();
        for (Item item : itens) {
            if (item.atrasado) {
                atrasados.itens.add(item);
                continue;
            }
            if (!grupoDoDia.containsKey(item.data)) {
                Grupo dia = new Grupo();
                dia.titulo = tituloDoDia(item.data);
                grupoDoDia.put(item.data, dia);
                dias.add(item.data);
            }
            grupoDoDia.get(item.data).itens.add(item);
        }

        List<Grupo> grupos = new List<Grupo>();
        if (!atrasados.itens.isEmpty()) {
            grupos.add(atrasados);
        }
        for (Date dia : dias) {
            grupos.add(grupoDoDia.get(dia));
        }
        if (!aRenovar.isEmpty()) {
            aRenovar.sort();
            Grupo renovar = new Grupo();
            renovar.titulo = A_RENOVAR;
            renovar.renovar = true;
            renovar.itens = aRenovar;
            grupos.add(renovar);
        }
        return grupos;
    }

    private static Item novoItem(Date data, String tipo, String icone, String titulo, String detalhe, Id registoId) {
        Item item = new Item();
        item.data = data;
        item.quando = dataCurta(data);
        item.tipo = tipo;
        item.icone = icone;
        item.titulo = titulo;
        item.detalhe = detalhe;
        item.registoId = registoId;
        item.atrasado = data < Date.today();
        item.chave = registoId + '-' + tipo;
        return item;
    }

    /** O utilizador so ve uma fonte se puder ler o objeto e a data dela. */
    private static Boolean podeLer(SObjectType objeto, SObjectField data) {
        return objeto.getDescribe().isAccessible() && data.getDescribe().isAccessible();
    }

    private static String diaDaSemana(Date dia) {
        // 1 de Janeiro de 1900 foi uma segunda-feira.
        Integer desdeSegunda = Math.mod(Date.newInstance(1900, 1, 1).daysBetween(dia), 7);
        return DIAS_DA_SEMANA[desdeSegunda];
    }

    private static String dataCurta(Date dia) {
        return String.valueOf(dia.day()).leftPad(2, '0') + '/' + String.valueOf(dia.month()).leftPad(2, '0');
    }
}
