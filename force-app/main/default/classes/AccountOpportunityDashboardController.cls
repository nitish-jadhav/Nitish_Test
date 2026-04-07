/**
 * @description Provides opportunity data for the accountOpportunityDashboard LWC.
 */
public with sharing class AccountOpportunityDashboardController {

    /**
     * @description DTO for a single opportunity row.
     */
    public class OppRow {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String stageName;
        @AuraEnabled public Decimal amount;
        @AuraEnabled public Date closeDate;
        @AuraEnabled public String ownerName;
        @AuraEnabled public Id accountId;
    }

    /**
     * @description DTO for dashboard data.
     */
    public class OppDashboardResult {
        @AuraEnabled public List<OppRow> rows;
        @AuraEnabled public Integer totalCount;
        @AuraEnabled public Decimal totalAmount;
        @AuraEnabled public List<String> stageValues;
    }

    /**
     * @description Gets opportunities for an account, optionally filtered by stage.
     * @param accountId The Account Id.
     * @param stageName The stage name to filter by (optional, use All for no filter).
     * @return OppDashboardResult including rows, totals, and stage values.
     */
    @AuraEnabled(cacheable=true)
    public static OppDashboardResult getOpps(Id accountId, String stageName) {
        OppDashboardResult result = new OppDashboardResult();
        result.rows = new List<OppRow>();
        result.totalCount = 0;
        result.totalAmount = 0;
        result.stageValues = new List<String>();

        for (Schema.PicklistEntry entry : Opportunity.StageName.getDescribe().getPicklistValues()) {
            if (entry.isActive()) {
                result.stageValues.add(entry.getValue());
            }
        }

        if (accountId == null || !Schema.sObjectType.Opportunity.isAccessible()) {
            return result;
        }

        String soql = 'SELECT Id, Name, StageName, Amount, CloseDate, Owner.Name, AccountId '
            + 'FROM Opportunity '
            + 'WHERE AccountId = :accountId ';
        if (!String.isBlank(stageName) && stageName != 'All') {
            soql += 'AND StageName = :stageName ';
        }
        soql += 'ORDER BY CloseDate DESC NULLS LAST';

        List<Opportunity> opps = Database.query(soql, AccessLevel.USER_MODE);
        SObjectAccessDecision accessDecision = Security.stripInaccessible(AccessType.READABLE, opps);
        List<Opportunity> readableOpps = (List<Opportunity>)accessDecision.getRecords();

        Decimal totalAmount = 0;
        for (Opportunity opp : readableOpps) {
            OppRow row = new OppRow();
            row.id = opp.Id;
            row.name = opp.Name;
            row.stageName = opp.StageName;
            row.amount = opp.Amount;
            row.closeDate = opp.CloseDate;
            row.ownerName = opp.Owner != null ? opp.Owner.Name : null;
            row.accountId = opp.AccountId;
            result.rows.add(row);
            if (opp.Amount != null) {
                totalAmount += opp.Amount;
            }
        }

        result.totalCount = result.rows.size();
        result.totalAmount = totalAmount;
        return result;
    }
}