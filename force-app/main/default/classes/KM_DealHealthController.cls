public with sharing class KM_DealHealthController {

    public class LineDTO {
        @AuraEnabled public Id id;
        @AuraEnabled public String productName;
        @AuraEnabled public Decimal quantity;
        @AuraEnabled public Decimal unitPrice;
        @AuraEnabled public Decimal cost;
        @AuraEnabled public Decimal marginPct;
        @AuraEnabled public Boolean belowFloor;
        @AuraEnabled public Decimal floorPct;
    }

    public class DealHealthDTO {
        @AuraEnabled public Id quoteId;
        @AuraEnabled public String quoteName;
        @AuraEnabled public Decimal totalPrice;
        @AuraEnabled public Decimal totalCost;
        @AuraEnabled public Decimal marginPct;
        @AuraEnabled public Decimal floorPct;
        @AuraEnabled public Decimal discountPct;
        @AuraEnabled public String approvalStatus;
        @AuraEnabled public Boolean requiresApproval;
        @AuraEnabled public List<LineDTO> lines = new List<LineDTO>();
    }

    @AuraEnabled(cacheable=true)
    public static DealHealthDTO getDealHealth(Id quoteId) {
        if (quoteId == null) {
            throw new AuraHandledException('Quote Id is required.');
        }
        try {
            Quote q = [
                SELECT Id, Name, Discount, Margin_Pct__c, Total_Cost__c,
                       Approval_Status__c, Requires_Approval__c
                FROM Quote
                WHERE Id = :quoteId
                WITH USER_MODE
                LIMIT 1
            ];

            List<QuoteLineItem> items = [
                SELECT Id, Product2.Name, Quantity, UnitPrice, Line_Cost__c
                FROM QuoteLineItem
                WHERE QuoteId = :quoteId
                WITH USER_MODE
                ORDER BY SortOrder
            ];

            Decimal floorPct = getFloorPct();

            DealHealthDTO dto = new DealHealthDTO();
            dto.quoteId = q.Id;
            dto.quoteName = q.Name;
            dto.marginPct = q.Margin_Pct__c;
            dto.floorPct = floorPct;
            dto.discountPct = q.Discount;
            dto.approvalStatus = q.Approval_Status__c;
            dto.requiresApproval = q.Requires_Approval__c;

            Decimal totalPrice = 0;
            for (QuoteLineItem li : items) {
                Decimal revenue = li.UnitPrice * li.Quantity;
                Decimal lineCost = li.Line_Cost__c == null ? 0 : li.Line_Cost__c;
                totalPrice += revenue;

                LineDTO l = new LineDTO();
                l.id = li.Id;
                l.productName = li.Product2.Name;
                l.quantity = li.Quantity;
                l.unitPrice = li.UnitPrice;
                l.cost = lineCost;
                l.marginPct = revenue == 0
                    ? 0
                    : ((revenue - lineCost) / revenue * 100).setScale(2);
                l.belowFloor = l.marginPct < floorPct;
                dto.lines.add(l);
            }
            dto.totalPrice = totalPrice;
            dto.totalCost = q.Total_Cost__c;
            return dto;
        } catch (Exception e) {
            throw new AuraHandledException('Unable to load deal health: ' + e.getMessage());
        }
    }
    @AuraEnabled(cacheable=true)
public static LineDTO getLineReview(Id lineId) {
    if (lineId == null) {
        throw new AuraHandledException('Line Id is required.');
    }
    try {
        QuoteLineItem li = [
            SELECT Id, Product2.Name, Quantity, UnitPrice, Line_Cost__c
            FROM QuoteLineItem
            WHERE Id = :lineId
            WITH USER_MODE
            LIMIT 1
        ];
        return toLineDTO(li, getFloorPct());
    } catch (Exception e) {
        throw new AuraHandledException('Unable to load line: ' + e.getMessage());
    }
}

private static LineDTO toLineDTO(QuoteLineItem li, Decimal floorPct) {
    Decimal revenue = li.UnitPrice * li.Quantity;
    Decimal lineCost = li.Line_Cost__c == null ? 0 : li.Line_Cost__c;

    LineDTO l = new LineDTO();
    l.id = li.Id;
    l.productName = li.Product2.Name;
    l.quantity = li.Quantity;
    l.unitPrice = li.UnitPrice;
    l.cost = lineCost;
    l.marginPct = revenue == 0 ? 0 : ((revenue - lineCost) / revenue * 100).setScale(2);
    l.floorPct = floorPct;
    l.belowFloor = l.marginPct < floorPct;
    return l;
}

    private static Decimal getFloorPct() {
        for (Margin_Setting__mdt s : Margin_Setting__mdt.getAll().values()) {
            if (s.Margin_Floor_Pct__c != null) {
                return s.Margin_Floor_Pct__c;
            }
        }
        return 25; // safe fallback to the agreed floor
    }
}