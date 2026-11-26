import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import getDealHealth from '@salesforce/apex/KM_DealHealthController.getDealHealth';

export default class KmDealHealth extends LightningElement {
    @api recordId;

    health;
    error;
    wiredResult;
    loaded = false;

    @wire(getDealHealth, { quoteId: '$recordId' })
    wiredHealth(result) {
        this.wiredResult = result;
        const { data, error } = result;
        if (data) {
            this.health = data;
            this.error = undefined;
            this.loaded = true;
        } else if (error) {
            this.error = error;
            this.health = undefined;
            this.loaded = true;
        }
    }

    handleRefresh() {
        this.loaded = false;
        refreshApex(this.wiredResult).finally(() => {
            this.loaded = true;
        });
    }

    get isLoading() {
        return !this.loaded;
    }

    get hasError() {
        return this.loaded && !!this.error;
    }

    get isEmpty() {
        return this.loaded && !!this.health && this.health.lines.length === 0;
    }

    get errorMessage() {
        return this.error?.body?.message || 'An unexpected error occurred.';
    }

    get discountLabel() {
        const d = this.health?.discountPct;
        return d === null || d === undefined ? '0%' : `${Number(d).toFixed(1)}%`;
    }

    get approvalLabel() {
        if (this.health.approvalStatus) {
            return this.health.approvalStatus;
        }
        return this.health.requiresApproval ? 'Approval required' : 'Not required';
    }

    get approvalClass() {
        const status = (this.health.approvalStatus || '').toLowerCase();
        let theme = 'slds-theme_shade';
        if (status.includes('approved')) {
            theme = 'slds-theme_success';
        } else if (status.includes('reject')) {
            theme = 'slds-theme_error';
        } else if (this.health.requiresApproval) {
            theme = 'slds-theme_warning';
        }
        return `slds-badge ${theme}`;
    }
}