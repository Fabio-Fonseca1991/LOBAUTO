# Diário do Projeto LOBAUTO

Este é o registo único de todo o trabalho feito no LOBAUTO, de 12 de agosto a 7 de outubro de 2026, no VS Code com o Salesforce CLI, o Git e o Claude Code. Está por ordem de datas: o que se fez em cada dia, as decisões de negócio tomadas, os problemas encontrados e como foram resolvidos. No fim estão as decisões que ficaram como regra, as lições técnicas, os números finais e o que falta fazer.

O detalhe de cada funcionalidade grande continua nos documentos de design e nos planos em [`docs/superpowers/`](superpowers/). Cada entrada do diário aponta para o documento certo.

## O projeto em poucas linhas

- **O que é:** um CRM Salesforce para a Lobauto, um concessionário e oficina Mercedes-Benz fictício com dois negócios muito diferentes: a venda de viaturas a particulares no stand (B2C) e a venda ou o aluguer de frotas a empresas (B2B).
- **Onde corre:** no org Developer Edition `mercedeslobauto-dev-ed` (alias `LobautoOrg`), com um site público em Experience Cloud (LWR) em https://mercedeslobauto-dev-ed.develop.my.site.com.
- **Utilizadores de teste:** Flávia Barros, comercial de particulares, e Ricardo Fonseca, comercial de frotas. O org é administrado por Fábio Fonseca.
- **Repositório:** projeto SFDX (API 67.0) no GitHub, ramo `paginas-lead`.
- **Contexto:** projeto da Academia CESAE Digital + LOBA (módulo Fundamentos de Negócio e CRM), apresentado à LOBA a 8 de outubro de 2026.

---

## Agosto

### 12 de agosto · O repositório nasce

- Criado o repositório Git do projeto.
- Até ao fim de agosto, a base foi montada diretamente no org: objetos, record types, processos de venda e o primeiro site.

### 30 de agosto · O org entra no Git

- Retrieve completo do org: mais de 5 300 componentes (objetos e campos, record types, processos de venda, regras de validação, flows, Apex, LWC, layouts, perfis, permission sets, relatórios, dashboards, templates de email e definições), a partir de um manifest gerado do próprio org (`manifest/package-all.xml`).
- A partir daqui, o repositório passa a ser o sítio onde se trabalha, e o org recebe as alterações por deploy.

---

## Setembro

### 1 de setembro · Limpeza e qualidade

- Ponto de restauro: Prettier e ESLint em todo o código. A navbar do site tinha as linhas todas duplicadas (de 3 492 para 1 924 linhas). O `.prettierrc` foi alinhado com o estilo que o código já usava: 4 espaços e aspas simples.
- O controller do catálogo passou a escapar os caracteres `%` e `_` na pesquisa.
- Código morto apagado: o `LobautoNavigationController` não era usado por ninguém.
- As páginas `lobautoStandPage` e `lobautoFleetPage`, que só diferiam em duas palavras, foram fundidas num só `lobautoCatalogPage` com uma propriedade `variant`.
- Novo rodapé do site (`lobautoFooter`), com a banda de silhuetas da frota em SVG (Actros, Sprinter, Atego, GLE, Vito, Classe E e Classe A) e o link obrigatório do Livro de Reclamações.
- **Lição:** o Salesforce recusa remover uma propriedade de design que uma página publicada ainda usa. As propriedades obsoletas ficam declaradas num bloco comentado até a página deixar de as usar.

### 2 de setembro · O rodapé com fotografia

- O desenho SVG da frota deu lugar a uma fotografia da gama Mercedes-Benz ao anoitecer (recurso estático `LobautoFleetBackdrop`).
- A imagem original tinha 2,7 MB. Cortada e reduzida para 1920 × 627 em JPEG, ficou com 78 KB, porque o Developer Edition só tem 20 MB para ficheiros.

### 5 de setembro · Auditoria das frotas: 21 falhas fechadas

- Um teste de ponta a ponta ao funil de frotas encontrou **21 formas de o processo aceitar trabalho que o negócio não aceita**. O caminho feliz funcionava; quase nada à volta estava protegido.
    - A mesma viatura podia ser prometida a dois clientes, e o segundo negócio a fechar ficava com ela. Novo flow `Impedir_Viatura_em_Dois_Negocios`.
    - As reservas nunca eram libertadas quando se apagava uma linha, se trocava a viatura ou se apagava o negócio. Três flows mantêm agora a reserva igual à linha, e um negócio aberto com viaturas já não se pode apagar.
    - Reabrir um negócio ganho deixava as viaturas vendidas e duplicava as linhas do contrato.
    - Os flows de stock liam e gravavam uma viatura de cada vez e partiam às 50 viaturas. Agora 900 viaturas custam 22 consultas e 11 gravações.
