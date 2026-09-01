import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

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
 * Tem tres partes, de cima para baixo:
 *   1. o corpo - marca, tres colunas de links e o bloco de contactos;
 *   2. a silhueta da frota - uma faixa SVG que atravessa a largura toda;
 *   3. a barra legal - copyright, links obrigatorios e redes sociais.
 *
 * Nao le nada do org: todo o conteudo vem das propriedades configuradas no
 * Experience Builder. A silhueta e SVG inline, por isso nao gasta a quota de
 * ficheiros do org nem faz pedidos extra.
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
    // Cinzento metalico escuro: o topo e mais claro que a base, o que da a
    // leitura de chapa metalica sob luz vinda de cima.
    @api surfaceTop = '#262B30';
    @api surfaceBottom = '#171B1F';
    @api fleetColor = '#464F57';
    @api accentColor = '#00ADEF';

    get footerStyle() {
        return [
            `--ft-top:${this.surfaceTop}`,
            `--ft-bottom:${this.surfaceBottom}`,
            `--ft-fleet:${this.fleetColor}`,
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
}
