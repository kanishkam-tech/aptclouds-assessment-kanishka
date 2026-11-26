public with sharing class QuoteMarginService {

    public static void recalculate(Set<Id> quoteIds) {
        if (quoteIds.isEmpty()) {
            return;
        }

        Margin_Setting__mdt setting = Margin_Setting__mdt.getInstance('Default');
        if (setting == null || setting.Margin_Floor_Pct__c == null) {
            throw new QuoteMarginException('Margin_Setting__mdt "Default" is missing.');
        }
        Decimal floorPct = setting.Margin_Floor_Pct__c;

        Map<Id, Decimal> costByQuote = new Map<Id, Decimal>();
        Map<Id, Decimal> revenueByQuote = new Map<Id, Decimal>();
        for (AggregateResult row : [
            SELECT QuoteId quoteId, SUM(Line_Cost__c) cost, SUM(TotalPrice) revenue
            FROM QuoteLineItem
            WHERE QuoteId IN :quoteIds
            WITH USER_MODE
            GROUP BY QuoteId
        ]) {
            costByQuote.put((Id) row.get('quoteId'), (Decimal) row.get('cost'));
            revenueByQuote.put((Id) row.get('quoteId'), (Decimal) row.get('revenue'));
        }

        List<Quote> quotesToUpdate = new List<Quote>();
        for (Quote q : [
            SELECT Id, Approval_Status__c
            FROM Quote
            WHERE Id IN :quoteIds
            WITH USER_MODE
        ]) {
            Decimal cost = costByQuote.get(q.Id) == null ? 0 : costByQuote.get(q.Id);
            Decimal revenue = revenueByQuote.get(q.Id) == null ? 0 : revenueByQuote.get(q.Id);

            Decimal margin = revenue > 0 ? ((revenue - cost) / revenue * 100).setScale(2) : null;
            Boolean belowFloor = margin != null && margin < floorPct;

            q.Total_Cost__c = cost;
            q.Margin_Pct__c = margin;
            q.Requires_Approval__c = belowFloor;

            if (!belowFloor) {
                q.Approval_Status__c = 'Not Required';
            } else if (q.Approval_Status__c != 'Pending') {
                q.Approval_Status__c = 'Pending';
            }
            quotesToUpdate.add(q);
        }

        update quotesToUpdate;
    }

    public class QuoteMarginException extends Exception {}
}