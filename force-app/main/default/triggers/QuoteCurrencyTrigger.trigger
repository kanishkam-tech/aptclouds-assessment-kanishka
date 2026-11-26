trigger QuoteCurrencyTrigger on Quote (
    after insert,
    after update
) {

    if (Trigger.isAfter) {

        CurrencyConversionHandler.processQuotes(
            Trigger.new,
            Trigger.isUpdate ? Trigger.oldMap : null
        );
    }
}