- 17 regras de validação novas no negócio, 2 na linha e 1 na viatura: data do CPCV a partir dessa etapa, motivo de perda, valores possíveis, viaturas num negócio de frota ganho.
- A aprovação de desconto ficou finalmente alcançável: o estado da aprovação fica num campo, um flow submete-a no CPCV e uma regra impede o fecho até estar aprovada.
- **Decisão:** viaturas e oficina são negócios separados. O catálogo foi dividido: o price book Oficina tem as peças e a mão de obra das ordens de trabalho; o Stand Viaturas e o B2B têm as viaturas e os planos de manutenção. Um nunca chega ao outro.
- CPCV em PDF com a marca Lobauto e NIF na conta do cliente.
- Verificado com 99 verificações em 15 conjuntos de testes, corridos como transações reais no org e desfeitos no fim (rollback).
- No mesmo dia, ao percorrer o funil como um comercial a sério, viu-se que **o processo funcionava para o administrador, mas não para o comercial**: 20 campos de que as regras dependiam estavam fechados nos perfis.
    - Novo modelo de acesso: os perfis são cópias do Minimum Access, e tudo vem de permission sets (`Vendas_Base`, `Gestao_de_Frotas_B2B`, `Particulares_B2C`, `B2BComercialQuotes`) juntos em dois grupos, Comercial B2B e Comercial B2C. A `Vendas_Base` ganhou 68 campos standard e a de frotas mais 15.
    - O teste `PercursoComercialB2BTest` passou a correr como o comercial, não como administrador, e tem de ser `with sharing` para não passar pelas razões erradas.
    - O Prettier estava a estragar todos os perfis (partia as tags `<flow>`). Perfis e permission sets saíram do Prettier.
- O funil de particulares recebeu as mesmas proteções que as frotas já tinham. Havia no org um negócio sem cliente, por isso o caso não era teórico.
    - O CPCV lia a morada de faturação, que está vazia nos particulares, e saía sem morada. Agora lê a morada certa para cada tipo de cliente.
    - A ficha do cliente particular ainda era a de empresa (receita anual, número de empregados, ticker). Passou a mostrar email, telemóvel e morada.
    - Os particulares passaram a ter aprovação de desconto acima de 5 %.
    - A conversão da lead passou a levar o test drive, a retoma e o financiamento.
- O deploy ensinou quatro coisas que só o org podia dizer: um flow com as atribuições no elemento errado; duas regras que prendiam registos antigos (passaram a disparar só quando o valor muda); campos novos sem permissões nem para o administrador; e o nome de uma Person Account, que não se pode escrever.
- Resultado verificado no org: 16 negócios abertos passaram para o catálogo Stand Viaturas, e um CPCV real saiu com a morada, o NIF, o telemóvel e o email que antes saíam em branco.

### 6 de setembro · Partilha corrigida e campos com nomes legíveis

- A regra que partilha as contas de empresa com o comercial de frotas também apanhava a conta do próprio stand (Lobauto — Stock). Como as viaturas seguem a conta, o Ricardo podia editar as 28 viaturas em stock. A conta do stand saiu da regra.
- **Os 146 campos custom foram renomeados** para CamelCase sem underscores (111 mudaram). O Salesforce tinha trocado as letras acentuadas por underscores: `Data_Pr_xima_Inspe_o__c` passou a `DataDaProximaInspecaoIPO__c`.
    - Um deploy não serve para isto: cria um campo novo e deixa os dados no antigo. Foi usado o `renameMetadata` da Metadata API, chamado por Apex anónimo dentro do org.
    - Armadilhas: o Salesforce recusa renomear um campo que o Apex usa, e diz isso dentro de uma resposta HTTP 200, por isso a primeira volta contou 111 sucessos quando 21 tinham falhado. E os lookups têm também o nome da relação (`__r`) para mudar.

### 11 de setembro · A Flávia não conseguia fazer uma venda

- Testado como a Flávia, o percurso de particulares partia logo no início: os perfis não tinham layouts de publicação nem de tarefas, eventos e produtos; a app LOBAUTO estava escondida; e não havia acesso aos campos das atividades.
- Lead de particular: a retoma saiu da lead, porque fazia falhar todas as conversões; os estados ficaram na ordem certa; o Path ganhou orientação em cada passo.
- Negócio de particular: saiu a etapa de proposta (a viatura reserva-se na Negociação), o botão Gerar CPCV (PDF) passou a ser a primeira ação e a data do test drive passou a criar um evento no calendário.
- A retoma declarada no site voltou a passar para o negócio: as regras da retoma só começam na Negociação, quando a viatura é avaliada.
- Os comerciais ganharam o envio de email.

