trigger QuoteLineItemTrigger on QuoteLineItem (
    before insert, before update,
    after insert, after update, after delete, after undelete
) {
    if (Trigger.isBefore) {
        QuoteLineItemTriggerHandler.setLineCosts(Trigger.new);
    } else {
        QuoteLineItemTriggerHandler.recalculateQuotes(Trigger.new, Trigger.old);
    }
}