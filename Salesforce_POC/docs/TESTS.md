# Deployment POC Tests

## Apex tests

Deploy the POC and run:

```bash
sf project deploy start --manifest manifest/package.xml --target-org request-org --test-level RunLocalTests --wait 30
sf apex run test --tests DeploymentRequestLauncherTest --tests DeploymentCallbackRestTest --target-org request-org --result-format human --wait 30
```

## QA sample

1. Merge a disposable pull request containing a class or an object metadata change.
2. Create a `Deployment_Request__c` record:
   - `Deployment_Type__c`: `QA`
   - `GitHub_PR_ID__c`: merged PR number
   - `Repository__c`: `OWNER/REPO`
   - `Source_Branch__c`: `DEV_QA`
   - `Status__c`: `WIP`
3. Confirm the Flow creates one Jenkins queue request.
4. Confirm QA receives the metadata and the callback sets status to `Success` or `Failed`.

## UAT full-package sample

1. Attach a valid `package.xml` to the request.
2. Set `Deployment_Type__c = UAT`, `Selective_Deployment__c = false`, and `Status__c = WIP`.
3. Confirm Jenkins downloads the file and deploys it to UAT.

## UAT selective-package sample

1. Generate a patch containing paths from the Salesforce DX source root:

```diff
diff --git a/force-app/main/default/classes/AccountService.cls b/force-app/main/default/classes/AccountService.cls
--- a/force-app/main/default/classes/AccountService.cls
+++ b/force-app/main/default/classes/AccountService.cls
@@
-public class AccountService {}
+public class AccountService { public static String version() { return 'UAT'; } }
```

2. Attach `package.xml` and the `.patch` directly to the request record.
3. Set `Selective_Deployment__c = true` and `Status__c = WIP`.
4. Confirm only the lock resource `uat-deployment` can run and Jenkins applies the patch before deploying the manifest.
