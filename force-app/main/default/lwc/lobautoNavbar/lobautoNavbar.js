import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin, CurrentPageReference } from 'lightning/navigation';
import { getRecord } from 'lightning/uiRecordApi';
import isGuest from '@salesforce/user/isGuest';
import userId from '@salesforce/user/Id';
import currentLocale from '@salesforce/i18n/locale';
import searchVehicles from '@salesforce/apex/LobautoVehicleCatalogController.searchVehicles';

// Basename fallback since @salesforce/resourceUrl needs a literal import; we build the URL manually.
const RESOURCE_BASE = '/sfsites/c/resource/';

const USER_FIELDS = ['User.Name', 'User.SmallPhotoUrl', 'User.FirstName'];

const SEARCH_DEBOUNCE_MS = 300;
const MIN_SEARCH_LENGTH = 2;

// Readable default for the "Menu Items" property. Author one item per line as
// "Label | url"; indent a line (or prefix it with ">") to make it a sub-item of
// the line above. In Experience Builder, where the text box is single-line, use
// ";" between items instead of new lines - both are accepted.
const DEFAULT_MENU = `Modelos | /veiculos
Frotas | /frota
Sobre nós | /sobre
Contactos | /contactos`;

// Items in the "Bem-vindo {nome}" dropdown (Logout is always added after these).
const DEFAULT_ACCOUNT_MENU = `A minha área | /area-cliente
As minhas propostas | /area-cliente?tab=propostas
Test drives | /area-cliente?tab=test-drives
Favoritos | /area-cliente?tab=favoritos
Definições | /area-cliente?tab=definicoes`;

/**
 * Barra de navegacao do site Lobauto (Experience Cloud / LWR).
 *
 * Vive no Theme Layout, por isso aparece em todas as paginas. Nao le nada do
 * org tirando duas coisas: o nome e a foto do utilizador autenticado (wire
 * getRecord) e as sugestoes da caixa de pesquisa (Apex searchVehicles). Todo o
 * resto - menu, textos, cores, efeitos - vem das propriedades configuradas no
 * Experience Builder.
 *
 * O ficheiro esta dividido em seccoes, pela ordem em que aparecem:
 *   Lifecycle              ligar/desligar os listeners de scroll e de clique fora
 *   Wires                  utilizador autenticado e rota atual
 *   Menu                   transforma o texto da propriedade menuItems numa arvore
 *   Active-link detection  decide que link fica marcado como pagina atual
 *   Branding / style       passa as cores ao CSS como custom properties
 *   Language               seletor de idioma opcional
 *   Scroll effects         encolher a barra e as linhas de velocidade
 *   Navigation helpers     um unico sitio que faz navegacao
 *   Search + autocomplete  caixa de pesquisa com debounce
 *   User menu              dropdown "Bem-vindo {nome}" e login/logout
 *   Mobile drawer          menu lateral em ecra pequeno
 *   Shared                 fechar tudo (clique fora, Escape)
 */
export default class LobautoNavbar extends NavigationMixin(LightningElement) {
    // ---- Design attributes (Experience Builder) ----
    @api menuItems = DEFAULT_MENU;
    @api accountMenuItems = DEFAULT_ACCOUNT_MENU;
    // Nao e lido: o menu vem de `menuItems`. So continua declarado porque o
    // Salesforce recusa remover uma design property que uma instancia publicada
    // do site ainda refira. Sai assim que o site for republicado sem ela.
    @api navigationMenuName;
    @api logoResourceName = '';
    @api logoAltText = 'Lobauto';
    @api brandSubline = 'Mercedes-Benz';
    @api homeUrl = '/';
    // Boolean @api props must default to false (LWC rule); the "on" defaults for
    // admins live in lobautoNavbar.js-meta.xml and apply in Experience Builder.
    @api showSearch = false;
    @api searchPlaceholder = 'Pesquisar modelos Mercedes-Benz...';
    @api searchResultsUrl = '/veiculos';
    @api showLanguageSelector = false;
    @api languageOptions = 'pt_PT,en_US';
    @api ctaLabel = '';
    @api ctaUrl = '';
    @api sticky = false;
    @api shrinkOnScroll = false;
    @api enableShimmer = false;
    @api enableSpeedLines = false;
    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#C8CDD2';
    @api textColorDark = '#F4F6F7';
    @api textColorLight = '#12161A';

