# Overview

This is a [solution](#solution-architecture) that gathers Security Posture from multiple resources like Defender and M365 secure scores correlates with Reliability assessments, Security and Configuration best practices.

![Dashboard](/images/dashboard.png)

# High Level Steps For Deployment
1. Please review the [Solution Architecture](#solution-architecture) before starting. 
1. [Create App Registration](#create-app-registration). we will use this app registration in both Logic App and Arc Onboarding.
1. Check if your environment is meeting the [Requirements](#requirements), if not apply them.
1. [Deploy Azure Key Vault](#deploy-azure-key-vault)
1. Deploy the logic apps. It is required to follow the same order below during deployment.
    - [Deploy the First Logic App](#deploy-the-first-logic-app---get-securescore-information): you will note resource ids from the output and use in the deployments afterwards.
    - [Deploy Logic App For Control Profiles](#deploy-logic-app-for-controlprofiles)
    - [Logic App For Users](#deploy-logic-app-for-users)
    - [Logic App For SPNs](#deploy-logic-app-for-spns)
    - [Deploy Logic App for DevSecOps](#deploy-logic-app-for-devsecops)
    - [Deploy Logic App for Reliability](#deploy-logic-app-for-reliability)    
1. [Deploy the Workbooks](#deploy-azure-monitor-workbook)
1. Review & Follow [Custom Alerts](#custom-alerts), decide on which incidents you want to include in Custom Alerts
1. [Run the workbook and pin the visuals to Azure Dashboard](#run-the-workbook-and-pin-the-visuals-to-azure-dashboard)

# Solution Architecture

<picture>
  <!-- Use this image when user prefers dark or is in dark mode -->
  <source media="(prefers-color-scheme: dark)" srcset="images/solutionarchitecture_dark.png" />
  
  <!-- Use this image when user prefers light or is in light mode -->
  <source media="(prefers-color-scheme: light)" srcset="images/solutionarchitecture_light.png" />
  
  <!-- Fallback image (used if the browser doesn’t support media queries) -->
  <img alt="My project logo" src="images/solutionarchitecture_light.png" />
</picture>

- ***Logic Apps:*** We use logic apps to collect data from M365 apis (graph)
- ***Sentinel Connectors:*** some connectors needs to be Installed and enabled on Sentinel
- ***SQL assesment:*** SQL assesment stores data in log analytic worskpace which is used in the report for showing sql issues for arc servers. 
- ***Log Analytics Workspaces:*** Sentinel and sql assesment data is stored in log analytics workspaces.
- ***Resource Graph:*** Resource Graph is queried for Defender for Cloud and Reliability data
- ***Azure Monitor Workbook:*** Data is visualized from several sources like log analytics workspaces (sentinel and assesment) and azure resource graph explorer

[Back to Overview](#overview)
# Create app registration
- Create a new app registration with the following Microsoft Graph and WindowsDefenderATP api permissions
    ![appregistration](images/appregistration.png)
- Grant admin consent for the tenant.
- Create a client secret and immadiately copy the value oterhwise you will need to create a new secret.
    ![clientsecret](images/clientsecret.png)
- Note the application id. We will use it later on while creating the logic apps.
    ![application id](images/applicationid.png)

[Back to Overview](#overview)
# Requirements

## 1) Sentinel
 Sentinel Connectors needs to be enabled
 - Microsoft Defender for Endpoint
 - Microsoft Defender XDR 
    - Connect and select only deviceinfo table
    ![Connector](images/connector_defenderxdr.png)
 - Microsoft Defender for Cloud
 - [Microsoft Entra ID Connector](https://learn.microsoft.com/en-us/azure/sentinel/data-connectors/microsoft-entra-id)

## 2) Defender For Cloud

## Add Necessary Permissions
Add the following permissions to Subscription for the user to view the data realted to defender.
- Security Reader
- Reader

## Enable Defender For Cloud
Defender For Cloud needs to enabled for the subscriptions (only Foundational CSPM!!)
![defenderforcloud](images/defenderforcloud.png)

[Enable Defender for Cloud on your Azure subscription](https://learn.microsoft.com/en-us/azure/defender-for-cloud/connect-azure-subscription#enable-defender-for-cloud-on-your-azure-subscription)

> **IMPORTANT NOTE:** Please do not enable "All Plans" just the foundation one

## 3) Defender for Endpoint
Defender for endpoint needs to be enabled. 
[More Info](https://learn.microsoft.com/en-us/defender-endpoint/defender-endpoint-plan-1)

## 4) Onboard SQL Servers to Arc
- ***Enable the following Resource Providers***
    1. Microsoft.HybridCompute
    1. Microsoft.GuestConfiguration
    1. Microsoft.HybridConnectivity
    1. Microsoft.AzureArcData

```Powershell
Connect-AzAccount
Set-AzContext -SubscriptionId [subscription you want to onboard]
Register-AzResourceProvider -ProviderNamespace Microsoft.HybridCompute
Register-AzResourceProvider -ProviderNamespace Microsoft.GuestConfiguration
Register-AzResourceProvider -ProviderNamespace Microsoft.HybridConnectivity
Register-AzResourceProvider -ProviderNamespace Microsoft.AzureArcData

```
- ***Add the following permissions*** to the app registration created earlier on the resource group for Arc resources to be deployed.
    - Azure Connected Machine Onboarding
    - Azure Connected Machine Resource Administrator

    ![Roles Required](images/app_registration_arc_rbac.png)

- ***Install Arc Agent***: On the portal in Arc section follow the "Add Multiple Servers With Azure Arc"
    - Use the app registration created earlier
    - Select "Connect SQL Server" option
    ![Add Multiple Servers](images/add_multiple_servers_new.png)
    - Dont forget to add the custom tag "ArcSQLServerExtensionDeployment" with value "Paid" [More info](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/manage-autodeploy?view=sql-server-ver16#specify-license-type)
    ![Custom Tag](/images/arc_custom_tag_sql.png)

- Download and run the script on the related server. 
    > ***IMPORTANT!:*** Dont forget to update the the secret value in the script before running.
- Wait for half an hour. The SQL Extenion should be automatically installed if not manually install Azure Extension for SQL Server by following [Install Azure Extension for SQL Server](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/connect-already-enabled?view=sql-server-ver16&tabs=azure)

- For More Information: [Onboard SQL servers to arc](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/automatically-connect?view=sql-server-ver16)

## 5) SQL Assesment

In the Portal Under Azure ARC SQL instances select the Instance and under settings enable best practices Assessment.

![Enable SQL BPA](/images/enable_sql_bpa.png)

Follow the two guides to connect sql servers using arc then enabling the best practices assesment.

- [Configure best practices assessment for SQL Server enabled by Azure Arc](https://learn.microsoft.com/en-us/sql/sql-server/azure-arc/assess?view=sql-server-ver16&tabs=portal)

## 6) Update Management
Update Management needs to be enabled. Please follow the below link to enable periodic assesment by Azure policy.

[Enable Periodic Assessment for your Azure Arc-enabled machines by using Azure Policy](https://learn.microsoft.com/en-us/azure/update-manager/periodic-assessment-at-scale#enable-periodic-assessment-for-your-azure-arc-enabled-machines-by-using-azure-policy)

### Pricing - Update Manager
Please note that Update Manager has price for Arc For Servers per agent even you only scan. For Azure VMS it has no price. Please check the pricing guidelines [More Info](https://azure.microsoft.com/en-us/pricing/details/azure-update-management-center/)
[Back to Overview](#overview)

# Deploy Azure Key Vault

 In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `kv-a365ov-clouddashboard.json`
- click save
- fill in the parameters collected before. please refer the below screenshot
    ![Add Multiple Servers](images/keyvault.png)
- review and create
- ***--- IMPORTANT !!! ---*** At this point you dont have the rights to view the secret, you need to add yoursef to the 'Key Vault Secrets User' in Access Control of the keyvault by adding Role Assignment.


[Back to Overview](#overview)
# Deploy Logic Apps

## Collect information before deployment
Before deploying the first logic app the following values should be gathered.
- ***Sentinel Log Analytics Workspace Id:*** This is not the workspace resource id but the id of the workspace that you can find in the overview page of the workspace.
![workspaceid](images/workspaceid.png)
- ***Sentinel Log Analytics Workspace Key:*** You can find this in the settings / agent section for the log analytics workspace
    ![workspacekey](images/workspacekey.png)
- ***TenantID:*** TenantID, you can gather this from portal settings.
- ***ApplicaitonID:*** This is the client/applicaiton id for the app registration we crated earlier.
- **Keyvault Name**: The name of the keyvault we created 

## Deploy the first logic app - M365SecureScore
The first template is derived from a public template. Follow the below steps to deploy the arm template.

- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `la-a365ov-M365SecureScore.json`
- click save
- fill in the parameters collected before. (Recommended: leave the playbook name as default.)
- review and create

    ![securescorem365](images/securescorem365arm.png)
- do not leave the deployment screen for now note the resource ids in the outputs. we will use them later

>Note: Leave the playbook name as default.

>Note: The original can be found here [Microsoft Defender Security Insights in Azure Sentinel](https://techcommunity.microsoft.com/blog/microsoftsentinelblog/microsoft-defender-security-insights-in-azure-sentinel/2359705)

>Note: In original template the secret is stored in arm which is not a security best practice, the template we provide here enables keyvault integration to retrieve the secret.

## Collect the resource ids for log analytics and keyvault connections
Once the deployment is finished note the resource ids if you left the deploylement screen go to the resource group it was deployed. Click deployments and find the deployment for the first logic app.

![outputs](images/outputs.png)

## Deploy Logic App for ControlProfiles
- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `la-a365ov-controlprofiles.json`
- click save
- fill in the parameters collected before.
- review and create

## Deploy Logic App for Users
- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `la-a365ov-users.json`
- click save
- fill in the parameters collected before.
- review and create

## Deploy Logic App for SPNs
- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `la-a365ov-spns.json`
- click save
- fill in the parameters collected before.
- review and create

> Note: !!! Below Logic apps requires managed identities to be added to security reader and reader roles tenant wide !!!!

## Deploy Logic App for Devsecops
- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `la-a365ov-devsecops`
- click save
- fill in the parameters collected before.
- review and create
- Once Created give Reader and Security Reader role to Managed Identity of the Devsecops logic app.

## Deploy Logic App for Reliability
- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `la-a365ov-reliability.json`
- click save
- fill in the parameters collected before.
- review and create
- Once Created give Reader and Security Reader role to Managed Identity of the Reliability logic app.

[Back to Overview](#overview)

# Let Logic Apps to Read Secret from Keyvault

We have created the logic apps, created keyvault and added secret. we need to add the managed identity of the following logic apps to 'Key Vault Secrets User' in Access Control of the keyvault by adding Role Assignment.

- la-365ov-clouddashboard

![Add Multiple Servers](images/logicappkeyvault.png)

[Back to Overview](#overview)


# Deploy Main Azure Monitor Workbook

- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `wb-a365ov-Main.json`
- click save
- fill in the parameters collected before.
- review and create

# Deploy Email Security Azure Monitor Workbook

- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `wb-a365ov-EmailSecurity.json`
- click save
- fill in the parameters collected before.
- review and create

# Deploy DevSecOps Azure Monitor Workbook

- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `wb-a365ov-DevSecOps.json`
- click save
- fill in the parameters collected before.
- review and create

# Deploy Reliability Azure Monitor Workbook

- In the portal search for "Custom deployment"
- Once opened click on "Build your own template in the editor"
- click 'Load File' and then under src/arm choose `wb-a365ov-Reliability.json`
- click save
- fill in the parameters collected before.
- review and create



[Back to Overview](#overview)

# Custom Alerts
In the workbook under the Security tab theres the "Custom Alerts Section

![Custom Alerts](/images/custom_alerts_workspace.png)

For this part to work we need to decide on which incidents we want to include in the report. To do this
1. review the Incidents in Sentinel

    ![Sentinel Incidents](/images/custom_alerts_sentinel.png)

    In this case the title is "CS_Powershell Execution". Please triage with security admins of the tenant and decide on which incidents you would like to include in the report.

1. Once the decision is made, Edit the workbook while in the Security tab and edit the custom alerts visual.

    ![Edit the Workbook](/images/custom_alerts_edit.png)

1. Update the query with the desired titles.

    ![Update Query](/images/custom_alerts_query_update.png)

1. Click Save and Done Editing to save the changes.
    ![Save](/images/custom_alerts_visual_save.png)

[Back to Overview](#overview)

# Run the workbook and pin the visuals to Azure Dashboard

## Create a shared Dashboard

- In the portal create an empty shared dashboard first.
    ![Create Dashboard](/images/create_dashboard_1.png)
- This will guide you to your last accessed dashboard there click create and select Custom dashboard, give it a name and `save`
    ![Custom dashboard](/images/create_dashboard_custom.png)
    For more information for creating dashboards follow: [Create Dashboard](https://learn.microsoft.com/en-us/azure/azure-portal/azure-portal-dashboards)
- This will create a Private Dashboard. We need to publish this as a shared so that others can access.
    ![Share Dashboard](/images/dashboard_share.png)
- Uncheck the default resource group (dashboard) and select the Resource Group we created earlier for the solution
    ![Custom resourcegroup](/images/dashboard_share_resourcegroup.png)
- Click `Publish`

## Run the Workbok by setting the parameters

- `Subscriptions:` Select the subscriptions that you want to run the report. 
    > ***Important Note:*** Please note you have to select at least the subscription of the Sentinel Instance.
- `Sentinel Workspace:` Select the sentinel workspace.
- `Time Range:` Time range for the queries. 30 days is a good option.
- `Assesment Workspace:` Select the worksapce where you enabled sql best practices assesment for.

## Pin The Desired Visual to Dashboard

 - With the Workbook open and with the desired parameters. Pin the desired visual to the Dashboard created
    ![Pin visual to dashboard](/images/dashboard_pin.png)
- Once pinned, you can edit the shared dashboard and change the layout to your desired target design
    ![Edit Layout](/images/dashboard_edit_layout.png)
- Repeat pinning step as necessary.

[Back to Overview](#overview)