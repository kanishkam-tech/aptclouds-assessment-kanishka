import { LightningElement, api } from 'lwc';

const clamp = (n) => Math.min(100, Math.max(0, Number(n) || 0));

export default class KmMarginBar extends LightningElement {
    @api marginPct;
    @api floorPct;

    get hasMargin() {
        return this.marginPct !== null && this.marginPct !== undefined;
    }

    get isHealthy() {
        return this.hasMargin && Number(this.marginPct) >= Number(this.floorPct);
    }

    get marginLabel() {
        return Number(this.marginPct).toFixed(1);
    }

    get floorLabel() {
        return Number(this.floorPct).toFixed(1);
    }

    get fillWidth() {
        return `${clamp(this.marginPct)}%`;
    }

    get floorX() {
        return `${clamp(this.floorPct)}%`;
    }

    get floorTitle() {
        return `Margin floor: ${this.floorLabel}%`;
    }

    get ariaLabel() {
        return `Margin ${this.marginLabel} percent, floor ${this.floorLabel} percent`;
    }

    get fillClass() {
        return this.isHealthy ? 'km-fill km-fill_ok' : 'km-fill km-fill_bad';
    }

    get statusText() {
        if (!this.hasMargin) return '';
        return this.isHealthy ? 'Above floor' : 'Below floor';
    }

    get statusClass() {
        if (!this.hasMargin) return '';
        return this.isHealthy
            ? 'slds-text-color_success slds-text-title_caps'
            : 'slds-text-color_error slds-text-title_caps';
    }
}