    // ---- State ----
    @track activeMenuId = null;
    isGuest = isGuest;
    userName;
    userFirstName;
    userPhoto;
    userMenuOpen = false;
    mobileOpen = false;
    scrolled = false;
    moving = false;

    // Search
    searchTerm = '';
    @track suggestions = [];
    suggestionsOpen = false;
    isSearching = false;

    currentSegment = '';

    _menuRaw;
    _menuTree = [];
    _scrollHandler;
    _speedLineTimer;
    _searchTimer;
    _rafPending = false;

    // ================= Lifecycle =================
    connectedCallback() {
        if (this.sticky || this.shrinkOnScroll || this.enableSpeedLines) {
            this._scrollHandler = () => this.onScroll();
            window.addEventListener('scroll', this._scrollHandler, { passive: true });
        }
        document.addEventListener('click', this._onDocClick);
    }

    disconnectedCallback() {
        if (this._scrollHandler) {
            window.removeEventListener('scroll', this._scrollHandler);
        }
        document.removeEventListener('click', this._onDocClick);
        clearTimeout(this._speedLineTimer);
        clearTimeout(this._searchTimer);
        this.unlockBody();
    }

    _onDocClick = (evt) => {
        // Close dropdowns when clicking outside the component
        const root = this.template.querySelector('.navbar');
        if (root && !evt.composedPath().includes(root)) {
            this.activeMenuId = null;
            this.userMenuOpen = false;
            this.suggestionsOpen = false;
        }
    };

    // ================= Wires =================
    @wire(getRecord, { recordId: '$authUserId', fields: USER_FIELDS })
    wiredUser({ data }) {
        if (data) {
            this.userName = data.fields.Name.value;
            this.userFirstName = data.fields.FirstName.value;
            this.userPhoto = data.fields.SmallPhotoUrl.value;
        }
    }

    get authUserId() {
        return this.isGuest ? undefined : userId;
    }

    // Track the current route so the matching nav link can be highlighted.
    @wire(CurrentPageReference)
    wiredPageRef(ref) {
        let path = (ref && ref.attributes && ref.attributes.url) || '';
        if (!path && typeof window !== 'undefined') {
            path = window.location.pathname;
        }
        this.currentSegment = this.lastSegment(path);
    }

    // ================= Menu =================
    /**
     * Parses the "Menu Items" text into the tree the template renders.
     *
     *   Stand    | /stand
     *   Modelos  | /veiculos
     *     Ligeiros | /veiculos?tipo=ligeiro     <- indented or ">" prefixed = sub-item
     *     Pesados  | /veiculos?tipo=pesado
     *
     * Each line is "Label | url | target". The url is optional (a parent that
     * only groups sub-items needs none). target "blank", or an http(s) url,
     * opens in a new tab.
     */
    get menuTree() {
        if (this._menuRaw !== this.menuItems) {
            this._menuRaw = this.menuItems;
            this._menuTree = this.parseMenu(this.menuItems);
        }
        return this._menuTree;
    }

    parseMenu(text) {
        const roots = [];
        let parent = null;
        let index = 0;

        // New lines separate items and their leading spaces mean "sub-item".
        // ";" also separates items, but the piece after it is not a sub-item
        // unless it explicitly starts with ">".
        const lines = String(text || '')
            .split('\n')
            .flatMap((row) => row.split(';').map((piece, i) => (i === 0 ? piece : piece.replace(/^\s+/, ''))));

        for (const segment of lines) {
            const isSub = /^\s/.test(segment) || segment.trim().startsWith('>');
            const line = segment.trim().replace(/^>\s*/, '');
            if (!line) {
                continue;
            }

            const [label, url = '', target = ''] = line.split('|').map((part) => part.trim());
            if (!label) {
                continue;
            }
            const newTab = /^_?blank$/i.test(target) || /^https?:\/\//i.test(url);

            if (isSub && parent) {
                parent.children.push({
                    key: `nav-${parent.id}-${parent.children.length}`,
                    id: `${parent.id}.${parent.children.length}`,
                    label,
                    target: url || '#',
                    newTab
                });
            } else {
                parent = {
                    key: `nav-${index}`,
                    id: `nav-${index}`,
                    label,
                    target: url || '#',
                    newTab,
                    children: []
                };
                roots.push(parent);
                index += 1;
            }
        }

        return roots.map((node) => ({
            ...node,
            hasChildren: node.children.length > 0,
            columns: node.children.length ? this.toColumns(node.children, 4) : []
        }));
    }

