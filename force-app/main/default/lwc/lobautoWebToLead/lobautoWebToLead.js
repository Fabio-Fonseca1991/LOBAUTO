import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';

// Endereco do Web-to-Lead e identificadores do org. Sao dados de ligacao e nao
// conteudo, por isso ficam aqui em vez de propriedades do Experience Builder.
const WEB_TO_LEAD_URL = 'https://webto.salesforce.com/servlet/servlet.WebToLead?encoding=UTF-8';
const ORG_ID = '00DgK00000VcU2D';
// Lead > tipo de registo "Particular B2C". A Empresa fica vazia de proposito:
// na conversao o Salesforce cria uma Person Account.
const RECORD_TYPE_B2C = '012gK000005lcN8';

// Imagem de fundo por omissao. E um URL externo de proposito: o org e
// Developer Edition e nao tem quota para guardar media.
const DEFAULT_BACKGROUND = 'https://images.unsplash.com/photo-1553440569-bcc63803a83d?auto=format&fit=crop&w=1400&q=80';

// Limites do cursor do orcamento, em euros. Zero significa "prefiro nao
// indicar" e nesse caso nao enviamos valor nenhum para o Lead.
const BUDGET_MAX = 150000;
const BUDGET_STEP = 5000;

// Altura minima da seccao. Abaixo disto o formulario deixa de caber e mais vale
// deixar a pagina deslizar.
const MIN_HEIGHT = 560;

/**
 * Formulario de contacto para particulares (B2C) do site Lobauto.
 *
 * Faz um POST directo para o Web-to-Lead do Salesforce, como um formulario HTML
 * normal: o componente nao chama Apex nem grava nada por si. O JavaScript so
 * trata do que muda enquanto o visitante preenche - o valor do orcamento, a
 * matricula da retoma e a barra de progresso - e de acertar a altura da seccao
 * para o formulario caber num ecra.
 */
export default class LobautoWebToLead extends LightningElement {
    // ---- Conteudo configuravel no Experience Builder ----
    @api eyebrow = 'Lobauto · Particulares';
    @api headline = 'O seu próximo Mercedes começa aqui.';
    @api subheadline = 'Diga-nos o que procura e um consultor trata do resto.';
    @api backgroundImageUrl = '';
    @api returnUrl = '/';
    // 0 = vidro totalmente transparente, 1 = cartao quase opaco.
    @api glassOpacity = 0.36;

    // ---- Estado do formulario ----
    // Orcamento escolhido no cursor. Zero = o visitante nao quis indicar.
    budget = 0;
    // A matricula so aparece depois de ligar o interruptor da retoma.
    hasTradeIn = false;
    // Percentagem de campos obrigatorios ja validos, para a barra de progresso.
    progress = 0;
    // A altura so precisa de ser medida uma vez depois do primeiro desenho.
    hasMeasured = false;
    // Mensagem que chega no endereco (?mensagem=...), vinda da pagina de um
    // modelo ou do simulador. Fica escrita na caixa da mensagem.
    mensagemInicial = '';

    @wire(CurrentPageReference)
    lerEndereco(pagina) {
        this.mensagemInicial = pagina && pagina.state && pagina.state.mensagem ? pagina.state.mensagem : '';
        this.escreverMensagemInicial();
    }

    /**
     * Escreve a mensagem do endereco na caixa, so se o visitante ainda nao
     * escreveu nada. Numa textarea o texto e a propriedade value, que se escreve
     * aqui e nao no template.
     */
    escreverMensagemInicial() {
        const caixa = this.template.querySelector('textarea[name="description"]');
        if (caixa && this.mensagemInicial && !caixa.value) {
            caixa.value = this.mensagemInicial;
        }
    }

