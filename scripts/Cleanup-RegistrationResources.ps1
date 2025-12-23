# Connect to Tenant B
Connect-AzAccount -Tenant "<TenantB-Id>"

# Variables
$AppId = "<App-Client-Id>"
$sp = Get-AzADServicePrincipal -ApplicationId $AppId

# Remove role assignments
$scope = "/providers/Microsoft.Management/managementGroups/<RootMgName>"
Remove-AzRoleAssignment -ObjectId $sp.Id -RoleDefinitionName "Reader" -Scope $scope
Remove-AzRoleAssignment -ObjectId $sp.Id -RoleDefinitionName "Security Reader" -Scope $scope

# Delete Service Principal
Remove-AzADServicePrincipal -ObjectId $sp.Id