    // Flat list parser for the account dropdown (same "Label | url" syntax).
    get accountItems() {
        return String(this.accountMenuItems || '')
            .split('\n')
            .flatMap((row) => row.split(';'))
            .map((seg) => seg.trim().replace(/^>\s*/, ''))
            .filter(Boolean)
            .map((line, i) => {
                const [label, url = ''] = line.split('|').map((p) => p.trim());
                return { key: `acc-${i}`, label, target: url || '#' };
            })
            .filter((it) => it.label);
    }

    toColumns(items, maxCols) {
        const cols = Math.min(maxCols, Math.max(1, Math.ceil(items.length / 4)));
        const buckets = Array.from({ length: cols }, () => []);
        items.forEach((it, i) => buckets[i % cols].push(it));
        return buckets.map((b, i) => ({ key: `col-${i}`, items: b }));
    }

    get topLevelItems() {
        return this.menuTree.map((node) => {
            const active = this.isActive(node.target) || node.children.some((c) => this.isActive(c.target));
            return {
                ...node,
                cssClass: `navbar__item${node.hasChildren ? ' navbar__item--parent' : ''}${
                    node.id === this.activeMenuId ? ' is-open' : ''
                }${active ? ' is-active' : ''}`,
                ariaExpanded: node.id === this.activeMenuId ? 'true' : 'false',
                ariaCurrent: active ? 'page' : null
            };
        });
    }

    get activePanel() {
        return this.menuTree.find((n) => n.id === this.activeMenuId && n.hasChildren) || null;
    }

    // ================= Active-link detection =================
    lastSegment(path) {
        const parts = String(path || '')
            .split('?')[0]
            .split('#')[0]
            .toLowerCase()
            .split('/')
            .filter(Boolean);
        const last = parts[parts.length - 1];
        // "s" / "vforcesite" style prefixes are not real pages.
        return !last || last === 's' ? '' : last;
    }

    isActive(url) {
        const seg = this.lastSegment(url);
        if (seg === '') {
            return this.currentSegment === '';
        }
        return this.currentSegment === seg;
    }

    // ================= Branding / style =================
    get navStyle() {
        return [
            `--nav-from:${this.gradientFrom}`,
            `--nav-to:${this.gradientTo}`,
            `--nav-accent:${this.accentColor}`,
            `--nav-text-dark:${this.textColorDark}`,
            `--nav-text-light:${this.textColorLight}`
        ].join(';');
    }

    get navClass() {
        return [
            'navbar',
            this.sticky ? 'navbar--sticky' : '',
            this.scrolled ? 'is-scrolled' : '',
            this.moving ? 'is-moving' : '',
            this.shrinkOnScroll ? 'navbar--shrinkable' : '',
            this.enableShimmer ? 'navbar--shimmer' : '',
            this.mobileOpen ? 'is-mobile-open' : ''
        ]
            .filter(Boolean)
            .join(' ');
    }

    get drawerClass() {
        return `navbar__drawer${this.mobileOpen ? ' is-open' : ''}`;
    }

    get logoUrl() {
        return this.logoResourceName ? `${RESOURCE_BASE}${this.logoResourceName}` : null;
    }

    get useBuiltInMark() {
        return !this.logoResourceName;
    }

    get hasCta() {
        return this.ctaLabel && this.ctaUrl;
    }

    get hasUserName() {
        return !!(this.userFirstName || this.userName);
    }

