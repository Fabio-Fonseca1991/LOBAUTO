import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import fleetBackdrop from '@salesforce/resourceUrl/LobautoFleetBackdrop';

// Uma mudanca de linha ou um ";" separam itens em todas as listas do rodape.
const SEPARATOR = /[\n;]/;

/**
 * Le uma lista de links escrita com um link por linha:
 *
 *   Sobre nos | /sobre
 *   Stands    | /stands
 *
 * Tudo antes do "|" e o texto, tudo depois e o destino. Um destino que comece
 * por http abre em separador novo. Linhas vazias sao ignoradas.
 *
 * O ";" tambem separa links, porque a caixa de texto do Experience Builder e de
 * uma linha so e nao deixa escrever mudancas de linha.
 */
function parseLinks(text, keyPrefix) {
    return String(text || '')
        .split(SEPARATOR)
        .map((line) => line.trim())
        .filter((line) => line.length > 0)
        .map((line, index) => {
            const [label, url = ''] = line.split('|').map((part) => part.trim());
            return {
                key: `${keyPrefix}-${index}`,
                label,
                url: url || '#',
                external: /^https?:\/\//i.test(url)
            };
        })
        .filter((link) => link.label);
}

/**
 * Rodape do site Lobauto (Experience Cloud / LWR).
 *
 * O fundo e uma fotografia da gama Mercedes-Benz ao entardecer, coberta por um
 * filtro escuro. Sao duas camadas separadas no template - .footer__backdrop tem
 * a imagem, .footer__scrim o filtro - para a forca do filtro se poder regular
 * (darkenAmount) sem mexer na imagem.
 *
 * Por cima do fundo ficam duas partes: o corpo, com a marca, tres colunas de
 * links e os contactos; e a barra legal, com copyright, links obrigatorios e
 * redes sociais.
 *
 * Nao le dados do org: o conteudo todo vem das propriedades configuradas no
 * Experience Builder.
 */
export default class LobautoFooter extends NavigationMixin(LightningElement) {
    // ---- Marca ----
    @api brandName = 'Lobauto';
    @api brandSubline = 'Mercedes-Benz';
    @api tagline = 'Concessionário e parceiro de gestão de frotas Mercedes-Benz. Da compra ao último quilómetro.';

    // ---- Colunas de links ----
    @api column1Title = 'Empresa';
    @api column1Links = `Sobre nós | /sobre
Stands | /stand
Soluções de frota | /frotas
Trabalhar connosco | /carreiras
Notícias | /noticias`;

    @api column2Title = 'Veículos';
    @api column2Links = `Modelos novos | /veiculos
Usados certificados | /veiculos?tipo=usado
Comerciais ligeiros | /veiculos?tipo=comercial
Pesados | /veiculos?tipo=pesado
Marcar test drive | /contacto`;

    @api column3Title = 'Serviços';
    @api column3Links = `Manutenção e reparação | /servicos
Peças e acessórios | /pecas
Financiamento | /financiamento
Seguros | /seguros
Assistência em viagem | /assistencia`;

    // ---- Contactos ----
    @api contactTitle = 'Contactos';
    @api addressLines = `Lobauto, S.A.
Estrada Nacional 10, km 32
2695-066 Bobadela`;
    @api phone = '+351 210 000 000';
    @api email = 'geral@lobauto.pt';
    @api hours = 'Seg-Sex 9h-19h · Sáb 9h-13h';

    // ---- Barra legal ----
    @api legalLinks = `Política de Privacidade | /privacidade
Termos e Condições | /termos
Política de Cookies | /cookies
Livro de Reclamações | https://www.livroreclamacoes.pt/inicio
Resolução de Litígios | https://www.livroreclamacoes.pt/inicio`;
    @api legalNote = 'NIPC 500 000 000 · Capital social 1.000.000 €';

