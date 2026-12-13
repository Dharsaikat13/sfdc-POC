@IsTest
private class DeploymentCallbackRestTest {
    @IsTest
    static void acceptsMatchingCallback() {
        Deployment_Request__c request = new Deployment_Request__c(
            Deployment_Type__c = 'UAT',
            Status__c = 'Processing',
            Callback_Token__c = 'correct-token'
        );
        insert request;

        RestRequest restRequest = new RestRequest();
        restRequest.requestBody = Blob.valueOf(JSON.serialize(new Map<String, Object>{
            'requestId' => request.Id,
            'callbackToken' => 'correct-token',
            'status' => 'Success',
            'result' => 'Deployed',
            'buildUrl' => 'https://jenkins.example/job/UAT_DEPLOY/7/',
            'buildNumber' => '7',
            'commitSha' => 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
        }));
        RestContext.request = restRequest;
        RestContext.response = new RestResponse();

        Test.startTest();
        DeploymentCallbackRest.callback();
        Test.stopTest();

        request = [SELECT Status__c, Deployment_Result__c, Jenkins_Build_Number__c,
                          Deployed_Commit_SHA__c
                   FROM Deployment_Request__c WHERE Id = :request.Id];
        System.assertEquals('Success', request.Status__c);
        System.assertEquals('7', request.Jenkins_Build_Number__c);
        System.assertEquals('Deployed', request.Deployment_Result__c);
    }
}