    // O wire do utilizador e assincrono: ate o nome chegar mostramos um
    // rotulo neutro, para nunca aparecer "Bem-vindo" sem nome.
    get welcomeLabel() {
        return this.hasUserName ? `Bem-vindo ${this.userDisplayName}` : 'A minha conta';
    }

    get userDisplayName() {
        return this.userFirstName || this.userName || '';
    }

    get userMenuClass() {
        return `navbar__welcome${this.userMenuOpen ? ' is-open' : ''}`;
    }

    get userInitial() {
        return (this.userDisplayName || 'C').charAt(0).toUpperCase();
    }

    // ================= Language =================
    get languages() {
        const codes = (this.languageOptions || '')
            .split(',')
            .map((c) => c.trim())
            .filter(Boolean);
        const names = {
            pt_PT: 'PT',
            pt_BR: 'PT-BR',
            en_US: 'EN',
            es_ES: 'ES',
            fr_FR: 'FR',
            de_DE: 'DE'
        };
        return codes.map((code) => ({
            code,
            short: names[code] || code.split('_')[0].toUpperCase(),
            isActive: code === currentLocale,
            cssClass: `navbar__lang-option${code === currentLocale ? ' is-active' : ''}`
        }));
    }

    handleLanguageChange(evt) {
        const code = evt.currentTarget.dataset.code;
        if (!code || code === currentLocale) {
            return;
        }
        const url = new URL(window.location.href);
        url.searchParams.set('language', code);
        window.location.assign(url.toString());
    }

    // ================= Scroll effects =================
    onScroll() {
        if (this._rafPending) {
            return;
        }
        this._rafPending = true;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        window.requestAnimationFrame(() => {
            this._rafPending = false;
            const isScrolled = window.scrollY > 8;
            if (isScrolled !== this.scrolled) {
                this.scrolled = isScrolled;
            }
            if (this.enableSpeedLines) {
                this.flashSpeedLines();
            }
        });
    }

    flashSpeedLines() {
        if (this.prefersReducedMotion) {
            return;
        }
        this.moving = true;
        clearTimeout(this._speedLineTimer);
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._speedLineTimer = setTimeout(() => {
            this.moving = false;
        }, 600);
    }

    get prefersReducedMotion() {
        return window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    }

