
public with sharing class CurrencyConversionHandler {

    public static void processQuotes(
        List<Quote> newQuotes,
        Map<Id, Quote> oldMap
    ) {

        Set<Id> quoteIds = new Set<Id>();

        for (Quote q : newQuotes) {

            Boolean shouldProcess = false;

            // New Quote
            if (oldMap == null) {
                shouldProcess = true;
            }
            // Existing Quote
            else {
                Quote oldQuote = oldMap.get(q.Id);

                // Recalculate only when relevant fields change
                if (q.AccountId != oldQuote.AccountId ||
                    q.GrandTotal != oldQuote.GrandTotal) {

                    shouldProcess = true;
                }
            }

            // Only process Quotes having an Account
            if (shouldProcess && q.AccountId != null) {
                quoteIds.add(q.Id);
            }
        }

        // Submit one Queueable job for this trigger execution
        if (!quoteIds.isEmpty()) {

            System.enqueueJob(
                new CurrencyConversionQueueable(quoteIds)
            );
        }
    }
}
