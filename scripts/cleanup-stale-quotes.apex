List<Quote> stale = [
    SELECT Id FROM Quote
    WHERE Name IN ('KM Healthy Quote', 'KM Low Margin Quote')
    AND Margin_Pct__c = null
];
System.debug('Deleting ' + stale.size() + ' stale quotes');
delete stale;
