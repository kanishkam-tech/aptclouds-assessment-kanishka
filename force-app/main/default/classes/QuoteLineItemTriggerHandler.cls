public with sharing class QuoteLineItemTriggerHandler {

    // BEFORE save: work out the cost of every line in this batch.
    public static void setLineCosts(List<QuoteLineItem> lines) {
        Set<Id> entryIds = new Set<Id>();
        for (QuoteLineItem line : lines) {
            entryIds.add(line.PricebookEntryId);
        }

        Map<Id, PricebookEntry> entries = new Map<Id, PricebookEntry>([
            SELECT Id, Product2.ProductCode
            FROM PricebookEntry
            WHERE Id IN :entryIds
            WITH USER_MODE
        ]);

        Map<String, Product_Cost__mdt> costByCode = new Map<String, Product_Cost__mdt>();
        for (Product_Cost__mdt setting : Product_Cost__mdt.getAll().values()) {
            costByCode.put(setting.Product_Code__c, setting);
        }

        for (QuoteLineItem line : lines) {
            PricebookEntry entry = entries.get(line.PricebookEntryId);
            Product_Cost__mdt setting = entry == null ? null : costByCode.get(entry.Product2.ProductCode);
            line.Line_Cost__c = calculateCost(line, setting);
        }
    }

    // AFTER save: find the quotes touched by these lines and recalculate them.
    public static void recalculateQuotes(List<QuoteLineItem> newLines, List<QuoteLineItem> oldLines) {
        Set<Id> quoteIds = new Set<Id>();
        if (newLines != null) {
            for (QuoteLineItem line : newLines) {
                quoteIds.add(line.QuoteId);
            }
        }
        if (oldLines != null) {
            for (QuoteLineItem line : oldLines) {
                quoteIds.add(line.QuoteId);
            }
        }
        QuoteMarginService.recalculate(quoteIds);
    }

    private static Decimal calculateCost(QuoteLineItem line, Product_Cost__mdt setting) {
        if (setting == null) {
            return 0;
        }
        Decimal quantity = line.Quantity == null ? 0 : line.Quantity;
        Decimal unitPrice = line.UnitPrice == null ? 0 : line.UnitPrice;
        Decimal discount = line.Discount == null ? 0 : line.Discount;
        Decimal revenue = quantity * unitPrice * (1 - discount / 100);

        if (setting.Unit_Cost__c != null) {
            return (setting.Unit_Cost__c * quantity).setScale(2);
        }
        if (setting.Cost_Percent_Of_Price__c != null) {
            return (revenue * setting.Cost_Percent_Of_Price__c / 100).setScale(2);
        }
        return 0;
    }
}