### 14 de setembro · Limpeza do Developer Edition, retoma e planos

- Saíram os restos de exemplo do Developer Edition (SLA, Customer Priority, FedEx...): 85 itens de layout e 1 036 permissões de campo. Dados corrigidos no org: 225 ordens de trabalho e 718 linhas re-preçadas com o catálogo Oficina.
- **A retoma entra no stock quando o negócio é ganho**, como usada e Em Preparação, ligada ao negócio. Uma viatura que a Lobauto já conhece volta ao seu próprio registo, pela matrícula, em vez de criar um duplicado.
- **Plano de manutenção em cada carro novo:** o Path empurra-o, mas nunca é obrigatório, e nunca vai num usado. Ao ganhar, o cliente recebe o contrato de serviço, a linha do plano ligada ao carro e a cobertura (entitlement).
- **O stand só vende carros:** carrinhas e camiões são das frotas. As entradas deles no price book do stand ficaram inativas.

### 15 de setembro · A viatura certa e o CPCV automático

- A regra "uma venda não pode ser ganha sem viatura" contava linhas, não carros. Um negócio podia ser ganho só com o modelo, e o cliente ficava sem viatura nenhuma. Agora conta as viaturas escolhidas, através de um roll-up alimentado por uma checkbox que um flow marca na linha.
- **O CPCV passou a ser gerado sozinho** quando o negócio entra nessa etapa: datado de hoje, transformado em PDF e guardado no negócio. O PDF não se pode gerar dentro da gravação, por isso o flow põe um pequeno trabalho Apex em fila (`CpcvAutomatico`).
- A regra `CPCV_completo` recusa a etapa enquanto faltar alguma coisa que o contrato imprime: a viatura, a data de entrega, o sinal, o financiamento, o valor, e o NIF e a morada do cliente.
- **Decisão:** o passo Negociação do Path mostra os campos que o CPCV exige, para o comercial os ver antes de tentar avançar.
- Pequenos acertos: os contadores dizem que são contadores (a Flávia tentou escrever num); nos flows, o nome de um particular vinha vazio e passou a usar o nome e o apelido; a lista de cotações saiu da venda a particulares, que não usa cotações.

### 24 de setembro · Catálogo, fotografias e páginas da lead

- Novo separador **Catálogo** na app: os produtos em grelha, com filtros e pesquisa que ignora acentos ("travoes" encontra "Travões"). Segue o desenho standard da Salesforce (SLDS). Design: [Catálogo](superpowers/specs/2026-09-24-catalogo-produtos-grid-design.md) · Plano: [Catálogo](superpowers/plans/2026-09-24-catalogo-produtos-grid.md).
- Cada um dos 47 produtos ganhou uma fotografia do Unsplash, guardada só como link, para não gastar o armazenamento do org.
- O site passou a mostrar o catálogo aos visitantes (permission set `Site_Lobauto_Visitantes`).
- **As páginas da lead ganharam uma coluna direita útil:** o modelo de interesse com as viaturas em stock, orçamento e financiamento, retoma, test drive, e o botão Marcar Test Drive. Design: [Páginas da lead](superpowers/specs/2026-09-24-paginas-lead-design.md) · Plano: [Páginas da lead](superpowers/plans/2026-09-24-paginas-lead.md).

### 28 de setembro · Auditoria B2B e IA nas leads de frota

O dia com mais trabalho do projeto: 35 commits.

- **Auditoria do processo de frotas, etapa 1 (a lead).** Design: [Auditoria B2B](superpowers/specs/2026-09-28-b2b-sales-process-audit-design.md) · Plano: [Etapa 1](superpowers/plans/2026-09-28-b2b-audit-stage-1-lead.md).
    - **Decisão:** a lead de frota só qualifica: Novo, Contactado, Qualificado, e depois Convertido ou Perdido. A análise e a proposta vivem no negócio.
    - A empresa passou a ser obrigatória numa lead de frota; o Path guia cada passo; há listas e um relatório de leads por estado; as listas e os avisos de duplicados aparecem em português.
- **IA nas leads de frota com Agentforce.** Design: [IA nas leads de frota](superpowers/specs/2026-09-28-b2b-lead-ai-research-and-suggestions-design.md).
    - O agente Pesquisador de Empresas pesquisa a empresa na web, com a ação standard Search the Web.
    - O agente Consultor de Frota sugere uma frota a partir do catálogo real, com preços de frota e stock.
    - Os botões Pesquisar Empresa e Sugestões abrem um ecrã onde o comercial lê e corrige a resposta antes de a guardar. Na conversão, a pesquisa passa para a conta e a sugestão para o negócio.
    - O texto do agente vinha embrulhado em JSON (`{"type":"Text","value":...}`). A classe `TextoDaRespostaDoAgente` tira o texto.
    - Novo cartão na lead de frota: "Já é cliente?", com os negócios, as viaturas e os contratos da empresa.
    - **Decisão:** nada de agentes descartáveis no org para descobrir como algo funciona ("keep it simple and clean"). A resposta foi encontrada em projetos públicos da própria Salesforce.
