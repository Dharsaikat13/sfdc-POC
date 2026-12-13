trigger DeploymentRequestNotificationTrigger on Deployment_Request__c (after insert, after update) {
    if (Trigger.isInsert) {
        DeploymentRequestNotificationHandler.handleInsert(Trigger.new);
    } else {
        DeploymentRequestNotificationHandler.handleUpdate(Trigger.new, Trigger.oldMap);
    }
}