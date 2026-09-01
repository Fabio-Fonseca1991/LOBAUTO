import { LightningElement, api } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';

/**
 * Compact Mercedes-themed banner shared by lobautoFleetPage and lobautoStandPage.
 * Presentational only: all copy and links come from the parent. `variant`
 * ('fleet' | 'stand') swaps the MotorSport motif and accent framing.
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

    @api gradientFrom = '#0A0A0A';
    @api gradientTo = '#C4C8CC';
    @api accentColor = '#DFE7EE';
    @api textColorDark = '#F4F6F7';

    get rootClass() {
        return `hero hero--${this.variant === 'fleet' ? 'fleet' : 'stand'}`;
    }

    get hostStyle() {
        return [
            `--ph-from:${this.gradientFrom}`,
            `--ph-to:${this.gradientTo}`,
            `--ph-accent:${this.accentColor}`,
            `--ph-text-dark:${this.textColorDark}`
        ].join(';');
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