    /**
     * Da a seccao a altura que sobra do ecra a partir do sitio onde ela comeca,
     * descontando assim o cabecalho do site. Sem isto a pagina desliza sempre a
     * altura do cabecalho.
     *
     * E uma arrow function guardada numa propriedade, e nao um metodo normal,
     * por duas razoes: o "this" fica sempre a ser o componente, e o
     * addEventListener e o removeEventListener recebem exactamente a mesma
     * funcao, que e o que permite retirar o listener no fim.
     */
    fitToScreen = () => {
        const section = this.template.querySelector('.w2l');
        if (!section) {
            return;
        }
        const distanceFromTop = section.getBoundingClientRect().top + window.scrollY;
        const available = window.innerHeight - distanceFromTop;
        section.style.minHeight = `${Math.max(available, MIN_HEIGHT)}px`;
    };

    connectedCallback() {
        window.addEventListener('resize', this.fitToScreen);
    }

    disconnectedCallback() {
        window.removeEventListener('resize', this.fitToScreen);
    }

    renderedCallback() {
        this.escreverMensagemInicial();
        if (this.hasMeasured) {
            return;
        }
        this.hasMeasured = true;
        this.fitToScreen();
    }

    // ---- Valores fixos que o template precisa de ler ----
    get formAction() {
        return `${WEB_TO_LEAD_URL}&orgId=${ORG_ID}`;
    }

    get orgId() {
        return ORG_ID;
    }

    get recordTypeId() {
        return RECORD_TYPE_B2C;
    }

    /**
     * Endereco para onde o visitante segue depois de enviar. O Web-to-Lead
     * exige um endereco completo (com https:// e dominio); a propriedade guarda
     * normalmente so um caminho do site, como "/" ou "/obrigado", por isso
     * juntamos-lhe o dominio da pagina onde o formulario esta a ser mostrado.
     * Sem isto o visitante fica numa pagina em branco do salesforce.com.
     */
    get returnUrlValue() {
        return new URL(this.returnUrl || '/', window.location.origin).href;
    }

    get budgetMax() {
        return BUDGET_MAX;
    }

    get budgetStep() {
        return BUDGET_STEP;
    }

    /**
     * As aspas e a barra invertida sao removidas do URL para nao poderem fechar
     * o url(...) do CSS e injectar outra regra.
     */
    get backgroundImage() {
        return String(this.backgroundImageUrl || DEFAULT_BACKGROUND).replace(/['"\\]/g, '');
    }

    /**
     * Opacidade do vidro, entre 0 e 1. O Experience Builder devolve numeros
     * como texto, por isso e preciso o Number(); um valor invalido volta ao
     * que esta na propriedade por omissao.
     */
    get glassAmount() {
        const value = Number(this.glassOpacity);
        return Number.isFinite(value) ? Math.min(Math.max(value, 0), 1) : 0.36;
    }

    // A imagem e a transparencia passam para o CSS como custom properties. O
    // topo do cartao fica um pouco mais claro do que a base.
    get hostStyle() {
        return [
            `--w2l-image:url('${this.backgroundImage}')`,
            `--w2l-glass:${this.glassAmount}`,
            `--w2l-glass-top:${(this.glassAmount * 0.8).toFixed(2)}`
        ].join(';');
    }

    // ---- Orcamento ----
    get budgetLabel() {
        if (this.budget === 0) {
            return 'Prefiro não indicar';
        }
        return `${this.budget.toLocaleString('pt-PT')} €`;
    }

    // Vai no campo escondido que segue para o Lead. Vazio nao grava nada.
    get budgetValue() {
        return this.budget === 0 ? '' : String(this.budget);
    }

    handleBudgetInput(event) {
        this.budget = Number(event.target.value);
    }

    // ---- Retoma ----
    handleTradeInToggle(event) {
        this.hasTradeIn = event.target.checked;
    }

    // ---- Barra de progresso ----
    get progressStyle() {
        return `width:${this.progress}%`;
    }

    get progressLabel() {
        if (this.progress === 100) {
            return 'Está pronto a enviar';
        }
        return `${this.progress}% preenchido`;
    }

    // Corre a cada tecla e a cada escolha, porque os eventos "input" e "change"
    // sobem ate ao <form>.
    handleFormChange() {
        const required = Array.from(this.template.querySelectorAll('[required]'));
        const filled = required.filter((field) => field.checkValidity()).length;
        this.progress = Math.round((filled / required.length) * 100);
    }
}