    @api socialLinks = `LinkedIn | https://www.linkedin.com/
Instagram | https://www.instagram.com/
Facebook | https://www.facebook.com/
YouTube | https://www.youtube.com/`;

    // ---- Marca visual ----
    // A imagem de fundo e a gama Mercedes-Benz ao entardecer. Vem do recurso
    // estatico LobautoFleetBackdrop; pondo um URL em backgroundImageUrl, esse
    // ganha - e assim que se troca a imagem sem mexer no org.
    @api backgroundImageUrl = '';
    // Quanto o filtro escurece a imagem, de 0 (imagem crua) a 1 (filtro todo).
    // Abaixo de ~0.8 o texto do rodape comeca a perder contraste.
    @api darkenAmount = 1;
    @api surfaceBottom = '#14181B';
    @api accentColor = '#00ADEF';

    /**
     * As aspas e a barra invertida sao removidas do URL para nao poderem fechar
     * o url(...) do CSS e injectar outra regra.
     */
    get backgroundImage() {
        return String(this.backgroundImageUrl || fleetBackdrop).replace(/['"\\]/g, '');
    }

    // O Experience Builder devolve numeros como texto, por isso e preciso o
    // Number(); um valor invalido volta ao filtro completo.
    get darkenOpacity() {
        const value = Number(this.darkenAmount);
        return Number.isFinite(value) ? Math.min(Math.max(value, 0), 1) : 1;
    }

    get footerStyle() {
        return [
            `--ft-image:url('${this.backgroundImage}')`,
            `--ft-darken:${this.darkenOpacity}`,
            `--ft-bottom:${this.surfaceBottom}`,
            `--ft-accent:${this.accentColor}`
        ].join(';');
    }

    // As tres colunas num unico array, para o template fazer um for:each so.
    // Uma coluna sem titulo nem links nao aparece.
    get columns() {
        return [
            { key: 'col-1', title: this.column1Title, links: parseLinks(this.column1Links, 'c1') },
            { key: 'col-2', title: this.column2Title, links: parseLinks(this.column2Links, 'c2') },
            { key: 'col-3', title: this.column3Title, links: parseLinks(this.column3Links, 'c3') }
        ].filter((column) => column.title || column.links.length > 0);
    }

    get addressBlock() {
        return String(this.addressLines || '')
            .split(SEPARATOR)
            .map((line) => line.trim())
            .filter((line) => line.length > 0)
            .map((line, index) => ({ key: `addr-${index}`, line }));
    }

    get legal() {
        return parseLinks(this.legalLinks, 'legal');
    }

    get social() {
        return parseLinks(this.socialLinks, 'social');
    }

    get phoneHref() {
        // tel: nao aceita espacos nem pontuacao.
        return `tel:${String(this.phone || '').replace(/[^+\d]/g, '')}`;
    }

    get emailHref() {
        return `mailto:${this.email}`;
    }

    get copyright() {
        return `© ${new Date().getFullYear()} ${this.brandName}. Todos os direitos reservados.`;
    }

    /**
     * Um unico sitio a navegar, tal como no lobautoNavbar: os links internos
     * usam o router do site (sem recarregar a pagina) e os externos abrem em
     * separador novo.
     */
    handleLink(evt) {
        const { url, external } = evt.currentTarget.dataset;
        if (!url || url === '#') {
            return;
        }
        evt.preventDefault();
        if (external === 'true') {
            window.open(url, '_blank', 'noopener');
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url }
        });
    }

    // ================= Propriedades obsoletas =================
    // Ficaram da versao com a silhueta desenhada a mao, que a imagem de fundo
    // substituiu. Nao sao lidas. Continuam declaradas apenas porque o Salesforce
    // recusa remover uma design property que uma instancia publicada do site
    // ainda refira - o deploy falha com "You can't remove the property tag(s)".
    // Para as apagar: republicar o site e depois remove-las daqui e do
    // js-meta.xml.
    @api surfaceTop;
    @api fleetColor;
}
