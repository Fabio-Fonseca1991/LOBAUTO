import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

// Precos sempre a portuguesa (52 000 €), seja qual for a lingua do visitante.
const EUROS = new Intl.NumberFormat('pt-PT', { style: 'currency', currency: 'EUR', maximumFractionDigits: 0 });

/**
 * A single vehicle tile for the Lobauto catalogue grid.
 *
 * Images are always external links (Product2.ImagemURL__c / DisplayUrl) so the
 * Developer Edition file-storage quota is never touched. When the link is absent
 * or fails to load we fall back to an inline SVG silhouette keyed off the record
 * type (car / van / truck) and tinted by fuel type.
 */
export default class LobautoVehicleCard extends NavigationMixin(LightningElement) {
    @api ctaLabel = '';
    @api ctaUrl = '';
    @api detailNavigation = false;
    @api accentColor = '#00ADEF';

    _vehicle = {};
    imageFailed = false;

    @api
    get vehicle() {
        return this._vehicle;
    }
    set vehicle(value) {
        this._vehicle = value || {};
        this.imageFailed = false;
    }

    get accentStyle() {
        return `--vc-accent:${this.accentColor}`;
    }

    // ---------- image / placeholder ----------
    get showImage() {
        return !!this._vehicle.imageUrl && !this.imageFailed;
    }

    get isCar() {
        return (this._vehicle.vehicleType || 'car') === 'car';
    }
    get isVan() {
        return this._vehicle.vehicleType === 'van';
    }
    get isTruck() {
        return this._vehicle.vehicleType === 'truck';
    }

    handleImgError() {
        this.imageFailed = true;
    }

    get mediaClass() {
        const fuel = (this._vehicle.combustivel || '').toLowerCase();
        let tone = 'is-fuel';
        if (fuel.indexOf('elétrico') === 0 || fuel.indexOf('eletrico') === 0) {
            tone = 'is-electric';
        } else if (fuel.indexOf('híbrido') === 0 || fuel.indexOf('hibrido') === 0) {
            tone = 'is-hybrid';
        }
        return `card__media ${tone}`;
    }

    // ---------- text ----------
    get title() {
        const modelo = this._vehicle.modelo;
        const name = this._vehicle.name;
        if (modelo && name && name.indexOf(modelo) === -1) {
            return `${modelo} · ${name}`;
        }
        return name || modelo || 'Veículo';
    }

    get hasPrice() {
        return this._vehicle.precoPvp != null;
    }

    get precoTexto() {
        return EUROS.format(this._vehicle.precoPvp);
    }

    get specs() {
        const v = this._vehicle;
        const items = [];
        if (v.potenciaCv != null) {
            items.push({ key: 'cv', label: `${v.potenciaCv} cv` });
        }
        if (v.combustivel) {
            items.push({ key: 'fuel', label: v.combustivel });
        }
        if (v.transmissao) {
            items.push({ key: 'gearbox', label: v.transmissao });
        }
        if (v.anoModelo != null) {
            items.push({ key: 'year', label: String(v.anoModelo) });
        }
        return items;
    }

    // ---------- navigation ----------
    get resolvedCtaUrl() {
        if (!this.ctaUrl) {
            return null;
        }
        return this.ctaUrl
            .replace('{id}', encodeURIComponent(this._vehicle.id || ''))
            .replace('{code}', encodeURIComponent(this._vehicle.productCode || ''))
            .replace('{name}', encodeURIComponent(this._vehicle.name || ''));
    }

    get hasCta() {
        return !!this.ctaLabel && !!this.resolvedCtaUrl;
    }

    /** A pagina do modelo no site (componente lobautoModelDetail). */
    get detailUrl() {
        return `/modelo?id=${encodeURIComponent(this._vehicle.id || '')}`;
    }

    handleDetails(evt) {
        evt.preventDefault();
        if (!this.detailNavigation || !this._vehicle.id) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url: this.detailUrl }
        });
    }

    handleCta(evt) {
        evt.preventDefault();
        const url = this.resolvedCtaUrl;
        if (!url) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url }
        });
    }
}
