public with sharing class DeploymentRequestNotificationHandler {
    private static final Set<String> DEVOPS_ADDRESSES = new Set<String>{
        'dharsaikat13@gmail.com',
        'sourav897887@gmail.com'
    };

    public static void handleInsert(List<Deployment_Request__c> records) {
        for (Deployment_Request__c record : records) {
            String subject = 'New Salesforce deployment request ' + record.Name;
            String body = 'A new deployment request was created.\n\n'
                + 'Record Id: ' + record.Id + '\n'
                + 'Type: ' + record.Deployment_Type__c + '\n'
                + 'Status: ' + record.Status__c;
            send(DEVOPS_ADDRESSES, subject, body);
        }
    }

    public static void handleUpdate(List<Deployment_Request__c> records,
                                    Map<Id, SObject> oldRecords) {
        Set<Id> creatorIds = new Set<Id>();
        for (Deployment_Request__c record : records) {
            Deployment_Request__c oldRecord =
                (Deployment_Request__c)oldRecords.get(record.Id);
            if (record.Status__c != oldRecord.Status__c) creatorIds.add(record.CreatedById);
        }
        Map<Id, User> creators = creatorIds.isEmpty()
            ? new Map<Id, User>()
            : new Map<Id, User>([
                SELECT Id, Email FROM User WHERE Id IN :creatorIds
            ]);

        for (Deployment_Request__c record : records) {
            Deployment_Request__c oldRecord =
                (Deployment_Request__c)oldRecords.get(record.Id);
            if (record.Status__c == oldRecord.Status__c) continue;
            Set<String> recipients = new Set<String>(DEVOPS_ADDRESSES);
            User creator = creators.get(record.CreatedById);
            if (creator != null && String.isNotBlank(creator.Email)) {
                recipients.add(creator.Email);
            }
            String subject = 'Deployment request ' + record.Name
                + ' status changed to ' + record.Status__c;
            String body = 'The deployment request status changed.\n\n'
                + 'Record Id: ' + record.Id + '\n'
                + 'Previous status: ' + oldRecord.Status__c + '\n'
                + 'New status: ' + record.Status__c;
            send(recipients, subject, body);
        }
    }

    private static void send(Set<String> recipients, String subject, String body) {
        if (recipients.isEmpty()) return;
        System.enqueueJob(
            new DeploymentRequestEmailQueueable(
                new List<String>(recipients), subject, body
            )
        );
    }
}