trigger CorporateTrigger on Corporate__c (before insert) {
    CorporateTriggerHandler.beforeInsert(Trigger.new);
}