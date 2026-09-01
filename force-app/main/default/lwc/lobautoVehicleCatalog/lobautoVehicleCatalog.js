import { LightningElement, api, wire, track } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getVehicles from '@salesforce/apex/LobautoVehicleCatalogController.getVehicles';

const TEXT_FACETS = ['modelo', 'segmento', 'combustivel', 'transmissao', 'tracao'];

const EMPTY_FILTERS = () => ({
    modelo: [],
    segmento: [],
    combustivel: [],
    transmissao: [],
    tracao: [],
    ano: [],
    priceMin: null,
    priceMax: null,
    powerMin: null,
    powerMax: null
});

const SORT_OPTIONS = [
    { value: 'name', label: 'Nome (A–Z)' },
    { value: 'price-asc', label: 'Preço (mais baixo)' },
    { value: 'price-desc', label: 'Preço (mais alto)' },
    { value: 'power-desc', label: 'Potência (mais alta)' },
    { value: 'year-desc', label: 'Ano (mais recente)' }
];

/**
 * Mercedes-branded vehicle catalogue grid for the Lobauto Experience Cloud (LWR)
 * site. Loads active Product2 vehicles once via a cached Apex call and does all
 * faceting, filtering, sorting and paging client-side. Vehicle photos are always
 * external URLs (see LobautoVehicleCatalogController) so nothing is stored in the
 * org; missing images degrade to a generated SVG silhouette in lobautoVehicleCard.
 */
export default class LobautoVehicleCatalog extends LightningElement {
    // ---- Design attributes (Experience Builder) ----
    @api heading = 'Os nossos veículos';
    // 'all' | 'b2c' (passenger cars) | 'fleet' (cars + vans + trucks) | an exact
    // Product2 RecordType DeveloperName. Maintenance materials are always excluded.
    @api audience = 'all';
    @api columnsDesktop = 3;
    @api pageSize = 9;
    // Boolean @api props must default to false; the "on" defaults live in the
    // js-meta.xml and apply in Experience Builder.
    @api showFilters = false;
    @api detailNavigation = false;
    @api defaultSort = 'name';
    @api ctaLabel = 'Pedir proposta';
    @api ctaUrlPattern = '';
    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#00ADEF';
    @api textColorDark = '#F4F6F7';
    @api textColorLight = '#12161A';

    // ---- State ----
    @track vehicles = [];
    @track filters = EMPTY_FILTERS();
    loadError = false;
    loading = true;
    sortBy = 'name';
    visibleCount = 9;
    drawerOpen = false;
    urlQuery = '';
    queryCleared = false;

    connectedCallback() {
        this.sortBy = this.defaultSort || 'name';
        this.visibleCount = this.effectivePageSize;
    }

    // Free-text search coming from the navbar (/veiculos?q=...).
    @wire(CurrentPageReference)
    wiredPageRef(ref) {
        const q = (ref && ref.state && ref.state.q) || '';
        if (q !== this.urlQuery) {
            this.urlQuery = q;
            this.queryCleared = false;
            this.visibleCount = this.effectivePageSize;
        }
    }

    get activeQuery() {
        return this.queryCleared ? '' : (this.urlQuery || '').trim();
    }

    get hasActiveQuery() {
        return this.activeQuery.length > 0;
    }

    clearQuery() {
        this.queryCleared = true;
        this.visibleCount = this.effectivePageSize;
    }

    @wire(getVehicles, { filter: '$audience' })
    wiredVehicles({ data, error }) {
        if (data) {
            this.vehicles = data;
            this.loadError = false;
            this.loading = false;
            this.visibleCount = this.effectivePageSize;
        } else if (error) {
            console.error('lobautoVehicleCatalog: could not load vehicles', error);
            this.vehicles = [];
            this.loadError = true;
            this.loading = false;
        }
    }

    // ================= Config helpers =================
    get effectivePageSize() {
        const n = Number(this.pageSize);
        return n > 0 ? n : 9;
    }

    get effectiveColumns() {
        const n = Number(this.columnsDesktop);
        return n >= 1 && n <= 6 ? n : 3;
    }

    get hostStyle() {
        return [
            `--vc-from:${this.gradientFrom}`,
            `--vc-to:${this.gradientTo}`,
            `--vc-accent:${this.accentColor}`,
            `--vc-text-dark:${this.textColorDark}`,
            `--vc-text-light:${this.textColorLight}`,
            `--vc-columns:${this.effectiveColumns}`
        ].join(';');
    }

    get sortOptions() {
        return SORT_OPTIONS.map((o) => ({
            ...o,
            selected: o.value === this.sortBy
        }));
    }

