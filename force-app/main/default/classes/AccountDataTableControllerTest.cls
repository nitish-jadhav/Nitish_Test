/**
 * @description Tests for AccountDataTableController.
 */
@IsTest
public with sharing class AccountDataTableControllerTest {

    @IsTest
    static void testGetAccountsForContext_NoRecordId() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(u) {
            System.assert(Schema.sObjectType.Account.isCreateable(), 'Account create access required');

            List<Account> accountsToInsert = new List<Account>();
            for (Integer i = 0; i < 5; i++) {
                accountsToInsert.add(new Account(Name = 'Test Account ' + i));
            }
            Database.insert(accountsToInsert, AccessLevel.USER_MODE);

            Test.startTest();
            List<Account> results = AccountDataTableController.getAccountsForContext(null);
            Test.stopTest();

            System.assert(results.size() >= 5, 'Expected at least 5 accounts returned');
        }
    }

    @IsTest
    static void testGetAccountsForContext_WithRecordId() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(u) {
            Account parent = new Account(Name = 'Parent Account');
            Database.insert(parent, AccessLevel.USER_MODE);

            Account child = new Account(Name = 'Child Account', ParentId = parent.Id);
            Account other = new Account(Name = 'Other Account');
            Database.insert(new List<Account>{ child, other }, AccessLevel.USER_MODE);

            Test.startTest();
            List<Account> results = AccountDataTableController.getAccountsForContext(parent.Id);
            Test.stopTest();

            Set<Id> resultIds = new Set<Id>();
            for (Account acc : results) {
                resultIds.add(acc.Id);
            }

            System.assert(resultIds.contains(parent.Id), 'Results should include parent account');
            System.assert(resultIds.contains(child.Id), 'Results should include child account');
            System.assert(!resultIds.contains(other.Id), 'Results should not include unrelated account');
        }
    }
}