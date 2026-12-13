# Jenkins and Salesforce Setup

The repository contains Salesforce metadata, Apex launcher/callback classes, Jenkins pipelines,
and Python helpers for GitHub and Salesforce Files.

## Salesforce

1. Deploy [manifest/package.xml](../manifest/package.xml) to the request org.
2. Create `Deployment_Request__c` manually if deployment of custom objects is blocked by org restrictions.
3. Assign the `Deployment_Integration` permission set to the integration user.
4. Configure a Named Credential named `Jenkins` using Jenkins HTTPS and API-token authentication.
5. Create and activate `Deployment Request Launch`.
6. Configure a REST site/API access user for `/services/apexrest/deployment/callback`.
7. Upload the connected-app certificate and add the integration user to the app policy.

The Apex launcher uses Queueable callouts and sets a duplicate guard before enqueueing Jenkins.
Do not add a second trigger or Flow for the same WIP transition.

## Jenkins credentials

Create the credentials in the setup guide:

- `github-token`
- `sf-request-client-id`
- `sf-request-username`
- `sf-request-jwt-key`
- `sf-qa-client-id`
- `sf-qa-username`
- `sf-qa-jwt-key`
- `sf-uat-client-id`
- `sf-uat-username`
- `sf-uat-jwt-key`

Set global environment variables:

- `SF_REQUEST_INSTANCE_URL`
- `SF_QA_INSTANCE_URL`
- `SF_UAT_INSTANCE_URL`
- `GITHUB_REPO`
- `GITHUB_API_URL`

Install `requests` on the Jenkins agents:

```bash
python3 -m pip install requests
```

## Jenkins jobs

Create `QA_DEPLOY` and `UAT_DEPLOY` Pipeline jobs. Configure them from SCM and use
[Jenkinsfile_QA](../Jenkinsfile_QA) and [Jenkinsfile_UAT](../Jenkinsfile_UAT).
Install and configure the Lockable Resources plugin; the UAT pipeline uses `uat-deployment`.

Do not allow pull-request code to modify Jenkins pipelines or credentials.