- **O negócio de frota ficou limpo:** etapas e estados em português, botões no cabeçalho de 31 para 6, e o campo "Falta para o CPCV", que diz em português o que falta para avançar.
- **O banco entrou na cotação:** o desconto é aprovado antes de a proposta sair, e uma cotação financiada só é aceite com a aprovação do banco recebida.

### 29 de setembro · Etapas em português

- Neste org, o nome de uma etapa não se pode mudar. Foram criadas etapas novas com o nome em português (Prospeção, Qualificação, ..., CPCV, Ganho, Perdido).
- Os 33 negócios foram migrados primeiro num ensaio com rollback e só depois a sério, enquanto as automações ainda usavam os nomes antigos, para nenhum flow disparar. Depois mudaram-se os flows, as regras, os Paths e os testes, e as etapas antigas ficaram inativas. Nenhuma data ou probabilidade mudou.
- A cotação passou a ser uma cópia do negócio, sem sincronização, porque o Sync apagava linhas e perdia as viaturas escolhidas.

### 30 de setembro · O processo de cotações refeito

- Ao usar a cotação numa proposta real, o utilizador disse: "the Quotes part makes no sense to me". Em vez de adivinhar, foram feitas as perguntas de negócio, e o processo foi redesenhado. Design: [Cotações de frota](superpowers/specs/2026-09-30-fleet-quote-process-design.md).
    - **Decisão:** a proposta constrói-se na cotação, com os modelos, o preço de catálogo e o desconto em percentagem.
    - Há uma proposta de cada vez: uma nova substitui a anterior, que fica Recusada.
    - A direção aprova acima de 5 % ou 1,5 milhões, e o CEO acima de 10 % ou 5 milhões, antes de a proposta ser apresentada.
    - Quando o cliente aceita, o negócio recebe uma linha por viatura.
- Depois do primeiro uso: a aprovação final passou a pôr a cotação logo em Apresentada, porque o Path, a partir de Aprovada, pedia a aprovação outra vez.
- Só o "Pronto pagamento" dispensa o banco. Uma modalidade em branco tinha deixado passar a cotação 00000013.
- Novo template de email Proposta de Frota, com o logótipo da navbar do site.
- **O bug do sinal:** aceitar a cotação 00000012 falhava com "o sinal não pode ser superior ao valor do negócio". O código apagava as linhas antigas antes de inserir as novas, e nesse instante o negócio valia 0 €, menos do que os 10 000 € de sinal. Agora insere primeiro e apaga depois.

### 1 de outubro · Logótipo nos PDFs e escolha de viaturas num clique

- O CPCV e a proposta passaram a ter o logótipo da navbar (`LobautoPdfLogo`).
- Botão Escolher Viaturas: cada linha sem viatura recebe uma livre do mesmo modelo, a mais antiga primeiro. Uma proposta revista mantém as viaturas já escolhidas, e cada linha da cotação mostra quantas há em stock e quantas são a encomendar.
- Um negócio de frota ganho sem contrato passou a receber um automaticamente.
- Ensaio com rollback do Sync da cotação, na Aveiro: **18 de 18 ligações às viaturas perdidas**. O Sync saiu de vez.
- Dois designs novos: [Encomendas à fábrica](superpowers/specs/2026-10-01-fleet-factory-orders-design.md) e [Preço da manutenção pela frota](superpowers/specs/2026-10-01-fleet-maintenance-pricing-design.md).
- **Lição:** a comparação entre o org e o repositório correu no mesmo comando que o deploy. Disse "diferente", mas o deploy seguiu e sobrescreveu a página da cotação que o utilizador tinha refeito no App Builder (foi restaurada). Desde então, a comparação é um passo separado que pára tudo se houver diferenças.

---

## Outubro

### 5 de outubro · A Lobauto como locadora

Design e plano: [Modelo locador](superpowers/specs/2026-10-05-fleet-lessor-model-and-pipeline-fixes-design.md) · [Plano](superpowers/plans/2026-10-05-fleet-lessor-model-and-pipeline-fixes.md).

