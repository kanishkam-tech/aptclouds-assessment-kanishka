import { LightningElement, api, wire } from 'lwc';
import { MessageContext, publish } from 'lightning/messageService';
import LINE_REVIEW_CHANNEL from '@salesforce/messageChannel/KM_LineReview__c';

const COLUMNS = [
    { label: 'Product', fieldName: 'productName', type: 'text' },
    { label: 'Qty', fieldName: 'quantity', type: 'number', initialWidth: 70 },
    { label: 'Price', fieldName: 'unitPrice', type: 'currency' },
    { label: 'Cost', fieldName: 'cost', type: 'currency' },
    {
        label: 'Margin %',
        fieldName: 'marginPct',
        type: 'number',
        typeAttributes: { minimumFractionDigits: 1, maximumFractionDigits: 1 },
        cellAttributes: { class: { fieldName: 'marginClass' } }
    }
];

export default class KmLineTable extends LightningElement {
    @api quoteId;
    @api lines = [];

    columns = COLUMNS;
    selectedRows = [];

    @wire(MessageContext)
    messageContext;

    get rows() {
        return (this.lines || []).map((line) => ({
            ...line,
            marginClass: line.belowFloor
                ? 'slds-text-color_error slds-text-title_caps'
                : 'slds-text-color_success'
        }));
    }

    get hasRows() {
        return Array.isArray(this.lines) && this.lines.length > 0;
    }

    handleRowSelection(event) {
        const selected = event.detail.selectedRows;
        if (!selected || selected.length === 0) {
            return;
        }
        const lineId = selected[0].id;
        this.selectedRows = [lineId];

        publish(this.messageContext, LINE_REVIEW_CHANNEL, {
            quoteId: this.quoteId,
            lineId
        });
    }
}