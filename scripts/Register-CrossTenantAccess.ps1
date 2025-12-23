<#
.SYNOPSIS
  Registers a cross-tenant multi-tenant application for tenant-wide access.

.DESCRIPTION
  This script onboards a multi-tenant app (created in Tenant A) into Tenant B by:
  - Ensuring the Service Principal exists
  - Granting Microsoft Graph admin consent (.default)
  - Discovering the Tenant Root Management Group safely
  - Assigning Reader and Security Reader roles at tenant scope

  Supports -WhatIf for dry-run execution.

.PARAMETER TenantId
  Tenant B directory (tenant) ID.

.PARAMETER AppId
  Application (client) ID of the multi-tenant app created in Tenant A.

.PARAMETER SkipConsent
  Skips opening the browser for Microsoft Graph admin consent.

.EXAMPLE
  .\Register-CrossTenantAccess.ps1 -TenantId "<tenantB-guid>" -AppId "<app-guid>"

.EXAMPLE
  .\Register-CrossTenantAccess.ps1 -TenantId "<tenantB-guid>" -AppId "<app-guid>" -WhatIf

.NOTES
  Author  : Emre Güçlü
  Version : 1.0.0
  Requires: Az.Accounts, Az.Resources
  Scope   : Tenant-wide (Root Management Group)
  Purpose : Secure, repeatable cross-tenant onboarding for automation platforms (Logic Apps, Functions, etc.)

.CHANGELOG
  v1.0.0 - Initial release
           - Multi-tenant SPN onboarding
           - Graph admin consent
           - Safe root management group discovery
           - Tenant-wide Reader + Security Reader RBAC
           - WhatIf support
#>

[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "High")]
param(
    [Parameter(Mandatory = $true)]
    [string]$TenantId,

    [Parameter(Mandatory = $true)]
    [string]$AppId,

    [Parameter(Mandatory = $false)]
    [switch]$SkipConsent
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$rolesToAssign = @("Reader", "Security Reader")

Write-Host "============================================" -ForegroundColor Cyan
Write-Host " Register-CrossTenantAccess.ps1" -ForegroundColor Cyan
Write-Host " Target Tenant : $TenantId" -ForegroundColor Cyan
Write-Host " AppId         : $AppId" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# ------------------------------------------------------------
# Connect to Tenant B
# ------------------------------------------------------------
Write-Host "`n=== Connecting to Tenant B ===" -ForegroundColor Cyan
Connect-AzAccount -Tenant $TenantId -UseDeviceAuthentication | Out-Null

# ------------------------------------------------------------
# Ensure Service Principal
# ------------------------------------------------------------
Write-Host "`n=== Ensuring Service Principal ===" -ForegroundColor Cyan

$sp = Get-AzADServicePrincipal -ApplicationId $AppId -ErrorAction SilentlyContinue

if (-not $sp) {
    Write-Host "Service principal not found." -ForegroundColor Yellow

    if ($PSCmdlet.ShouldProcess("Tenant $TenantId / AppId $AppId", "Create Service Principal")) {
        $sp = New-AzADServicePrincipal -ApplicationId $AppId
        Write-Host "Service principal CREATED." -ForegroundColor Green
    }
    else {
        Write-Host "WhatIf: Service principal would be created." -ForegroundColor Yellow
        $sp = [PSCustomObject]@{
            DisplayName = "<WHATIF-SPN>"
            Id          = "<WHATIF-OBJECTID>"
        }
    }
}
else {
    Write-Host "Service principal already exists." -ForegroundColor Green
}

Write-Host "  DisplayName : $($sp.DisplayName)"
Write-Host "  ObjectId    : $($sp.Id)"

# ------------------------------------------------------------
# Graph Admin Consent
# ------------------------------------------------------------
if (-not $SkipConsent) {

    Write-Host "`n=== Microsoft Graph Admin Consent (.default) ===" -ForegroundColor Cyan

    $consentUrl = "https://login.microsoftonline.com/$TenantId/v2.0/adminconsent?client_id=$AppId&redirect_uri=https://portal.azure.com&scope=.default"

    Write-Host "Consent URL:" -ForegroundColor Yellow
    Write-Host "  $consentUrl"
    Write-Host ""

    if ($PSCmdlet.ShouldProcess("Microsoft Graph", "Open admin consent browser")) {
        Write-Host "Opening browser. Sign in as TENANT B ADMIN and click ACCEPT." -ForegroundColor Yellow
        Start-Process $consentUrl
        Pause
    }
    else {
        Write-Host "WhatIf: Browser would be opened for Graph admin consent." -ForegroundColor Yellow
    }
}
else {
    Write-Host "`nSkipping Graph admin consent as requested (SkipConsent)." -ForegroundColor Yellow
}

# ------------------------------------------------------------
# Discover Root Management Group (ParentId = null)
# ------------------------------------------------------------
Write-Host "`n=== Locating ROOT Management Group (ParentId = null) ===" -ForegroundColor Cyan

$mgList = @(Get-AzManagementGroup)

if (-not $mgList -or $mgList.Count -eq 0) {
    throw "No management groups returned. MGs may be disabled or you lack permission."
}

$rootMg = $null

foreach ($mgSummary in $mgList) {
    $mg = Get-AzManagementGroup -GroupName $mgSummary.Name -ErrorAction SilentlyContinue
    #Write-host $Mg.ParentId
    if ($mg -and ($Null -ne $mg.ParentId)) {
        $rootMg = $mg
        break
    }
}

if (-not $rootMg) {
    throw "Root management group not found. You likely DO NOT have access to tenant root. Aborting."
}

Write-Host "Root MG Found:" -ForegroundColor Green
Write-Host "  DisplayName : $($rootMg.DisplayName)"
Write-Host "  Name (Id)   : $($rootMg.Name)"

$scope = "/providers/Microsoft.Management/managementGroups/$($rootMg.Name)"

Write-Host "`nTenant-wide RBAC Scope:" -ForegroundColor Cyan
Write-Host "  $scope" -ForegroundColor Green

# ------------------------------------------------------------
# Assign RBAC Roles
# ------------------------------------------------------------
Write-Host "`n=== Assigning RBAC Roles Tenant-Wide ===" -ForegroundColor Cyan

foreach ($role in $rolesToAssign) {

    Write-Host "`nProcessing role: $role" -ForegroundColor Yellow

    if ($PSCmdlet.ShouldProcess("Scope $scope", "Assign role '$role'")) {

        $existing = Get-AzRoleAssignment `
            -ObjectId $sp.Id `
            -RoleDefinitionName $role `
            -Scope $scope `
            -ErrorAction SilentlyContinue

        if ($existing) {
            Write-Host "Role '$role' already assigned. Skipping." -ForegroundColor Green
        }
        else {
            New-AzRoleAssignment `
                -ObjectId $sp.Id `
                -RoleDefinitionName $role `
                -Scope $scope | Out-Null

            Write-Host "Role '$role' assigned successfully." -ForegroundColor Green
        }
    }
    else {
        Write-Host "WhatIf: Role '$role' would be assigned at scope $scope." -ForegroundColor Yellow
    }
}

# ------------------------------------------------------------
# Final Summary
# ------------------------------------------------------------
Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host " REGISTER-CROSSTENANTACCESS COMPLETED ✅" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

Write-Host "TenantId : $TenantId"
Write-Host "ClientId : $AppId"
Write-Host "SPN Id   : $($sp.Id)"
Write-Host ""
Write-Host "Scopes for your Logic App / Automation:" -ForegroundColor Cyan
Write-Host "  Graph → https://graph.microsoft.com/.default"
Write-Host "  ARM   → https://management.azure.com/.default"