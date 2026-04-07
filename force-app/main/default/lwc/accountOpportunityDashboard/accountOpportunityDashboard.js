import { LightningElement, api, track, wire } from 'lwc';
import { getObjectInfo, getPicklistValues } from 'lightning/uiObjectInfoApi';
import { updateRecord } from 'lightning/uiRecordApi';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { subscribe, unsubscribe, onError } from 'lightning/empApi';
import OPPORTUNITY_OBJECT from '@salesforce/schema/Opportunity';
import STAGE_NAME_FIELD from '@salesforce/schema/Opportunity.StageName';
import getOpps from '@salesforce/apex/AccountOpportunityDashboardController.getOpps';

export default class AccountOpportunityDashboard extends LightningElement {
    @api recordId;
    @track rows = [];
    @track draftValues = [];
    @track totalCount = 0;
    @track totalAmount = 0;
    @track stageOptions = [];
    stageFilter = '';
    wiredResult;
    subscription;
    channelName = '/data/OpportunityChangeEvent';

    columns = [
        {
            label: 'Name',
            fieldName: 'recordUrl',
            type: 'url',
            typeAttributes: {
                label: { fieldName: 'Name' },
                target: '_blank'
            }
        },
        { label: 'Stage', fieldName: 'StageName', editable: true },
        { label: 'Amount', fieldName: 'Amount', type: 'currency' },
        { label: 'Close Date', fieldName: 'CloseDate', type: 'date' },
        { label: 'Owner', fieldName: 'OwnerName', type: 'text' }
    ];

    @wire(getObjectInfo, { objectApiName: OPPORTUNITY_OBJECT })
    opportunityInfo;

    @wire(getPicklistValues, { recordTypeId: '$defaultRecordTypeId', fieldApiName: STAGE_NAME_FIELD })
    stageValues({ data }) {
        if (data) {
            this.stageOptions = data.values.map((item) => ({ label: item.label, value: item.value }));
        }
    }

    get defaultRecordTypeId() {
        return this.opportunityInfo?.data?.defaultRecordTypeId;
    }

    get stageFilterOptions() {
        const allOption = { label: 'All', value: '' };
        return [allOption, ...this.stageOptions];
    }

    @wire(getOpps, { accountId: '$recordId', stageName: '$stageFilter' })
    wiredOpportunities(value) {
        this.wiredResult = value;
        const { data } = value;
        if (data) {
            this.totalCount = data.totalCount;
            this.totalAmount = data.totalAmount;
            this.rows = data.rows.map((row) => ({
                Id: row.id,
                Name: row.name,
                StageName: row.stageName,
                Amount: row.amount,
                CloseDate: row.closeDate,
                OwnerName: row.ownerName,
                recordUrl: '/' + row.id
            }));
        }
    }

    connectedCallback() {
        this.subscribeToChanges();
        this.registerErrorListener();
    }

    disconnectedCallback() {
        this.unsubscribeFromChanges();
    }

    subscribeToChanges() {
        if (this.subscription || !this.recordId) {
            return;
        }
        const messageCallback = (response) => {
            const payload = response?.data?.payload;
            if (payload && payload.AccountId === this.recordId) {
                this.handleRefresh();
            }
        };
        subscribe(this.channelName, -1, messageCallback).then((response) => {
            this.subscription = response;
        });
    }

    unsubscribeFromChanges() {
        if (this.subscription) {
            unsubscribe(this.subscription, () => {
                this.subscription = null;
            });
        }
    }

    registerErrorListener() {
        onError(() => {});
    }

    handleStageChange(event) {
        this.stageFilter = event.detail.value;
    }

    handleRefresh() {
        if (this.wiredResult) {
            refreshApex(this.wiredResult);
        }
    }

    get showSaveButton() {
        return this.draftValues && this.draftValues.length > 0;
    }

    handleSave(event) {
        const drafts = event.detail.draftValues;
        const recordInputs = drafts.map((draft) => ({ fields: { ...draft } }));
        Promise.all(recordInputs.map((recordInput) => updateRecord(recordInput)))
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Opportunities updated',
                        variant: 'success'
                    })
                );
                this.draftValues = [];
                this.handleRefresh();
            })
            .catch((error) => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error?.body?.message || 'Error updating opportunities',
                        variant: 'error'
                    })
                );
            });
    }

    handleCancel() {
        this.draftValues = [];
    }
}