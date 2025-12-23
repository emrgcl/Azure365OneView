# ============================================================
# Update-CrossTenantConsent.ps1
# Re-grants admin consent for a multi-tenant app on target tenant
# ============================================================

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [Parameter(Mandatory = $true)]
    [string]$TenantId,

    [Parameter(Mandatory = $true)]
    [string]$AppId,

    [Parameter(Mandatory = $false)]
    [switch]$VerifyConsent,

    [Parameter(Mandatory = $false)]
    [string]$ClientSecret
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host " Update-CrossTenantConsent.ps1" -ForegroundColor Cyan
Write-Host " Target Tenant : $TenantId" -ForegroundColor Cyan
Write-Host " AppId         : $AppId" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# ============================================================
# Generate and Open Admin Consent URL
# ============================================================
Write-Host "`n=== Microsoft Graph Admin Consent ===" -ForegroundColor Cyan

$consentUrl = "https://login.microsoftonline.com/$TenantId/v2.0/adminconsent?client_id=$AppId&redirect_uri=https://portal.azure.com&scope=.default"

Write-Host "`nConsent URL:" -ForegroundColor Yellow
Write-Host "  $consentUrl" -ForegroundColor White
Write-Host ""

if ($PSCmdlet.ShouldProcess("Tenant $TenantId", "Open admin consent browser")) {
    Write-Host "Opening browser..." -ForegroundColor Yellow
    Write-Host "Please sign in as a TENANT ADMIN and click ACCEPT." -ForegroundColor Yellow
    Write-Host ""
    
    Start-Process $consentUrl
    
    Write-Host "Press ENTER after you have completed the consent process..." -ForegroundColor Yellow
    Pause
}
else {
    Write-Host "WhatIf: Browser would be opened for admin consent." -ForegroundColor Yellow
}

# ============================================================
# Verify Consent (Optional)
# ============================================================
if ($VerifyConsent) {
    Write-Host "`n=== Verifying Consent ===" -ForegroundColor Cyan

    if (-not $ClientSecret) {
        Write-Host "ClientSecret is required for verification. Skipping." -ForegroundColor Yellow
    }
    else {
        try {
            $tokenBody = @{
                grant_type    = "client_credentials"
                client_id     = $AppId
                client_secret = $ClientSecret
                scope         = "https://graph.microsoft.com/.default"
            }

            $tokenResponse = Invoke-RestMethod -Method Post `
                -Uri "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token" `
                -ContentType "application/x-www-form-urlencoded" `
                -Body $tokenBody

            if ($tokenResponse.access_token) {
                Write-Host "✅ Consent verified! Token acquired successfully." -ForegroundColor Green
                
                # Test a simple Graph call
                $headers = @{ Authorization = "Bearer $($tokenResponse.access_token)" }
                
                $orgResponse = Invoke-RestMethod -Method Get `
                    -Uri "https://graph.microsoft.com/v1.0/organization" `
                    -Headers $headers
                
                Write-Host "  Tenant Name: $($orgResponse.value[0].displayName)" -ForegroundColor Green
            }
        }
        catch {
            Write-Host "❌ Consent verification failed!" -ForegroundColor Red
            Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
        }
    }
}

# ============================================================
# Summary
# ============================================================
Write-Host "`n============================================" -ForegroundColor Cyan
Write-Host " CONSENT UPDATE COMPLETED" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Tenant  : $TenantId"
Write-Host "AppId   : $AppId"
Write-Host ""
Write-Host "If consent was successful, the app now has updated permissions." -ForegroundColor Green