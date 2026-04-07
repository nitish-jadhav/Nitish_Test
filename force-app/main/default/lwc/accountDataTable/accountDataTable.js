import { LightningElement, track, wire } from 'lwc';
import { updateRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getAccountsForContext from '@salesforce/apex/AccountDataTableController.getAccountsForContext';

export default class AccountDataTable extends LightningElement {
    @track rows = [];
    @track draftValues = [];
    @track industryOptions = [];
    @track pageSizeOptions = [
        { label: '10', value: '10' },
        { label: '25', value: '25' },
        { label: '50', value: '50' }
    ];

    allRows = [];
    filteredRows = [];
    wiredResult;

    searchKey = '';
    industryFilter = 'All';
    sortBy = 'Name';
    sortDirection = 'asc';
    pageSize = 10;
    currentPage = 1;

    columns = [
        { label: 'Name', fieldName: 'Name', editable: true, sortable: true },
        { label: 'Phone', fieldName: 'Phone', editable: true, sortable: true },
        { label: 'Website', fieldName: 'Website', editable: true, sortable: true },
        { label: 'Industry', fieldName: 'Industry', editable: true, sortable: true }
    ];

    @wire(getAccountsForContext, { recordId: '$recordId' })
    wiredAccounts(value) {
        this.wiredResult = value;
        const { data } = value;
        if (data) {
            this.allRows = data.map((row) => ({ ...row }));
            this.buildIndustryOptions();
            this.applyFilters();
        }
    }

    get industryFilterOptions() {
        return [{ label: 'All', value: 'All' }, ...this.industryOptions];
    }

    get showSaveButton() {
        return this.draftValues && this.draftValues.length > 0;
    }

    get pageDisplay() {
        return 'Page ' + this.currentPage + ' of ' + this.totalPages;
    }

    get totalPages() {
        const size = this.pageSize;
        const total = this.filteredRows.length;
        return total === 0 ? 1 : Math.ceil(total / size);
    }

    get disablePrevious() {
        return this.currentPage <= 1;
    }

    get disableNext() {
        return this.currentPage >= this.totalPages;
    }

    handleSearchChange(event) {
        this.searchKey = event.detail.value || '';
        this.currentPage = 1;
        this.applyFilters();
    }

    handleIndustryChange(event) {
        this.industryFilter = event.detail.value;
        this.currentPage = 1;
        this.applyFilters();
    }

    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData();
        this.updatePageRows();
    }

    handlePageSizeChange(event) {
        this.pageSize = parseInt(event.detail.value, 10);
        this.currentPage = 1;
        this.updatePageRows();
    }

    handlePrevious() {
        if (this.currentPage > 1) {
            this.currentPage -= 1;
            this.updatePageRows();
        }
    }

    handleNext() {
        if (this.currentPage < this.totalPages) {
            this.currentPage += 1;
            this.updatePageRows();
        }
    }

    handleRefresh() {
        if (this.wiredResult) {
            refreshApex(this.wiredResult);
        }
    }

    handleSave(event) {
        const drafts = event.detail.draftValues;
        const recordInputs = drafts.map((draft) => ({ fields: { ...draft } }));
        Promise.all(recordInputs.map((recordInput) => updateRecord(recordInput)))
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Accounts updated',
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
                        message: error?.body?.message || 'Error updating accounts',
                        variant: 'error'
                    })
                );
            });
    }

    handleCancel() {
        this.draftValues = [];
    }

    buildIndustryOptions() {
        const values = new Set();
        this.allRows.forEach((row) => {
            if (row.Industry) {
                values.add(row.Industry);
            }
        });
        this.industryOptions = Array.from(values)
            .sort()
            .map((value) => ({ label: value, value }));
    }

    applyFilters() {
        const searchLower = this.searchKey.toLowerCase();
        this.filteredRows = this.allRows.filter((row) => {
            const matchesName = (row.Name || '').toLowerCase().includes(searchLower);
            const matchesIndustry = this.industryFilter === 'All' || row.Industry === this.industryFilter;
            return matchesName && matchesIndustry;
        });
        this.sortData();
        this.updatePageRows();
    }

    sortData() {
        const { sortBy, sortDirection } = this;
        const isAsc = sortDirection === 'asc';
        this.filteredRows = [...this.filteredRows].sort((a, b) => {
            const aValue = a[sortBy] || '';
            const bValue = b[sortBy] || '';
            if (typeof aValue === 'string' && typeof bValue === 'string') {
                return isAsc ? aValue.localeCompare(bValue) : bValue.localeCompare(aValue);
            }
            return isAsc ? (aValue > bValue ? 1 : -1) : (aValue > bValue ? -1 : 1);
        });
    }

    updatePageRows() {
        const start = (this.currentPage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.rows = this.filteredRows.slice(start, end);
    }
}