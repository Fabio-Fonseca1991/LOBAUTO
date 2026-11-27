import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import { fundoCss } from 'c/lobautoFotos';

/**
 * Compact Mercedes-themed banner shared by lobautoFleetPage and lobautoStandPage.
 * Presentational only: all copy and links come from the parent. `variant`
 * ('fleet' | 'stand') swaps the MotorSport motif and accent framing.
 *
 * `imageUrl` poe uma fotografia do lado direito, por baixo do degrade preto.
 * Se a fotografia nao carregar, fica o degrade de sempre.
 */
export default class LobautoPageHero extends NavigationMixin(LightningElement) {
    @api variant = 'stand';
    @api eyebrow = '';
    @api headline = '';
    @api subheadline = '';
    @api primaryLabel = '';
    @api primaryUrl = '';
    @api secondaryLabel = '';
    @api secondaryUrl = '';
    @api imageUrl = '';

    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#DFE7EE';
    @api textColorDark = '#F4F6F7';

    get rootClass() {
        return `hero hero--${this.variant === 'fleet' ? 'fleet' : 'stand'}`;
    }

    get hostStyle() {
        const estilos = [
            `--ph-from:${this.gradientFrom}`,
            `--ph-to:${this.gradientTo}`,
            `--ph-accent:${this.accentColor}`,
            `--ph-text-dark:${this.textColorDark}`
        ];
        // A fotografia passa para o CSS como custom property.
        if (this.temFoto) {
            estilos.push(`--ph-foto:${fundoCss(this.imageUrl)}`);
        }
        return estilos.join(';');
    }

    get temFoto() {
        return fundoCss(this.imageUrl) !== '';
    }

    get badge() {
        return this.variant === 'fleet' ? 'Frotas' : 'Stand';
    }

    get hasPrimary() {
        return !!this.primaryLabel && !!this.primaryUrl;
    }

    get hasSecondary() {
        return !!this.secondaryLabel && !!this.secondaryUrl;
    }

    handleNav(evt) {
        evt.preventDefault();
        const url = evt.currentTarget.dataset.url;
        if (!url) {
            return;
        }
        this[NavigationMixin.Navigate]({
            type: 'standard__webPage',
            attributes: { url }
        });
    }
}
