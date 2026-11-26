
public with sharing class CurrencyConversionQueueable
    implements Queueable, Database.AllowsCallouts {

    private Set<Id> quoteIds;

    // Constructor receives Quote IDs from the Handler
    public CurrencyConversionQueueable(Set<Id> quoteIds) {
        this.quoteIds = quoteIds;
    }

    public void execute(QueueableContext context) {

        // STEP 1: Fetch Quotes and their Account currencies
        List<Quote> quotes = [
            SELECT Id, GrandTotal, AccountId,
                   Account.Billing_Currency__c
            FROM Quote
            WHERE Id IN :quoteIds
        ];

        // Group Quotes by currency
        Map<String, List<Quote>> quotesByCurrency =
            new Map<String, List<Quote>>();

        List<Error_Log__c> errorLogs =
            new List<Error_Log__c>();

        List<Quote> quotesToUpdate =
            new List<Quote>();

        // STEP 2: Identify currencies requiring conversion
        for (Quote q : quotes) {

            String currencyCode =
                q.Account.Billing_Currency__c;

            // Skip INR because INR is our base currency
            if (currencyCode == 'INR') {
                continue;
            }

            if (String.isBlank(currencyCode)) {
                continue;
            }

            // Group Quotes having the same currency
            if (!quotesByCurrency.containsKey(currencyCode)) {

                quotesByCurrency.put(
                    currencyCode,
                    new List<Quote>()
                );
            }

            quotesByCurrency.get(currencyCode).add(q);
        }

        // STEP 3: Make API calls, one per currency
        for (String currencyCode : quotesByCurrency.keySet()) {

            List<Quote> currencyQuotes =
                quotesByCurrency.get(currencyCode);

            try {

                HttpRequest request = new HttpRequest();

                request.setEndpoint(
                    'callout:Frankfurter_API/latest?base=INR&symbols=' +
                    EncodingUtil.urlEncode(currencyCode, 'UTF-8')
                );

                request.setMethod('GET');
                request.setTimeout(10000);

                Http http = new Http();

                HttpResponse response = http.send(request);

                // STEP 4: Validate HTTP response
                if (response.getStatusCode() != 200) {

                    addErrorLogs(
                        errorLogs,
                        currencyQuotes,
                        'HTTP ' + response.getStatusCode() +
                        ': ' + response.getBody()
                    );

                    continue;
                }

                // STEP 5: Parse JSON response
                Map<String, Object> responseData =
                    (Map<String, Object>) JSON.deserializeUntyped(
                        response.getBody()
                    );

                Map<String, Object> rates =
                    (Map<String, Object>) responseData.get('rates');

                if (rates == null ||
                    !rates.containsKey(currencyCode) ||
                    rates.get(currencyCode) == null) {

                    addErrorLogs(
                        errorLogs,
                        currencyQuotes,
                        'Exchange rate not found for ' + currencyCode
                    );

                    continue;
                }

                Decimal exchangeRate = Decimal.valueOf(
                    String.valueOf(rates.get(currencyCode))
                );

                if (exchangeRate <= 0) {

                    addErrorLogs(
                        errorLogs,
                        currencyQuotes,
                        'Invalid exchange rate for ' + currencyCode
                    );

                    continue;
                }

                // STEP 6: Calculate converted Quote totals
                for (Quote q : currencyQuotes) {

                    if (q.GrandTotal == null) {

                        addErrorLogs(
                            errorLogs,
                            new List<Quote>{q},
                            'Quote GrandTotal is empty'
                        );

                        continue;
                    }

                    Decimal convertedTotal =
                        q.GrandTotal * exchangeRate;

                    // Prepare partial Quote update
                    quotesToUpdate.add(
                        new Quote(
                            Id = q.Id,
                            Converted_Quote_Total__c =
                                convertedTotal.setScale(2),
                            Exchange_Rate__c = exchangeRate
                        )
                    );
                }

            } catch (Exception e) {

                // STEP 7: Capture API or parsing failures
                addErrorLogs(
                    errorLogs,
                    currencyQuotes,
                    e.getMessage()
                );
            }
        }

        // STEP 8: Update Quotes after all callouts
        if (!quotesToUpdate.isEmpty()) {

            Database.SaveResult[] results =
                Database.update(quotesToUpdate, false);

            for (Integer i = 0; i < results.size(); i++) {

                if (!results[i].isSuccess()) {

                    for (Database.Error err :
                         results[i].getErrors()) {

                        errorLogs.add(
                            new Error_Log__c(
                                Error_Message__c =
                                    err.getMessage(),

                                Related_Record_Id__c =
                                    String.valueOf(
                                        quotesToUpdate[i].Id
                                    ),

                                Integration_Name__c =
                                    'Frankfurter Currency API',

                                Status_Code__c = 'DML_FAILED'
                            )
                        );
                    }
                }
            }
        }

        // STEP 9: Insert Error Logs
        if (!errorLogs.isEmpty()) {

            Database.insert(errorLogs, false);
        }
    }

    // Reusable method to create Error Log records
    private static void addErrorLogs(
        List<Error_Log__c> errorLogs,
        List<Quote> affectedQuotes,
        String message
    ) {

        for (Quote q : affectedQuotes) {

            errorLogs.add(
                new Error_Log__c(
                    Error_Message__c = message,

                    Related_Record_Id__c =
                        String.valueOf(q.Id),

                    Integration_Name__c =
                        'Frankfurter Currency API',

                    Status_Code__c = 'FAILED'
                )
            );
        }
    }
}
