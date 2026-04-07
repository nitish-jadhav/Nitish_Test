/**
 * @description Provides Account data for accountDataTable LWC.
 */
public with sharing class AccountDataTableController {

    /**
     * @description Gets Accounts based on context.
     * @param recordId Account Id for context (optional).
     * @return List of Account records.
     */
    @AuraEnabled(cacheable=true)
    public static List<Account> getAccountsForContext(Id recordId) {
        if (!Schema.sObjectType.Account.isAccessible()) {
            return new List<Account>();
        }

        String soql;
        if (recordId != null) {
            soql = 'SELECT Id, Name, Phone, Website, Industry '
                + 'FROM Account '
                + 'WHERE Id = :recordId OR ParentId = :recordId '
                + 'ORDER BY LastModifiedDate DESC '
                + 'LIMIT 200';
        } else {
            soql = 'SELECT Id, Name, Phone, Website, Industry '
                + 'FROM Account '
                + 'ORDER BY LastModifiedDate DESC '
                + 'LIMIT 200';
        }

        List<Account> accounts = Database.query(soql, AccessLevel.USER_MODE);
        SObjectAccessDecision accessDecision = Security.stripInaccessible(AccessType.READABLE, accounts);
        return (List<Account>)accessDecision.getRecords();
    }
}
//Testing Git