- O Sync Quote saiu da página da cotação.
- O contrato de manutenção de uma frota passou a existir só quando há plano vendido, ao preço do plano. O negócio só entra em Negociação com a proposta apresentada ou aceite. Recuar do CPCV apaga a data do CPCV. Linhas iguais agrupam-se por modelo.
- **Leasing e renting são da Lobauto:** a mensalidade é calculada na cotação (amortização mais a taxa sobre o capital médio empatado; o renting soma a manutenção). A taxa vive numa Custom Metadata, Condições de Locação, e cada cotação guarda a taxa com que foi feita. Toda a locação vai à direção, e o banco só entra no crédito.
- Numa frota em leasing ou renting, o documento é o **Contrato de Leasing ou de Renting**, não o CPCV (nova página `Lobauto_Contrato_Locacao`). No fecho, as viaturas ficam Em Contrato, sob um Contract ativado.
- O dinheiro da locação passou do contrato de manutenção para o Contract. Os relatórios de rentabilidade e de retorno foram refeitos.
- Revisão de código: um plano tem de ter duração, cada viatura fica coberta pelo seu plano, e um negócio reaberto não cria um segundo contrato.

### 6 de outubro · Oficina, encomendas à fábrica e páginas iniciais

- **Oficina:** o caso mostra a viatura e a cobertura; o cliente do caso passa a ser o dono da viatura; a cobertura segue a viatura; os tipos, os motivos e os estados passaram para o vocabulário da oficina em português (os 32 casos foram migrados); novo Path "Caso da Oficina".
- O objeto Asset passou a chamar-se Viatura / Viaturas, para não se confundir com os modelos do catálogo.
- **Encomendas à fábrica:** quando o cliente aceita a proposta, cada linha recebe primeiro uma viatura livre do stock (a mais antiga) e, para o que falta, é criada uma encomenda à Mercedes-Benz Portugal com viaturas Em Trânsito já reservadas. Quando a encomenda chega, as viaturas ficam reservadas para o negócio ou voltam ao stock.
- **Página inicial de cada comercial:** "A Minha Agenda", com os próximos 14 dias (test drives, CPCV previstos, entregas, propostas a expirar, encomendas a chegar, contratos a renovar), e os seus relatórios. Antes, a página aparecia vazia ao Ricardo e à Flávia, porque mostrava gráficos que só o administrador podia ler.
- O dashboard da direção passou a mostrar o pipeline de cada comercial e os casos abertos da oficina.
- A app passou a usar o logótipo com a estrela Mercedes.
- **Dados:** o pedido de 50 viaturas por modelo ocupava todo o armazenamento do org (cerca de 3 MB de 5 MB). Ficou acordado um mínimo de 5 por modelo, e as frotas maiores do que o stock passam por encomendas à fábrica.

### 7 de outubro · Assistente Comercial, CPCV por email, site e business case

O último dia antes da apresentação à LOBA.

- **"Falta para o CPCV" vazio:** a Cimentos do Tejo cumpria tudo, mas o campo vinha vazio. A fórmula comparava a data do test drive, que numa frota não existe, e uma data vazia fazia falhar a condição inteira. Primeiro escreveu-se um teste que reproduzia o erro, e só depois se corrigiu.
- **Assistente Comercial, um só chat Agentforce para os comerciais.** Design: [Assistente Comercial](superpowers/specs/2026-10-07-assistente-comercial-design.md).
    - Um router e três áreas: vendas (as 10 leads e os 10 negócios mais importantes, os próximos test drives e o que falta para fechar um negócio), pesquisa de empresa e sugestão de frota.
    - Quatro ações Apex que leem o org como a pessoa que pergunta. Os negócios ordenam-se pelo valor ponderado (Expected Revenue).
    - Os botões das leads passaram a usar o assistente, e os dois agentes antigos foram desativados.
    - Ao testar, o botão Sugestões voltou com duas respostas misturadas. A leitura do trace mostrou transições entre áreas que não eram precisas, e foram retiradas.
    - 223 testes Apex a passar e 92 % de cobertura.
- **Ricardo, "No access to Einstein Bots":** o botão Pesquisar Empresa chama o agente a partir de um flow, e isso exige o permission set standard AgentPlatformBuilder. O acesso ao agente sozinho não chega.
- **CPCV para particulares por email:** novo template CPCV Particular. A janela de email não deixava usar o template nem anexar ficheiros, por isso foi criado o botão **Enviar CPCV**, que envia o email com o último CPCV em anexo e o guarda nas atividades.
- O cabeçalho do cliente particular passou a mostrar o telemóvel, o email e o dono. "Lista comprada" saiu da origem da lead.
- **Site.** Design: [Site: modelos, frotas e Sobre nós](superpowers/specs/2026-10-07-site-modelos-frotas-sobre-design.md).
    - Os visitantes viam "0 veículos": com o acesso seguro de convidados, o visitante só vê o que uma regra de partilha para convidados lhe dá, e o Product2 não tinha nenhuma.
    - Os links do site estavam azuis e alguns botões tinham perdido o fundo, porque a regra `a:link` do tema ganhava aos componentes. Os estilos passaram a incluir `:link` e `:visited`.
    - Páginas novas: `/modelo` com ficha técnica, stock e simulador de financiamento; `/frota` só de contacto, que cria uma lead Empresa B2B; e `/sobre` com o mapa. `/empresas` foi apagada.
    - **Decisão:** uma lead do site com empresa passa a ser Empresa B2B, e sem empresa Particular B2C.
    - Os links do site pré-preenchem a mensagem do formulário de contacto, e os preços aparecem em formato português (50 100 €).
    - Fotografias do Unsplash nos banners e nos cartões, em vez dos fundos todos pretos.
