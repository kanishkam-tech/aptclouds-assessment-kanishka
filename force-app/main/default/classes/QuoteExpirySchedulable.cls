public with sharing class QuoteExpirySchedulable implements Schedulable {
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new QuoteExpiryBatch(), 200);
    }
}