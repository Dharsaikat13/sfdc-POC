@IsTest
private class DeploymentRequestLauncherTest {
    @IsTest
    static void qaRequestIsQueuedOnce() {
        Deployment_Request__c request = new Deployment_Request__c(
            Deployment_Type__c = 'QA',
            Status__c = 'WIP',
            Deployment_Mode__c = 'Direct',
            GitHub_PR_ID__c = '42'
        );
        insert request;
        Test.setMock(HttpCalloutMock.class, new JenkinsMock());

        Test.startTest();
        DeploymentRequestLauncher.LaunchRequest input =
            new DeploymentRequestLauncher.LaunchRequest();
        input.requestId = request.Id;
        DeploymentRequestLauncher.launch(
            new List<DeploymentRequestLauncher.LaunchRequest>{ input }
        );
        Test.stopTest();

        request = [SELECT Status__c, Jenkins_Job_Queued__c, Callback_Token__c
                   FROM Deployment_Request__c WHERE Id = :request.Id];
        System.assertEquals('Processing', request.Status__c);
        System.assertEquals(true, request.Jenkins_Job_Queued__c);
        System.assertNotEquals(null, request.Callback_Token__c);
    }


    private class JenkinsMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(201);
            response.setStatus('Created');
            response.setHeader('Location', 'https://jenkins.example/queue/item/1/');
            return response;
        }
    }
}