- **Frotas:** o botão Escolher Viaturas deu lugar ao **Enviar CPCV** também no negócio de frota. Envia ao contacto principal o novo template CPCV Empresa, com o CPCV ou o Contrato de Leasing/Renting em anexo. A conta da empresa passou a mostrar a sua frota, e o cabeçalho da empresa perdeu o Account Site e o Type.
- **Preparação da apresentação à LOBA:**
    - Guia de Defesa, com as perguntas prováveis e as respostas, num artefacto privado.
    - [Business Case em PDF](business-case/Business-Case-LOBAUTO.pdf), nas 9 secções da professora: investimento de 61 240 € no ano 1, 89 758 € de benefício por ano, ROI de 70 % a 3 anos e payback em 14 meses.
    - Este diário.

## Novembro

### 24 de novembro · A cotação diz o que falta, e o fecho ficou mais apertado

Quatro melhorias que nasceram do trabalho com os agentes LOBA: antes de um agente escrever propostas, um teste percorreu a cotação de frota do princípio ao fim, como o Ricardo e como o administrador, e mostrou onde o processo deixava passar o que não devia.

- **A cotação diz se precisa de aprovação e o que falta para apresentar.** Dois campos novos, calculados: **Precisa de aprovação** (leasing ou renting, mais de 5 % de desconto, ou mais de 1,5 milhões) e **Falta para apresentar**, no estilo do «Falta para o CPCV»: lista tudo o que o flow Proposta Completa recusaria (modalidade, prazo e residual, planos do renting, entrada) e, quando não falta nada, diz «Nada. Pode apresentar.» ou «Nada. Segue para aprovação.». Os limites ficaram escritos num só sítio: a regra Apresentar só com desconto aprovado e a entrada do processo de aprovação passaram a ler o campo. O flow Cotação sem Aprovação fica Apresentada guarda os mesmos limites por extenso, porque corre antes de gravar, quando uma fórmula ainda mostra o valor antigo.
- **Uma frota só é ganha depois do CPCV** (regra nova, Ganho só depois do CPCV). Antes podia saltar da Negociação para Ganho, sem contrato-promessa e sem data do CPCV. E no Ganho passou a exigir-se uma viatura em **cada** linha de viatura, como no CPCV: bastava uma.
- **Uma proposta de um negócio fechado já não pode ser aceite** (regra nova). Aceitar reserva viaturas e encomenda as que faltam; num negócio perdido isso encomendava carros para uma venda que não existe.
- **A conta Mercedes-Benz Portugal não é um cliente.** A primeira encomenda à fábrica criava-a como uma conta de empresa qualquer, e o comercial podia editá-la. Passou a ter Type = Other, como a conta do stock: o comercial vê a conta e a encomenda, mas não as edita. O script `scripts/apex/criar-conta-do-fornecedor.apex` cria-a antes da primeira encomenda.
- **A recusa guarda o motivo.** Dois campos novos na cotação, **Motivo da Recusa** (os motivos de perda do negócio) e **Palavras do Cliente**. Não são obrigatórios, porque uma cotação também fica Recusada sozinha quando se cria uma nova, e podem ser preenchidos depois.
- **O que não foi preciso:** deixar o administrador enviar a proposta de um comercial para aprovação. O teste mostrou que a Salesforce já deixa passar um administrador.
- **Testes:** sete casos novos no percurso do comercial B2B, 105 testes do lado das frotas a passar. Os campos novos chegam ao Ricardo pelo grupo Comercial B2B, que a Salesforce recalcula em segundo plano; num teste é preciso pedir esse recálculo (`Test.calculatePermissionSetGroup`).
- **Em produção no mesmo dia:** validação só de verificação com os 105 testes das frotas, depois o deploy dessa mesma validação, e a conta Mercedes-Benz Portugal criada pelo script.
- **Os testes deixaram de depender de uma pessoa.** A comercial de particulares deixou de existir como utilizadora, e os 41 testes desse lado procuravam um utilizador ativo com o perfil dela: deixaram todos de correr. Um utilizador inativo não serve (o `System.runAs` recusa-o, e nenhum registo pode ficar em seu nome). A classe nova `UtilizadoresDeTeste` usa o utilizador ativo do perfil quando existe e, quando não existe, cria um só para o teste, com o mesmo perfil, papel e grupo de permissões; criar um utilizador num teste não gasta licença. Onze classes de teste passaram a pedir o utilizador a essa classe; 78 testes a passar.
- **Ficou à vista:** o processo de aprovação da cotação no repositório tinha um nome de utilizador que já não existe; ficou igual ao da org.

