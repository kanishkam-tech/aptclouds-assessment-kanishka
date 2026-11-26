trigger QuoteTrigger on Quote (before update) {
    QuoteTriggerHandler.blockUnapprovedAcceptance(Trigger.new, Trigger.oldMap);
}