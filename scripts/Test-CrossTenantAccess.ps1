# ============================================================
# Test-CrossTenantAccess.ps1
# Tests Graph API (Users) and ARM API (Azure Resources)
# ============================================================

# === Configuration ===
$TenantBId     = "<TenantB-GUID>"
$AppId         = "<Your-App-Client-Id>"
$ClientSecret  = "<Your-App-Client-Secret>"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host " Cross-Tenant Access Test" -ForegroundColor Cyan
Write-Host " Tenant  : $TenantBId" -ForegroundColor Cyan
Write-Host " AppId   : $AppId" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# ============================================================
# TEST 1: Microsoft Graph API (Users)
# ============================================================
Write-Host "`n=== TEST 1: Microsoft Graph API ===" -ForegroundColor Cyan

try {
    $graphTokenBody = @{
        grant_type    = "client_credentials"
        client_id     = $AppId
        client_secret = $ClientSecret
        scope         = "https://graph.microsoft.com/.default"
    }

    $graphTokenResponse = Invoke-RestMethod -Method Post `
        -Uri "https://login.microsoftonline.com/$TenantBId/oauth2/v2.0/token" `
        -ContentType "application/x-www-form-urlencoded" `
        -Body $graphTokenBody

    $graphToken = $graphTokenResponse.access_token
    Write-Host "✅ Graph token acquired!" -ForegroundColor Green

    $graphHeaders = @{ Authorization = "Bearer $graphToken" }

    $usersResponse = Invoke-RestMethod -Method Get `
        -Uri "https://graph.microsoft.com/v1.0/users?`$top=10&`$select=displayName,userPrincipalName,mail" `
        -Headers $graphHeaders

    Write-Host "`n--- Users from Tenant B ---" -ForegroundColor Yellow
    $usersResponse.value | Format-Table displayName, userPrincipalName, mail -AutoSize

    Write-Host "✅ Graph API test PASSED!" -ForegroundColor Green
}
catch {
    Write-Host "❌ Graph API test FAILED!" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
}

# ============================================================
# TEST 2: Azure Resource Manager API (Subscriptions)
# ============================================================
Write-Host "`n=== TEST 2: Azure Resource Manager API ===" -ForegroundColor Cyan

try {
    $armTokenBody = @{
        grant_type    = "client_credentials"
        client_id     = $AppId
        client_secret = $ClientSecret
        scope         = "https://management.azure.com/.default"
    }

    $armTokenResponse = Invoke-RestMethod -Method Post `
        -Uri "https://login.microsoftonline.com/$TenantBId/oauth2/v2.0/token" `
        -ContentType "application/x-www-form-urlencoded" `
        -Body $armTokenBody

    $armToken = $armTokenResponse.access_token
    Write-Host "✅ ARM token acquired!" -ForegroundColor Green

    $armHeaders = @{ Authorization = "Bearer $armToken" }

    Write-Host "`n--- Subscriptions in Tenant B ---" -ForegroundColor Yellow

    $subscriptionsResponse = Invoke-RestMethod -Method Get `
        -Uri "https://management.azure.com/subscriptions?api-version=2022-12-01" `
        -Headers $armHeaders

    if ($subscriptionsResponse.value.Count -eq 0) {
        Write-Host "No subscriptions found (or no access)." -ForegroundColor Yellow
    }
    else {
        $subscriptionsResponse.value | Format-Table subscriptionId, displayName, state -AutoSize

        $firstSub = $subscriptionsResponse.value[0].subscriptionId
        Write-Host "`n--- Resource Groups in Subscription: $firstSub ---" -ForegroundColor Yellow

        $rgResponse = Invoke-RestMethod -Method Get `
            -Uri "https://management.azure.com/subscriptions/$firstSub/resourcegroups?api-version=2023-07-01" `
            -Headers $armHeaders

        if ($rgResponse.value.Count -eq 0) {
            Write-Host "No resource groups found." -ForegroundColor Yellow
        }
        else {
            $rgResponse.value | Select-Object name, location | Format-Table -AutoSize
        }

        Write-Host "`n--- Resources in Subscription (top 10) ---" -ForegroundColor Yellow

        $resourcesResponse = Invoke-RestMethod -Method Get `
            -Uri "https://management.azure.com/subscriptions/$firstSub/resources?api-version=2023-07-01&`$top=10" `
            -Headers $armHeaders

        if ($resourcesResponse.value.Count -eq 0) {
            Write-Host "No resources found." -ForegroundColor Yellow
        }
        else {
            $resourcesResponse.value | Select-Object name, type, location | Format-Table -AutoSize
        }
    }

    Write-Host "✅ ARM API test PASSED!" -ForegroundColor Green
}
catch {
    Write-Host "❌ ARM API test FAILED!" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
}

# ============================================================
# TEST 3: Defender for Cloud (Security Recommendations)
# ============================================================
Write-Host "`n=== TEST 3: Defender for Cloud API ===" -ForegroundColor Cyan

try {
    if ($subscriptionsResponse.value.Count -gt 0) {
        $firstSub = $subscriptionsResponse.value[0].subscriptionId

        Write-Host "`n--- Security Secure Score (Subscription: $firstSub) ---" -ForegroundColor Yellow

        $secureScoreResponse = Invoke-RestMethod -Method Get `
            -Uri "https://management.azure.com/subscriptions/$firstSub/providers/Microsoft.Security/secureScores?api-version=2020-01-01" `
            -Headers $armHeaders

        if ($secureScoreResponse.value.Count -eq 0) {
            Write-Host "No secure score data found." -ForegroundColor Yellow
        }
        else {
            $secureScoreResponse.value | ForEach-Object {
                Write-Host "  Score: $($_.properties.score.current) / $($_.properties.score.max) ($($_.properties.displayName))" -ForegroundColor Green
            }
        }

        Write-Host "`n--- Security Recommendations (top 5) ---" -ForegroundColor Yellow

        $recommendationsResponse = Invoke-RestMethod -Method Get `
            -Uri "https://management.azure.com/subscriptions/$firstSub/providers/Microsoft.Security/assessments?api-version=2021-06-01&`$top=5" `
            -Headers $armHeaders

        if ($recommendationsResponse.value.Count -eq 0) {
            Write-Host "No recommendations found." -ForegroundColor Yellow
        }
        else {
            
            Write-Host "Found $($recommendationsResponse.value.Count) recommendations" -ForegroundColor Green
            
        }

        Write-Host "`n✅ Defender for Cloud test PASSED!" -ForegroundColor Green
    }
    else {
        Write-Host "Skipped - No subscriptions available." -ForegroundColor Yellow
    }
}
catch {
    Write-Host "❌ Defender for Cloud test FAILED!" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
}