---

## As decisões que ficaram como regra

As regras de negócio foram decididas pelo utilizador, uma a uma, e cada uma está aplicada no org.

- **Dois funis separados:** particulares (B2C) e frotas (B2B), com record types, price books, páginas, Paths e regras próprios.
- **Particulares não usam cotações.** O documento é o CPCV, gerado automaticamente.
- **O stand só vende carros.** Carrinhas e camiões são vendidos às frotas.
- **A viatura física é o Asset, durante toda a vida:** do stock ao cliente, à oficina e de volta como retoma. O Product2 é só o modelo de catálogo.
- **O negócio fecha na data do CPCV.** A entrega é depois ("o carro pode ser vendido hoje e ser entregue amanhã").
- **O plano de manutenção é proposto em cada carro novo,** mas nunca é obrigatório e nunca vai num usado.
- **A retoma entra no stock Em Preparação,** identificada por um modelo do catálogo.
- **A lead de frota só qualifica.** A análise e a proposta vivem no negócio.
- **A proposta de frota constrói-se na cotação,** uma de cada vez, sem Sync.
- **No crédito, o banco paga à Lobauto.** No leasing e no renting, as viaturas continuam da Lobauto, sob um Contract. A manutenção vive no ServiceContract.
- **Viaturas e oficina são negócios separados,** com catálogos separados.
- **Acesso mínimo:** perfis Minimum Access, e todo o acesso por permission sets e grupos.
- **Nomes de API em CamelCase, sem underscores,** com as siglas em maiúsculas (CPCV, NIF, VIN).
- **Imagens por link externo,** porque o org só tem 5 MB de dados e 20 MB de ficheiros.
- **Marca:** o site é monocromático, preto à esquerda e prata à direita. A app interna segue o desenho standard da Salesforce (SLDS).
- **"Agente" quer dizer Agentforce.**
- **O código tem de ser explicável por um júnior:** simples, com comentários em português.

## Como trabalhámos

- **Primeiro o desenho, depois o código.** Cada funcionalidade grande começou com perguntas de negócio e um documento de design aprovado. Depois de aprovado uma vez, construiu-se sem pedir novas aprovações do mesmo trabalho.
- **Testar como o utilizador.** Os testes Apex de ponta a ponta correm como a Flávia e o Ricardo (`System.runAs`), e cada processo foi experimentado no org com o Login As. Foi assim que apareceram vários erros que os testes não apanhavam.
- **Verificar tudo à volta de cada alteração.** Comparar o org com o repositório antes de mexer, contar registos antes e depois de mudar dados, ensaiar com rollback e desfazer os registos de teste.
- **Ver antes de entregar.** Tudo o que é visual (site, PDFs, emails) foi visto em capturas de ecrã do site publicado, também com a largura de um telemóvel.
- **Ferramentas:** VS Code, Salesforce CLI, Git e GitHub, Claude Code, Prettier, ESLint e Husky no commit, testes Jest para os LWC, testes Apex, e o Chrome sem janela para as capturas de ecrã.

## Lições técnicas

- Uma propriedade de design usada por uma página publicada não se pode remover.
- Renomear um campo é o `renameMetadata`, não um deploy, que criaria um campo novo e perderia os dados.
- O Prettier estraga perfis e permission sets. Ficam fora dele.
- Apagar uma permissão de campo de um perfil não a retira: é preciso fazer deploy com `readable` e `editable` a `false`.
- Um teste que corre como o comercial tem de ser `with sharing`, ou passa pelas razões erradas.
- `getContentAsPDF` não pode correr dentro de uma gravação. O PDF gera-se num trabalho em fila (Queueable).
- Um roll-up não filtra por fórmulas nem por lookups preenchidos. Usa-se uma checkbox marcada por um flow.
- Dentro de uma fórmula de Flow, o nome de uma Person Account vem vazio.
- As regras de validação também correm nos estados intermédios de uma transação (o bug do sinal).
- Numa fórmula, um campo vazio não é falso nem zero (o "Falta para o CPCV" vazio).
- Neste org, o nome de uma etapa do negócio não se pode mudar.
- O Sync da Quote apaga as linhas do negócio que não copiou e perde as viaturas.
- O Web-to-Lead ignora o record type enviado pelo formulário. É um flow que o define.
- Com o acesso seguro de convidados, o visitante do site só vê o que uma regra de partilha para convidados lhe dá.
- O tema do site LWR pinta todos os links. Cada estilo de link tem de incluir `:link` e `:visited`.
- O LWC muda os `id` dos templates, mas não os `url(#id)`. No SVG de um LWC usam-se cores lisas.
- Chamar um agente a partir de um flow exige o permission set AgentPlatformBuilder.
- O org pode estar à frente do Git, porque as páginas também se editam no App Builder. Compara-se antes de cada deploy, como um passo separado.
- Algo no org reescreve a CloseDate ao ganhar um negócio. A causa nunca foi encontrada, e um flow repõe a data do CPCV.

