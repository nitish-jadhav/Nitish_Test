/**
 * @description Tests for CorporateTriggerHandler.
 */
@IsTest
public with sharing class CorporateTriggerHandlerTest {

    @IsTest
    static void testSingleRecordBlankSetsActive() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(u) {
            System.assert(Schema.sObjectType.Corporate__c.isCreateable(), 'Insufficient create access to Corporate__c');
            System.assert(Schema.sObjectType.Corporate__c.isAccessible(), 'Insufficient read access to Corporate__c');

            Corporate__c recordItem = new Corporate__c(Name = 'Test Corporate');
            Test.startTest();
            Database.insert(recordItem, AccessLevel.USER_MODE);
            Test.stopTest();

            Corporate__c inserted = [
                SELECT Id, Status__c
                FROM Corporate__c
                WHERE Id = :recordItem.Id
                WITH USER_MODE
                LIMIT 1
            ];
            System.assertEquals('Active', inserted.Status__c, 'Status__c should default to Active when blank');
        }
    }

    @IsTest
    static void testSingleRecordProvidedStatusUnchanged() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(u) {
            System.assert(Schema.sObjectType.Corporate__c.isCreateable(), 'Insufficient create access to Corporate__c');

            Corporate__c recordItem = new Corporate__c(Name = 'Test Corporate Inactive', Status__c = 'Inactive');
            Test.startTest();
            Database.insert(recordItem, AccessLevel.USER_MODE);
            Test.stopTest();

            System.assertEquals('Inactive', recordItem.Status__c, 'Status__c should remain Inactive when provided');
        }
    }

    @IsTest
    static void testBulkInsertSetsActiveWhenBlank() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(u) {
            System.assert(Schema.sObjectType.Corporate__c.isCreateable(), 'Insufficient create access to Corporate__c');
            System.assert(Schema.sObjectType.Corporate__c.isAccessible(), 'Insufficient read access to Corporate__c');

            List<Corporate__c> records = new List<Corporate__c>();
            for (Integer i = 0; i < 200; i++) {
                Corporate__c recordItem = new Corporate__c(Name = 'Bulk Corporate ' + i);
                if (i >= 100) {
                    recordItem.Status__c = 'Inactive';
                }
                records.add(recordItem);
            }

            Test.startTest();
            Database.insert(records, AccessLevel.USER_MODE);
            Test.stopTest();

            Map<Id, Corporate__c> insertedRecords = new Map<Id, Corporate__c>([
                SELECT Id, Status__c
                FROM Corporate__c
                WHERE Id IN :records
                WITH USER_MODE
            ]);

            for (Integer i = 0; i < records.size(); i++) {
                Corporate__c inserted = insertedRecords.get(records[i].Id);
                if (i >= 100) {
                    System.assertEquals('Inactive', inserted.Status__c, 'Status__c should remain Inactive for provided values');
                } else {
                    System.assertEquals('Active', inserted.Status__c, 'Status__c should default to Active when blank');
                }
            }
        }
    }
}