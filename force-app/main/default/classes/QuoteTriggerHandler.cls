public with sharing class QuoteTriggerHandler {

    private static final String STATUS_ACCEPTED = 'Accepted';
    private static final String APPROVED = 'Approved';

    // A quote that needs approval cannot become Accepted until it is Approved.
    public static void blockUnapprovedAcceptance(List<Quote> newQuotes, Map<Id, SObject> oldMap) {
        for (Quote q : newQuotes) {
            Quote before = (Quote) oldMap.get(q.Id);

            Boolean movingToAccepted = q.Status == STATUS_ACCEPTED && before.Status != STATUS_ACCEPTED;
            Boolean notApproved = q.Requires_Approval__c && q.Approval_Status__c != APPROVED;

            if (movingToAccepted && notApproved) {
                q.addError('This quote is below the margin floor. It must be approved before it can be Accepted.');
            }
        }
    }
}