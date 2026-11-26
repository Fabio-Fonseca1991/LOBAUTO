/**
 * Os utilizadores com que os testes actuam: o comercial de frotas e a comercial
 * de particulares.
 *
 * Os testes correm como o comercial, e nao como administrador, para apanharem a
 * falta de permissoes. Ate novembro de 2026 procuravam um utilizador activo de
 * cada perfil. Quando a comercial de particulares deixou de existir, os testes
 * desse lado deixaram todos de correr, e um deploy que os incluisse falhava.
 *
 * Agora: se ha um utilizador activo com o perfil, e esse (o percurso continua a
 * ser o de uma pessoa real). Se nao ha, o teste cria um so para si, com o mesmo
 * perfil, o mesmo papel e o mesmo grupo de permissoes; a Salesforce desfaz tudo
 * no fim. Criar um utilizador num teste nao gasta licenca (verificado em 24 de
 * novembro de 2026, com as quatro licencas em uso). Um utilizador inactivo nao
 * serve: System.runAs recusa-o e nenhum registo pode ficar em seu nome.
 */
@IsTest
public class UtilizadoresDeTeste {
    /** O papel de cada perfil: e pelo papel que as regras de partilha dao as contas a cada comercial. */
    private static final Map<String, String> PAPEL = new Map<String, String>{
        'Comercial B2B Lobauto' => 'Standard_B2B_User',
        'Comercial B2C Lobauto' => 'Standard_B2C_User'
    };
    /** O grupo de permissoes de cada perfil: e por ele que chegam os campos e os objectos. */
    private static final Map<String, String> GRUPO = new Map<String, String>{
        'Comercial B2B Lobauto' => 'Comercial_B2B',
        'Comercial B2C Lobauto' => 'Comercial_B2C'
    };
    /** Os outros permission sets que a comercial real tinha, quando existem na org. */
    private static final List<String> OUTROS = new List<String>{ 'LOBA_AC_Campos' };

    private static Map<String, User> criados = new Map<String, User>();

    /**
     * O utilizador com que um teste actua como um perfil.
     * @param perfil Nome do perfil, por exemplo "Comercial B2C Lobauto"
     * @return Um utilizador activo com esse perfil: o da org, ou um criado so para o teste
     */
    public static User comPerfil(String perfil) {
        if (criados.containsKey(perfil)) {
            return criados.get(perfil);
        }
        // O mais antigo primeiro: e a pessoa real, e nao um utilizador que um @TestSetup tenha criado.
        List<User> activos = [
            SELECT Id
            FROM User
            WHERE Profile.Name = :perfil AND IsActive = TRUE
            ORDER BY CreatedDate, Id
            LIMIT 1
        ];
        if (!activos.isEmpty()) {
            return activos[0];
        }
        User novo = criar(perfil);
        criados.put(perfil, novo);
        return novo;
    }

    private static User criar(String perfil) {
        Id perfilId = [SELECT Id FROM Profile WHERE Name = :perfil LIMIT 1].Id;
        List<UserRole> papeis = [SELECT Id FROM UserRole WHERE DeveloperName = :PAPEL.get(perfil) LIMIT 1];
        String unico = String.valueOf(Math.abs(Crypto.getRandomInteger()));
        User novo = new User(
            ProfileId = perfilId,
            UserRoleId = papeis.isEmpty() ? null : papeis[0].Id,
            FirstName = 'Teste',
            LastName = perfil,
            Alias = ('t' + unico).left(8),
            Email = 'teste.' + unico + '@exemplo-lobauto.pt',
            Username = 'teste.' + unico + '@exemplo-lobauto.pt',
            TimeZoneSidKey = 'Europe/Lisbon',
            LocaleSidKey = 'pt_PT',
            EmailEncodingKey = 'UTF-8',
            // A lingua dos utilizadores reais da org; pt_PT so existe aqui como formato regional (LocaleSidKey).
            LanguageLocaleKey = 'en_US'
        );
        // Utilizadores e permissoes sao objectos de configuracao: gravam-se noutro contexto, para o teste poder
        // gravar a seguir contas e negocios (a Salesforce nao deixa misturar os dois na mesma transaccao).
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert novo;
            List<PermissionSetAssignment> acessos = new List<PermissionSetAssignment>();
            for (PermissionSetGroup grupo : [
                SELECT Id
                FROM PermissionSetGroup
                WHERE DeveloperName = :GRUPO.get(perfil)
            ]) {
                // Num teste o grupo nao se recalcula sozinho.
                Test.calculatePermissionSetGroup(grupo.Id);
                acessos.add(new PermissionSetAssignment(AssigneeId = novo.Id, PermissionSetGroupId = grupo.Id));
            }
            for (PermissionSet outro : [SELECT Id FROM PermissionSet WHERE Name IN :OUTROS]) {
                acessos.add(new PermissionSetAssignment(AssigneeId = novo.Id, PermissionSetId = outro.Id));
            }
            insert acessos;
        }
        return novo;
    }
}