public with sharing class DeploymentRequestLauncher {
    @InvocableMethod(label='Launch Deployment Job' description='Queues QA or UAT deployment in Jenkins')
    public static void launch(List<LaunchRequest> requests) {
        Set<Id> ids = new Set<Id>();
        for (LaunchRequest request : requests) {
            if (request.requestId != null) ids.add(request.requestId);
        }
        if (ids.isEmpty()) return;

        List<Deployment_Request__c> records = [
            SELECT Id, Status__c, Deployment_Type__c, GitHub_PR_ID__c,
                   Repository__c, Callback_Token__c, Jenkins_Job_Queued__c,
                   Target_Branch__c, Selective_Deployment__c,
                   Deployment_Mode__c, Selective_Changes__c
            FROM Deployment_Request__c
            WHERE Id IN :ids
        ];
        List<Deployment_Request__c> toQueue = new List<Deployment_Request__c>();
        List<Deployment_Request__c> toUpdate = new List<Deployment_Request__c>();
        for (Deployment_Request__c record : records) {
            if (record.Status__c != 'WIP' || record.Jenkins_Job_Queued__c) continue;
            if (record.Deployment_Type__c != 'QA' && record.Deployment_Type__c != 'UAT') {
                record.Last_Trigger_Error__c = 'Unsupported Deployment_Type__c';
                toUpdate.add(record);
                continue;
            }
            if (record.Deployment_Type__c == 'QA' &&
                String.isBlank(record.GitHub_PR_ID__c)) {
                record.Last_Trigger_Error__c = 'GitHub_PR_ID__c is required for QA';
                toUpdate.add(record);
                continue;
            }
            if (record.Deployment_Mode__c == 'Selective' &&
                String.isBlank(record.Selective_Changes__c)) {
                record.Last_Trigger_Error__c = 'Selective_Changes__c is required for selective deployment';
                toUpdate.add(record);
                continue;
            }
            record.Selective_Deployment__c =
                record.Deployment_Mode__c == 'Selective';
            if (String.isBlank(record.Callback_Token__c)) {
                record.Callback_Token__c =
                    EncodingUtil.base64Encode(Crypto.generateAesKey(192)).substring(0, 64);
            }
            record.Status__c = 'Processing';
            record.Jenkins_Job_Queued__c = true;
            record.Last_Trigger_Error__c = null;
            toQueue.add(record);
        }
        if (!toUpdate.isEmpty()) update toUpdate;
        if (!toQueue.isEmpty()) update toQueue;
        for (Deployment_Request__c record : toQueue) {
            System.enqueueJob(new LaunchDeploymentQueueable(record.Id));
        }
    }

    public class LaunchRequest {
        @InvocableVariable(required=true label='Request Id')
        public Id requestId;
    }
}
