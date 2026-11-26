trigger QuoteLineItemTrigger on QuoteLineItem (before insert, before update, before delete, after insert, after update, after undelete) {
    if (Trigger.isBefore) {
        if (Trigger.isInsert) {
            QuoteLineItemTriggerHandler.setLineCosts(Trigger.new);
        } 
        else {
            QuoteLineItemTriggerHandler.recalculateQuotes(Trigger.new, Trigger.old);
        } 
    }    
}    