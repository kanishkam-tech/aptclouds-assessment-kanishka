// Quick manual check of the margin trigger and the Accepted block.
Pricebook2 standardBook = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];

Account acc = new Account(Name = 'KM Margin Test');
insert acc;

Opportunity opp = new Opportunity(
    Name = 'KM Margin Test Opp',
    AccountId = acc.Id,
    StageName = 'Prospecting',
    CloseDate = Date.today().addDays(30),
    Pricebook2Id = standardBook.Id
);
insert opp;

// Pick one active standard price book entry for each product code.
Map<String, PricebookEntry> entryByCode = new Map<String, PricebookEntry>();
for (PricebookEntry pbe : [
    SELECT Id, Product2.ProductCode
    FROM PricebookEntry
    WHERE Pricebook2Id = :standardBook.Id
      AND IsActive = true
      AND ProductSellingModelId = null
      AND Product2.ProductCode IN ('KM_Compute', 'KM_Managed_Security')
]) {
    entryByCode.put(pbe.Product2.ProductCode, pbe);
}

Quote healthy = new Quote(Name = 'KM Healthy Quote', OpportunityId = opp.Id, Pricebook2Id = standardBook.Id);
Quote lowMargin = new Quote(Name = 'KM Low Margin Quote', OpportunityId = opp.Id, Pricebook2Id = standardBook.Id);
insert new List<Quote>{ healthy, lowMargin };

insert new List<QuoteLineItem>{
    new QuoteLineItem(QuoteId = healthy.Id, PricebookEntryId = entryByCode.get('KM_Compute').Id,
                      Quantity = 1, UnitPrice = 10000),
    new QuoteLineItem(QuoteId = lowMargin.Id, PricebookEntryId = entryByCode.get('KM_Managed_Security').Id,
                      Quantity = 1, UnitPrice = 10000)
};

for (Quote q : [
    SELECT Name, Total_Cost__c, Margin_Pct__c, Requires_Approval__c, Approval_Status__c
    FROM Quote WHERE Id IN :new Set<Id>{ healthy.Id, lowMargin.Id }
]) {
    System.debug('RESULT ' + q.Name + ' | cost=' + q.Total_Cost__c + ' | margin=' + q.Margin_Pct__c
        + ' | requiresApproval=' + q.Requires_Approval__c + ' | status=' + q.Approval_Status__c);
}

// Try to accept each quote.
for (Quote q : new List<Quote>{ lowMargin, healthy }) {
    try {
        update new Quote(Id = q.Id, Status = 'Accepted');
        System.debug('ACCEPT ' + q.Name + ' -> allowed');
    } catch (DmlException e) {
        System.debug('ACCEPT ' + q.Name + ' -> blocked: ' + e.getDmlMessage(0));
    }
}