## Os números a 7 de outubro de 2026

|                         |                                                               |
| ----------------------- | ------------------------------------------------------------- |
| Commits                 | 117, de 12 de agosto a 7 de outubro                           |
| Flows                   | 49, e nenhum trigger                                          |
| Regras de validação     | 48                                                            |
| Classes Apex de negócio | 24                                                            |
| Componentes LWC         | 24                                                            |
| Processos de aprovação  | 2 (desconto no negócio e cotação de frota)                    |
| Documentos em PDF       | 3 (CPCV, proposta de frota e contrato de leasing/renting)     |
| Templates de email      | 5                                                             |
| Agente Agentforce ativo | 1 (Assistente Comercial)                                      |
| Relatórios e dashboards | 21 relatórios nas pastas da Lobauto e o dashboard Visão Geral |
| Testes Apex             | mais de 220, todos a passar, com 92 % de cobertura            |
| Testes Jest             | 120, em 18 componentes                                        |

## O que falta fazer

- O fim dos contratos de leasing e renting: comprar pelo valor residual ou devolver a viatura ao stock como usada.
- O preço da manutenção calculado pelo histórico da frota, e as renovações dos planos 90 dias antes do fim (já desenhado, falta construir).
- RGPD: guardar o consentimento do formulário com data e finalidade, e ativar o reCAPTCHA.
- Integrações reais com a Mercedes-Benz (encomendas) e com os bancos (crédito), hoje simuladas com objetos standard.
- Sandboxes e um pipeline de deploy, em vez de deploy direto para um só org.
- As páginas de Privacidade e Termos no site, e uma área de cliente com login.
- Mais do que uma retoma por negócio, para as renovações de frota.

## Documentos de detalhe

| Data   | Design                                                                                                              | Plano                                                                          |
| ------ | ------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------ |
| 24 set | [Catálogo em grelha](superpowers/specs/2026-09-24-catalogo-produtos-grid-design.md)                                 | [Plano](superpowers/plans/2026-09-24-catalogo-produtos-grid.md)                |
| 24 set | [Páginas da lead](superpowers/specs/2026-09-24-paginas-lead-design.md)                                              | [Plano](superpowers/plans/2026-09-24-paginas-lead.md)                          |
| 28 set | [Auditoria do processo B2B](superpowers/specs/2026-09-28-b2b-sales-process-audit-design.md)                         | [Plano da etapa 1](superpowers/plans/2026-09-28-b2b-audit-stage-1-lead.md)     |
| 28 set | [IA nas leads de frota](superpowers/specs/2026-09-28-b2b-lead-ai-research-and-suggestions-design.md)                |                                                                                |
| 30 set | [Cotações de frota](superpowers/specs/2026-09-30-fleet-quote-process-design.md)                                     |                                                                                |
| 1 out  | [Encomendas à fábrica](superpowers/specs/2026-10-01-fleet-factory-orders-design.md)                                 |                                                                                |
| 1 out  | [Preço da manutenção pela frota](superpowers/specs/2026-10-01-fleet-maintenance-pricing-design.md)                  |                                                                                |
| 5 out  | [Modelo locador e correções do funil](superpowers/specs/2026-10-05-fleet-lessor-model-and-pipeline-fixes-design.md) | [Plano](superpowers/plans/2026-10-05-fleet-lessor-model-and-pipeline-fixes.md) |
| 7 out  | [Assistente Comercial](superpowers/specs/2026-10-07-assistente-comercial-design.md)                                 |                                                                                |
| 7 out  | [Site: modelos, frotas e Sobre nós](superpowers/specs/2026-10-07-site-modelos-frotas-sobre-design.md)               |                                                                                |
| 7 out  | [Business Case (PDF)](business-case/Business-Case-LOBAUTO.pdf)                                                      |                                                                                |
