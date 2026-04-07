import LightningDatatable from "lightning/datatable";
import picklistTemplate from "./picklistTemplate.html";
import picklistEditTemplate from "./picklistEditTemplate.html";

export default class AccountOpportunityDashboardDatatable extends LightningDatatable {
    static customTypes = {
        picklist: {
            template: picklistTemplate,
            editTemplate: picklistEditTemplate,
            standardCellLayout: true,
            typeAttributes: ["options", "value", "context", "placeholder"]
        }
    };

    handlePicklistChange(event) {
        const context = event.target.dataset.context;
        const value = event.detail.value;
        const draftValue = { Id: context, StageName: value };
        this.dispatchEvent(
            new CustomEvent("cellchange", {
                detail: { draftValues: [draftValue] },
                bubbles: true,
                composed: true
            })
        );
    }
}