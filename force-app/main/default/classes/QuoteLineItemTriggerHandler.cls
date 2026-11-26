public with sharing class QuoteLineItemTriggerHandler {

    // BEFORE save: work out the cost of every line in this batch.
    public static void setLineCosts(List<QuoteLineItem> lines) {

        // 1. Collect the price book entry ids (a Set, so no duplicates).
        Set<Id> entryIds = new Set<Id>();
        for (QuoteLineItem line : lines) {
            entryIds.add(line.PricebookEntryId);
        }

        // 2. ONE query to get the product code for every line.
        Map<Id, PricebookEntry> entries = new Map<Id, PricebookEntry>([
            SELECT Id, Product2.ProductCode
            FROM PricebookEntry
            WHERE Id IN :entryIds
            WITH USER_MODE
        ]);

        // 3. Read the cost settings (custom metadata costs no SOQL queries).
        Map<String, Product_Cost__mdt> costByCode = new Map<String, Product_Cost__mdt>();
        for (Product_Cost__mdt setting : Product_Cost__mdt.getAll().values()) {
            costByCode.put(setting.Product_Code__c, setting);
        }

        // 4. Set the cost on each line, using only the maps built above.
        for (QuoteLineItem line : lines) {
            PricebookEntry entry = entries.get(line.PricebookEntryId);
            Product_Cost__mdt setting = entry == null ? null : costByCode.get(entry.Product2.ProductCode);
            line.Line_Cost__c = calculateCost(line, setting);
        }
    }

    // AFTER save: find the quotes touched by these lines and recalculate them.
    public static void recalculateQuotes(List<QuoteLineItem> newLines, List<QuoteLineItem> oldLines) {
        Set<Id> quoteIds = new Set<Id>();

        // newLines is empty on delete, oldLines is empty on insert.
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

    // Cost of one line: a fixed unit cost, or a percentage of what we charge.
    private static Decimal calculateCost(QuoteLineItem line, Product_Cost__mdt setting) {
        if (setting == null) {
            return 0; // no cost setting for this product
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