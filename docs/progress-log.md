# Progress log

## 2026-11-25
- Created private repo aptclouds-assessment-kanishka (SFDX), pushed basic structure to main
- Added Nikhil Sir and Naval Sir as collaborator.
- Mentor advised: start build first, finalise reviewer access later
- Next : connect RCA org, build catalog (KM_ prefix), Cloud Services category, bundle

## 2026-11-25 (afternoon)
-First created attribute picklists for vCPU and storage attributes.

-Then created attribute definitions: vCPU, RAM GB (4-128), Storage GB, Storage Type, Retention Days, Support Level, WAF, DDoS

-Added attributes to suitable classifications.

- Built Catalog and Cloud Services category.
-Created products; added product selling model option and price books.
-Created bundle product and added standalone products to the bundle.
-Set min/max quantity in the attributes to fulfill given conditions

- Screenshots saved in docs/screenshots
- Next: configurator rules, then pricing
<<<<<<< HEAD
=======
- Connected to RCA org 
- Next : build catalog (KM_ prefix), Cloud Services category, bundle
>>>>>>> e83290d770963b283b0cb8485dc9912494df0fb7

## 2026-11-25 (evening)
- Built configurator rules as Product Configuration Rules (Bundle scope, Configurator usage)
- Found the condition builder only supports equals, not equals, in, not in
- Rule 1,4,5 skipped for now: needs CML, which I haven't learned yet
- Documented each rule with test scenarios and screenshots
- Next: pricing (attribute prices, storage tiers, term discount)
=======

>>>>>>> 7a5573dec293c688cd64292d713200d2af7806ae

## Wed 25 Nov, evening: pricing

Started on pricing and got most of the setup in place, but it isn't working end to end yet.

Completed:
- Found that the org already has a "Term Based - Monthly" selling model, so I reused it instead of creating a new one, and attached it to the bundle and all five components.
- Added Standard Price Book entries for each product eg. Compute is 1,500 per vCPU. The bundle, Support and Managed Security start at 0.
- Created attribute-based adjustments on Compute for each vCPU options.

Next:
- Reprice on a brand new quote, in case I was looking at an old one.
- See whether the default pricing procedure has a step that applies attribute-based adjustments.
.

## Thu 26 Nov: margin trigger working
- Deployed QuoteLineItemTrigger, QuoteMarginService, QuoteTrigger and handlers
- First deploys held empty template classes, so nothing ran; replaced them with the real code and redeployed
- Manual check passed: 35% margin quote accepted, 20% margin quote flagged (Pending) and blocked from Accepted
- Next: finish the approval process, then tests, then the currency callout.

### Currency Conversion Integration – Frankfurter API

**Status:** Implementation completed; detailed testing pending.

**Completed:**
- Created a Named Credential (`Frankfurter_API`) to connect Salesforce with the Frankfurter API.
- Configured the External Credential and permission set access required for the API callout.
- Added custom fields to store the converted quote total and exchange rate.
- Created an Apex trigger and handler to identify Quotes that need currency conversion.
- Implemented a Queueable Apex class with `Database.AllowsCallouts` to perform the API request asynchronously.
- Used the Account's `Billing_Currency__c` field to determine the target currency.
- Retrieved the exchange rate and calculated the converted Quote total using the Quote's `GrandTotal`.
- Added error-handling logic to capture API failures and other exceptions in the custom `Error_Log__c` object.
- Successfully executed the Queueable job and verified the USD conversion in the Quote record.

**Done**
- Margin engine deployed: QuoteLineItem trigger, handler and QuoteMarginService. Product_Cost__mdt holds costs and Margin_Setting__mdt holds the 25% floor.
- Deal Health LWC on the Quote record page:
  - `kmDealHealth` container (one Apex call, loading / empty / error states, Refresh)
  - `kmMarginBar` shows margin against the floor
  - `kmLineTable` shows per-line cost, price and margin, and publishes the selected line
  - `kmLineReview` subscribes through Lightning Message Service (`KM_LineReview` channel) and shows the selected line
  - `KM_DealHealthController` Apex controller