    // ================= Navigation helpers =================
    navigateToUrl(url, newTab) {
        if (!url || url === '#') {
            return;
        }
        if (newTab) {
            window.open(url, '_blank', 'noopener');
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url }
        });
    }

    handleBrandClick(evt) {
        evt.preventDefault();
        this.closeAll();
        this.navigateToUrl(this.homeUrl, false);
    }

    handleTopItemClick(evt) {
        const id = evt.currentTarget.dataset.id;
        const node = this.menuTree.find((n) => n.id === id);
        if (!node) {
            return;
        }
        evt.preventDefault();
        if (node.hasChildren) {
            this.activeMenuId = this.activeMenuId === id ? null : id;
        } else {
            this.closeAll();
            this.navigateToUrl(node.target, node.newTab);
        }
    }

    handleTopItemHover(evt) {
        if (this.isTouch) {
            return;
        }
        const id = evt.currentTarget.dataset.id;
        const node = this.menuTree.find((n) => n.id === id);
        this.activeMenuId = node && node.hasChildren ? id : null;
    }

    handlePanelLeave() {
        if (!this.isTouch) {
            this.activeMenuId = null;
        }
    }

    handleChildClick(evt) {
        evt.preventDefault();
        const { url, newtab } = evt.currentTarget.dataset;
        this.closeAll();
        this.navigateToUrl(url, newtab === 'true');
    }

    get isTouch() {
        return window.matchMedia && window.matchMedia('(hover: none)').matches;
    }

    // ================= Search + autocomplete =================
    handleSearchInput(evt) {
        this.searchTerm = evt.target.value;
        this.scheduleSearch(this.searchTerm);
    }

    scheduleSearch(rawTerm) {
        clearTimeout(this._searchTimer);
        const term = (rawTerm || '').trim();

        if (term.length < MIN_SEARCH_LENGTH) {
            this.suggestions = [];
            this.suggestionsOpen = false;
            this.isSearching = false;
            return;
        }

        this.isSearching = true;
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        this._searchTimer = setTimeout(() => this.runSearch(term), SEARCH_DEBOUNCE_MS);
    }

    async runSearch(term) {
        try {
            const results = await searchVehicles({ term });
            if (term !== this.searchTerm.trim()) {
                return; // a newer keystroke already superseded this call
            }
            this.suggestions = (results || []).map((r) => ({
                id: r.id,
                label: r.label,
                sublabel: r.sublabel
            }));
            this.suggestionsOpen = true;
        } catch {
            this.suggestions = [];
            this.suggestionsOpen = false;
        } finally {
            this.isSearching = false;
        }
    }

    get hasNoSuggestions() {
        return this.suggestionsOpen && !this.isSearching && this.suggestions.length === 0;
    }

    handleSearchKeydown(evt) {
        if (evt.key === 'Enter') {
            this.submitSearch();
        } else if (evt.key === 'Escape') {
            this.suggestionsOpen = false;
        }
    }

    // The field lives in a <form>, so stop the browser from doing a real submit.
    handleSearchSubmit(evt) {
        evt.preventDefault();
        this.submitSearch();
    }

    handleSearchFocus() {
        if (this.suggestions.length > 0) {
            this.suggestionsOpen = true;
        }
    }

    handleSearchBlur() {
        // Delay so a mousedown on a suggestion registers before the panel closes.
        // eslint-disable-next-line @lwc/lwc/no-async-operation
        setTimeout(() => {
            this.suggestionsOpen = false;
        }, 150);
    }

    handleSuggestionClick(evt) {
        const label = evt.currentTarget.dataset.label;
        this.suggestionsOpen = false;
        this.closeAll();
        this.goToResults(label || this.searchTerm);
    }

    submitSearch() {
        const term = (this.searchTerm || '').trim();
        if (!term) {
            return;
        }
        this.suggestionsOpen = false;
        this.closeAll();
        this.goToResults(term);
    }

    goToResults(term) {
        const base = this.searchResultsUrl || '/veiculos';
        this.navigateToUrl(`${base}?q=${encodeURIComponent(term)}`, false);
    }

    // ================= User menu =================
    toggleUserMenu(evt) {
        evt.stopPropagation();
        this.userMenuOpen = !this.userMenuOpen;
        this.activeMenuId = null;
    }

    handleAccountItemClick(evt) {
        evt.preventDefault();
        const url = evt.currentTarget.dataset.url;
        this.closeAll();
        this.navigateToUrl(url, false);
    }

    handleLogin() {
        this[NavigationMixin.Navigate]({
            type: 'comm__loginPage',
            attributes: { actionName: 'login' }
        });
    }

    handleRegister() {
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: '/register' }
        });
    }

    handleLogout() {
        this[NavigationMixin.Navigate]({
            type: 'comm__loginPage',
            attributes: { actionName: 'logout' }
        });
    }

    // ================= Mobile drawer =================
    toggleMobile() {
        this.mobileOpen = !this.mobileOpen;
        if (this.mobileOpen) {
            this.lockBody();
        } else {
            this.unlockBody();
            this.activeMenuId = null;
        }
    }

    handleMobileItemClick(evt) {
        const id = evt.currentTarget.dataset.id;
        const node = this.menuTree.find((n) => n.id === id);
        if (!node) {
            return;
        }
        if (node.hasChildren) {
            this.activeMenuId = this.activeMenuId === id ? null : id;
        } else {
            this.toggleMobile();
            this.navigateToUrl(node.target, node.newTab);
        }
    }

    lockBody() {
        document.body.style.overflow = 'hidden';
    }

    unlockBody() {
        document.body.style.overflow = '';
    }

    // ================= Shared =================
    // Um unico sitio a fechar tudo, para os handlers nao terem de saber que
    // dropdowns existem.
    closeAll() {
        this.activeMenuId = null;
        this.userMenuOpen = false;
        this.suggestionsOpen = false;
        if (this.mobileOpen) {
            this.mobileOpen = false;
            this.unlockBody();
        }
    }

    handleKeydown(evt) {
        if (evt.key === 'Escape') {
            this.closeAll();
        }
    }
}
