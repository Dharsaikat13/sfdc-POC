public with sharing class LaunchDeploymentQueueable implements Queueable, Database.AllowsCallouts {
    private Id requestId;

    public LaunchDeploymentQueueable(Id requestId) {
        this.requestId = requestId;
    }

    public void execute(QueueableContext context) {
        Deployment_Request__c record = [
            SELECT Id, Deployment_Type__c, GitHub_PR_ID__c, Callback_Token__c,
                   Target_Branch__c, Deployment_Mode__c, Selective_Changes__c
            FROM Deployment_Request__c
            WHERE Id = :requestId
            LIMIT 1
        ];

        String job = record.Deployment_Type__c == 'QA' ? 'QA_DEPLOY' : 'UAT_DEPLOY';
        String endpoint = 'callout:Jenkins/job/' + job + '/buildWithParameters';
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setEndpoint(endpoint
            + '?SF_REQUEST_ID=' + EncodingUtil.urlEncode(String.valueOf(record.Id), 'UTF-8')
            + '&CALLBACK_TOKEN=' + EncodingUtil.urlEncode(record.Callback_Token__c, 'UTF-8')
            + '&TARGET_BRANCH=' + EncodingUtil.urlEncode(record.Target_Branch__c, 'UTF-8')
            + '&DEPLOYMENT_MODE=' + EncodingUtil.urlEncode(record.Deployment_Mode__c, 'UTF-8'));
        if (record.Deployment_Type__c == 'QA') {
            req.setEndpoint(req.getEndpoint()
                + '&PR_ID=' + EncodingUtil.urlEncode(record.GitHub_PR_ID__c, 'UTF-8')
                + '&PR_NUMBER=' + EncodingUtil.urlEncode(record.GitHub_PR_ID__c, 'UTF-8'));
        }
        if (record.Deployment_Mode__c == 'Selective') {
            req.setEndpoint(req.getEndpoint()
                + '&SELECTIVE_CHANGES='
                + EncodingUtil.urlEncode(record.Selective_Changes__c, 'UTF-8'));
        }
        req.setHeader('Accept', 'application/json');
        req.setTimeout(120000);

        HttpResponse response;
        try {
            response = new Http().send(req);
            if (response.getStatusCode() < 200 || response.getStatusCode() >= 300) {
                throw new CalloutException('Jenkins returned HTTP '
                    + response.getStatusCode() + ': ' + response.getStatus());
            }
            record.Jenkins_Queue_URL__c = response.getHeader('Location');
            record.Last_Trigger_Error__c = null;
        } catch (Exception ex) {
            record.Status__c = 'Failed';
            record.Jenkins_Job_Queued__c = false;
            record.Last_Trigger_Error__c = ex.getMessage();
        }
        update record;
    }
}
