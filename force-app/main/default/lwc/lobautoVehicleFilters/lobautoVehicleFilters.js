import { LightningElement, api } from 'lwc';

const CHECKBOX_GROUPS = [
    { key: 'modelo', title: 'Série / Modelo' },
    { key: 'segmento', title: 'Segmento' },
    { key: 'combustivel', title: 'Combustível' },
    { key: 'transmissao', title: 'Transmissão' },
    { key: 'tracao', title: 'Tração' },
    { key: 'ano', title: 'Ano do modelo' }
];

const EMPTY = () => ({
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

/**
 * Presentational sidebar filter for the Lobauto vehicle catalogue. Holds no data
 * of its own: the parent passes the available facet `options` plus the current
 * `value`, and every change is emitted back as a complete `filterchange` state.
 */
export default class LobautoVehicleFilters extends LightningElement {
    @api options = {};
    @api resultCount = 0;

    _value = EMPTY();

    @api
    get value() {
        return this._value;
    }
    set value(v) {
        this._value = { ...EMPTY(), ...(v || {}) };
    }

    get groups() {
        return CHECKBOX_GROUPS.filter((g) => (this.options[g.key] || []).length > 0).map((g) => {
            const selected = this._value[g.key] || [];
            return {
                ...g,
                items: (this.options[g.key] || []).map((opt) => ({
                    key: `${g.key}-${opt}`,
                    label: opt,
                    value: opt,
                    field: g.key,
                    checked: selected.indexOf(opt) !== -1
                }))
            };
        });
    }

    get pricePlaceholderMin() {
        return this.options.priceMin != null ? this.formatInt(this.options.priceMin) : 'Min';
    }
    get pricePlaceholderMax() {
        return this.options.priceMax != null ? this.formatInt(this.options.priceMax) : 'Max';
    }
    get powerPlaceholderMin() {
        return this.options.powerMin != null ? String(this.options.powerMin) : 'Min';
    }
    get powerPlaceholderMax() {
        return this.options.powerMax != null ? String(this.options.powerMax) : 'Max';
    }

    get hasActiveFilters() {
        const v = this._value;
        return (
            CHECKBOX_GROUPS.some((g) => (v[g.key] || []).length > 0) ||
            v.priceMin != null ||
            v.priceMax != null ||
            v.powerMin != null ||
            v.powerMax != null
        );
    }

    get resultLabel() {
        return this.resultCount === 1 ? '1 veículo' : `${this.resultCount} veículos`;
    }

    formatInt(n) {
        return Math.round(n).toLocaleString('pt-PT');
    }

    handleCheckbox(evt) {
        const { field, value } = evt.target.dataset;
        const current = new Set(this._value[field] || []);
        if (evt.target.checked) {
            current.add(value);
        } else {
            current.delete(value);
        }
        this.emit({ ...this._value, [field]: Array.from(current) });
    }

    handleNumber(evt) {
        const key = evt.target.dataset.key;
        const raw = evt.target.value;
        const parsed = raw === '' || raw == null ? null : Number(raw);
        this.emit({ ...this._value, [key]: Number.isNaN(parsed) ? null : parsed });
    }

    handleClear() {
        this.emit(EMPTY());
    }

    emit(next) {
        this._value = next;
        this.dispatchEvent(new CustomEvent('filterchange', { detail: next }));
    }
}
