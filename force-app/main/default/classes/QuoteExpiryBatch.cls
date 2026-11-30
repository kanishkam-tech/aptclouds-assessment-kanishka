public with sharing class QuoteExpiryBatch implements Database.Batchable<SObject>, Database.Stateful {

    private Integer flaggedCount = 0;
    private Integer expiredCount = 0;
    private Integer errorCount   = 0;
    private List<String> errors  = new List<String>();

    public Database.QueryLocator start(Database.BatchableContext bc) {
        Date soon = Date.today().addDays(7);
        return Database.getQueryLocator([
            SELECT Id, Status, ExpirationDate, Expiring_Soon__c
            FROM Quote
            WHERE ExpirationDate != null
              AND ExpirationDate <= :soon
              AND Status NOT IN ('Expired', 'Accepted', 'Denied', 'Rejected')
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Quote> scope) {
        Date today = Date.today();
        Date soon  = today.addDays(7);
        List<Quote> toUpdate = new List<Quote>();
        Set<Id> expiredIds = new Set<Id>();

        for (Quote q : scope) {
            if (q.ExpirationDate < today && q.Status == 'Draft') {
                q.Status = 'Expired';
                q.Expiring_Soon__c = false;
                expiredIds.add(q.Id);
                toUpdate.add(q);
            } else if (q.ExpirationDate >= today && q.ExpirationDate <= soon
                       && !q.Expiring_Soon__c) {
                q.Expiring_Soon__c = true;
                toUpdate.add(q);
            }
        }

        if (toUpdate.isEmpty()) return;

        List<Database.SaveResult> results = Database.update(toUpdate, false);
        for (Integer i = 0; i < results.size(); i++) {
            if (results[i].isSuccess()) {
                if (expiredIds.contains(toUpdate[i].Id)) expiredCount++;
                else flaggedCount++;
            } else {
                errorCount++;
                if (errors.size() < 20) {
                    errors.add(toUpdate[i].Id + ': ' + results[i].getErrors()[0].getMessage());
                }
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        AsyncApexJob job = [
            SELECT Status, NumberOfErrors, JobItemsProcessed, TotalJobItems, CreatedBy.Email
            FROM AsyncApexJob WHERE Id = :bc.getJobId()
        ];

        String summary = 'Quote expiry batch finished.\n'
            + 'Job status: ' + job.Status + '\n'
            + 'Batches processed: ' + job.JobItemsProcessed + '/' + job.TotalJobItems + '\n'
            + 'Flagged as expiring in 7 days: ' + flaggedCount + '\n'
            + 'Set to Expired: ' + expiredCount + '\n'
            + 'Record errors: ' + errorCount + '\n'
            + (errors.isEmpty() ? '' : 'Sample errors:\n' + String.join(errors, '\n'));

        System.debug(LoggingLevel.INFO, summary);

        if (!Test.isRunningTest() && job.CreatedBy.Email != null) {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new List<String>{ job.CreatedBy.Email });
            mail.setSubject('Quote Expiry Batch Summary');
            mail.setPlainTextBody(summary);
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
        }
    }
}