import { LightningElement, api, wire } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import DEPLOYMENT_TYPE from '@salesforce/schema/Deployment_Request__c.Deployment_Type__c';
import DEPLOYMENT_MODE from '@salesforce/schema/Deployment_Request__c.Deployment_Mode__c';

const FIELDS = [DEPLOYMENT_TYPE, DEPLOYMENT_MODE];

export default class DeploymentRequestForm extends LightningElement {
    @api recordId;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    request;

    get isQa() {
        return getFieldValue(this.request.data, DEPLOYMENT_TYPE) === 'QA';
    }

    get isSelective() {
        return getFieldValue(this.request.data, DEPLOYMENT_MODE) === 'Selective';
    }

    handleSuccess() {
        this.dispatchEvent(
            new ShowToastEvent({
                title: 'Saved',
                message: 'Deployment request updated',
                variant: 'success'
            })
        );
    }
}