    // ================= Facets =================
    get facetOptions() {
        const opts = {
            modelo: [],
            segmento: [],
            combustivel: [],
            transmissao: [],
            tracao: [],
            ano: []
        };
        const sets = {
            modelo: new Set(),
            segmento: new Set(),
            combustivel: new Set(),
            transmissao: new Set(),
            tracao: new Set(),
            ano: new Set()
        };
        let priceMin = null;
        let priceMax = null;
        let powerMin = null;
        let powerMax = null;

        this.vehicles.forEach((v) => {
            TEXT_FACETS.forEach((f) => {
                if (v[f]) {
                    sets[f].add(v[f]);
                }
            });
            if (v.anoModelo != null) {
                sets.ano.add(String(v.anoModelo));
            }
            if (v.precoPvp != null) {
                priceMin = priceMin == null ? v.precoPvp : Math.min(priceMin, v.precoPvp);
                priceMax = priceMax == null ? v.precoPvp : Math.max(priceMax, v.precoPvp);
            }
            if (v.potenciaCv != null) {
                powerMin = powerMin == null ? v.potenciaCv : Math.min(powerMin, v.potenciaCv);
                powerMax = powerMax == null ? v.potenciaCv : Math.max(powerMax, v.potenciaCv);
            }
        });

        TEXT_FACETS.forEach((f) => {
            opts[f] = Array.from(sets[f]).sort((a, b) => a.localeCompare(b, 'pt'));
        });
        opts.ano = Array.from(sets.ano).sort((a, b) => Number(b) - Number(a));
        opts.priceMin = priceMin;
        opts.priceMax = priceMax;
        opts.powerMin = powerMin;
        opts.powerMax = powerMax;
        return opts;
    }

    // ================= Filtering + sorting =================
    get filteredVehicles() {
        const f = this.filters;
        const q = this.activeQuery.toLowerCase();
        return this.vehicles.filter((v) => {
            if (q) {
                const haystack = `${v.name || ''} ${v.modelo || ''} ${v.segmento || ''}`.toLowerCase();
                if (haystack.indexOf(q) === -1) return false;
            }
            if (!this.matchesList(f.modelo, v.modelo)) return false;
            if (!this.matchesList(f.segmento, v.segmento)) return false;
            if (!this.matchesList(f.combustivel, v.combustivel)) return false;
            if (!this.matchesList(f.transmissao, v.transmissao)) return false;
            if (!this.matchesList(f.tracao, v.tracao)) return false;
            if (f.ano && f.ano.length && f.ano.indexOf(String(v.anoModelo)) === -1) return false;
            if (!this.inRange(v.precoPvp, f.priceMin, f.priceMax)) return false;
            if (!this.inRange(v.potenciaCv, f.powerMin, f.powerMax)) return false;
            return true;
        });
    }

    matchesList(selected, fieldValue) {
        if (!selected || selected.length === 0) {
            return true;
        }
        return selected.indexOf(fieldValue) !== -1;
    }

    inRange(value, min, max) {
        if (min != null) {
            if (value == null || value < min) return false;
        }
        if (max != null) {
            if (value == null || value > max) return false;
        }
        return true;
    }

    get sortedVehicles() {
        const rows = [...this.filteredVehicles];
        const num = (n) => (n == null ? Number.NEGATIVE_INFINITY : n);
        switch (this.sortBy) {
            case 'price-asc':
                return rows.sort(
                    (a, b) =>
                        (a.precoPvp == null ? Number.POSITIVE_INFINITY : a.precoPvp) -
                        (b.precoPvp == null ? Number.POSITIVE_INFINITY : b.precoPvp)
                );
            case 'price-desc':
                return rows.sort((a, b) => num(b.precoPvp) - num(a.precoPvp));
            case 'power-desc':
                return rows.sort((a, b) => num(b.potenciaCv) - num(a.potenciaCv));
            case 'year-desc':
                return rows.sort((a, b) => num(b.anoModelo) - num(a.anoModelo));
            default:
                return rows.sort((a, b) => (a.name || '').localeCompare(b.name || '', 'pt'));
        }
    }

    get visibleVehicles() {
        return this.sortedVehicles.slice(0, this.visibleCount);
    }

    get resultCount() {
        return this.filteredVehicles.length;
    }

    get resultLabel() {
        return this.resultCount === 1 ? '1 veículo' : `${this.resultCount} veículos`;
    }

    get hasMore() {
        return this.visibleCount < this.resultCount;
    }

    get isEmpty() {
        return !this.loading && !this.loadError && this.resultCount === 0;
    }

    get showSidebar() {
        return this.showFilters;
    }

    get layoutClass() {
        return this.showSidebar ? 'catalog__layout catalog__layout--with-filters' : 'catalog__layout';
    }

    get drawerClass() {
        return `catalog__drawer${this.drawerOpen ? ' is-open' : ''}`;
    }

    get filterToggleLabel() {
        return `Filtros (${this.resultLabel})`;
    }

    // ================= Handlers =================
    handleFilterChange(evt) {
        this.filters = evt.detail;
        this.visibleCount = this.effectivePageSize;
    }

    handleSort(evt) {
        this.sortBy = evt.target.value;
        this.visibleCount = this.effectivePageSize;
    }

    handleLoadMore() {
        this.visibleCount += this.effectivePageSize;
    }

    toggleDrawer() {
        this.drawerOpen = !this.drawerOpen;
    }

    closeDrawer() {
        this.drawerOpen = false;
    }
}
