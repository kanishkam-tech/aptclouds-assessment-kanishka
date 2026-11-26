import { LightningElement, api, wire } from 'lwc';
import {
    subscribe,
    unsubscribe,
    MessageContext,
    APPLICATION_SCOPE
} from 'lightning/messageService';
import LINE_REVIEW_CHANNEL from '@salesforce/messageChannel/KM_LineReview__c';
import getLineReview from '@salesforce/apex/KM_DealHealthController.getLineReview';

export default class KmLineReview extends LightningElement {
    @api recordId; // the Quote this page is showing

    lineId;
    line;
    error;
    isLoading = false;
    subscription = null;

    @wire(MessageContext)
    messageContext;

    connectedCallback() {
        this.subscription = subscribe(
            this.messageContext,
            LINE_REVIEW_CHANNEL,
            (message) => this.handleMessage(message),
            { scope: APPLICATION_SCOPE }
        );
    }

    disconnectedCallback() {
        unsubscribe(this.subscription);
        this.subscription = null;
    }

    handleMessage(message) {
        // ignore messages that belong to a different quote
        if (message.quoteId !== this.recordId) {
            return;
        }
        this.line = undefined;
        this.error = undefined;
        this.lineId = message.lineId;
    }

    @wire(getLineReview, { lineId: '$lineId' })
    wiredLine({ data, error }) {
        if (!this.lineId) {
            return;
        }
        if (data) {
            this.line = data;
            this.error = undefined;
            this.isLoading = false;
        } else if (error) {
            this.error = error;
            this.line = undefined;
            this.isLoading = false;
        }
    }

    get isIdle() {
        return !this.lineId;
    }

    get hasError() {
        return !!this.error;
    }

    get errorMessage() {
        return this.error?.body?.message || 'Something went wrong loading this line.';
    }

    get showLoading() {
        return !!this.lineId && !this.line && !this.error;
    }

    get marginLabel() {
        return Number(this.line.marginPct).toFixed(1);
    }

    get floorLabel() {
        return Number(this.line.floorPct).toFixed(1);
    }

    get verdictText() {
        const gap = Math.abs(this.line.marginPct - this.line.floorPct).toFixed(1);
        return this.line.belowFloor
            ? `Below floor by ${gap} points. Needs review.`
            : `Above floor by ${gap} points.`;
    }

    get verdictClass() {
        return this.line.belowFloor
            ? 'slds-m-top_small slds-text-color_error'
            : 'slds-m-top_small slds-text-color_success';
    }
}