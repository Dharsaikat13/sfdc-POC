@RestResource(urlMapping='/deployment/callback')
global with sharing class DeploymentCallbackRest {
    @HttpPost
    global static void callback() {
        RestRequest request = RestContext.request;
        RestResponse response = RestContext.response;
        Map<String, Object> body =
            (Map<String, Object>)JSON.deserializeUntyped(request.requestBody.toString());

        String requestId = (String)body.get('requestId');
        String token = (String)body.get('callbackToken');
        if (String.isBlank(requestId) || String.isBlank(token)) {
            response.statusCode = 400;
            return;
        }

        Deployment_Request__c record;
        try {
            record = [
                SELECT Id, Callback_Token__c
                FROM Deployment_Request__c
                WHERE Id = :requestId
                LIMIT 1
            ];
        } catch (QueryException ex) {
            response.statusCode = 404;
            return;
        }
        if (record.Callback_Token__c != token) {
            response.statusCode = 403;
            return;
        }

        String status = (String)body.get('status');
        Set<String> allowed = new Set<String>{
            'Processing', 'Validation Failed', 'Conflict', 'Success', 'Failed'
        };
        if (allowed.contains(status)) record.Status__c = status;
        record.Deployment_Result__c = truncate((String)body.get('result'), 32768);
        record.Jenkins_Build_URL__c = (String)body.get('buildUrl');
        record.Jenkins_Build_Number__c = (String)body.get('buildNumber');
        record.Deployed_Commit_SHA__c = truncate((String)body.get('commitSha'), 40);
        record.Last_Trigger_Error__c =
            status == 'Success' ? null : truncate((String)body.get('error'), 32768);
        update record;
        response.statusCode = 200;
    }

    private static String truncate(String value, Integer maxLength) {
        if (value == null) return null;
        return value.length() <= maxLength ? value : value.substring(0, maxLength);
    }
}
