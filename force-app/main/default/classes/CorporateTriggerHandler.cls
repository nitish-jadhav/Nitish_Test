/**
 * @description Trigger handler for Corporate__c.
 */
public with sharing class CorporateTriggerHandler {

    /**
     * @description Sets Status__c to Active when blank on before insert.
     * @param newRecords Records in trigger context.
     */
    public static void beforeInsert(List<Corporate__c> newRecords) {
        if (newRecords == null || newRecords.isEmpty()) {
            return;
        }
        for (Corporate__c recordItem : newRecords) {
            if (String.isBlank(recordItem.Status__c)) {
                recordItem.Status__c = 'Active';
            }
        }
    }
}