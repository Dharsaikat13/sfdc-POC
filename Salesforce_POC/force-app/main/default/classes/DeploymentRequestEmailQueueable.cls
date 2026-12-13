public with sharing class DeploymentRequestEmailQueueable implements Queueable {
    private List<String> recipients;
    private String subject;
    private String body;

    public DeploymentRequestEmailQueueable(List<String> recipients,
                                           String subject, String body) {
        this.recipients = recipients;
        this.subject = subject;
        this.body = body;
    }

    public void execute(QueueableContext context) {
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        email.setToAddresses(recipients);
        email.setSubject(subject);
        email.setPlainTextBody(body);
        Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ email });
    }
}