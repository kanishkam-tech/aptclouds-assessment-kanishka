Map<String, QuoteLineItem> keep = new Map<String, QuoteLineItem>();
List<QuoteLineItem> toDelete = new List<QuoteLineItem>();
for (QuoteLineItem li : [
    SELECT Id, QuoteId, Product2Id, CreatedDate
    FROM QuoteLineItem
    WHERE Quote.Name LIKE 'KM%'
    ORDER BY CreatedDate ASC, Id ASC
]) {
    String key = li.QuoteId + '-' + li.Product2Id;
    if (keep.containsKey(key)) {
        toDelete.add(li);
    } else {
        keep.put(key, li);
    }
}
System.debug('Deleting ' + toDelete.size() + ' duplicate lines');
delete toDelete;
