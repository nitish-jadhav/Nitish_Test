/**
 * @description Tests for AccountOpportunityDashboardController.
 */
@IsTest
public with sharing class AccountOppDashboardControllerTest {

    @IsTest
    static void testGetOppsWithAndWithoutStageFilter() {
        User u = [SELECT Id FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
        System.runAs(u) {
            System.assert(Schema.sObjectType.Account.isCreateable(), 'Account create access required');
            System.assert(Schema.sObjectType.Opportunity.isCreateable(), 'Opportunity create access required');

            Account acct = new Account(Name = 'Test Account');
            Database.insert(acct, AccessLevel.USER_MODE);

            List<String> stages = new List<String>();
            for (Schema.PicklistEntry entry : Opportunity.StageName.getDescribe().getPicklistValues()) {
                if (entry.isActive()) {
                    stages.add(entry.getValue());
                }
                if (stages.size() >= 2) {
                    break;
                }
            }
            System.assert(stages.size() > 0, 'At least one active stage is required for testing');
            String stageA = stages[0];
            String stageB = stages.size() > 1 ? stages[1] : stages[0];

            Opportunity oppA = new Opportunity(
                Name = 'Opp A',
                AccountId = acct.Id,
                StageName = stageA,
                CloseDate = Date.today().addDays(30),
                Amount = 100
            );
            Opportunity oppB = new Opportunity(
                Name = 'Opp B',
                AccountId = acct.Id,
                StageName = stageB,
                CloseDate = Date.today().addDays(60),
                Amount = 200
            );
            Database.insert(new List<Opportunity>{ oppA, oppB }, AccessLevel.USER_MODE);

            Test.startTest();
            AccountOpportunityDashboardController.OppDashboardResult allResult =
                AccountOpportunityDashboardController.getOpps(acct.Id, 'All');
            AccountOpportunityDashboardController.OppDashboardResult filteredResult =
                AccountOpportunityDashboardController.getOpps(acct.Id, stageA);
            Test.stopTest();

            System.assertEquals(2, allResult.totalCount, 'Should return both opportunities');
            System.assertEquals(300, allResult.totalAmount, 'Total amount should sum both opportunities');
            System.assertEquals(1, filteredResult.totalCount, 'Filtered result should return one opportunity');
            System.assertEquals(100, filteredResult.totalAmount, 'Filtered total amount should match stageA');
            System.assert(allResult.stageValues.contains(stageA), 'Stage values should include stageA');
        }
    }
}