# Comprehensive Deployment Verification and Error Fixing Script

$RG = "microservice"
$ENV = "managedEnvironment-microservice-bcb5"
$ACR = "sliitmicroregistry4645"

Write-Output "========================================="
Write-Output "DEPLOYMENT VERIFICATION AND ERROR FIXING"
Write-Output "========================================="

# Step 1: Verify ACR credentials
Write-Output "`n[Step 1] Verifying ACR Credentials..."
Write-Output "Running: az acr credential show --name $ACR"
try {
    $creds = az acr credential show --name $ACR -o json | ConvertFrom-Json
    Write-Output "✓ ACR credentials available"
    Write-Output "  Username: $($creds.username)"
}
catch {
    Write-Output "✗ Failed to get ACR credentials: $_"
}

# Step 2: List existing container apps
Write-Output "`n[Step 2] Listing existing Container Apps..."
Write-Output "Running: az containerapp list --resource-group $RG"
try {
    $apps = az containerapp list --resource-group $RG -o json | ConvertFrom-Json
    Write-Output "Found $($apps.Count) container app(s)"
    $apps | ForEach-Object { Write-Output "  - $($_.name)" }
}
catch {
    Write-Output "✗ Failed to list container apps: $_"
}

# Step 3: Check each service status
Write-Output "`n[Step 3] Checking Individual Service Status..."
$services = @("kafka", "order-service", "inventory-service", "notification-service", "gateway")

foreach ($svc in $services) {
    Write-Output "`n--- $svc ---"
    Write-Output "Running: az containerapp show --name $svc --resource-group $RG"
    try {
        $appInfo = az containerapp show --name $svc --resource-group $RG -o json | ConvertFrom-Json
        Write-Output "  Provisioning State: $($appInfo.properties.provisioningState)"
        Write-Output "  Running Status: $($appInfo.properties.runningStatus)"
        
        # Check for image pull issues
        if ($appInfo.properties.provisioningState -like "*Failed*") {
            Write-Output "  ⚠ PROVISIONING FAILED - Checking logs..."
            $logs = az containerapp logs show --name $svc --resource-group $RG --tail 20 2>&1
            if ($logs) {
                Write-Output "  Logs: $logs"
            }
        }
    }
    catch {
        Write-Output "  ✗ Service not found or error: $_"
    }
}

# Step 4: Check for image pull failures
Write-Output "`n[Step 4] Checking for Image Pull Failures..."
foreach ($svc in $services) {
    Write-Output "`nChecking logs for $svc..."
    try {
        $logs = az containerapp logs show --name $svc --resource-group $RG --tail 10 2>&1
        if ($logs -like "*ImagePullBackOff*" -or $logs -like "*Failed to download*") {
            Write-Output "  ✗ IMAGE PULL FAILURE DETECTED!"
            Write-Output "  Logs: $logs"
        }
        elseif ($logs) {
            Write-Output "  ✓ Logs retrieved (no pull failures)"
        }
    }
    catch {
        # Service may not have logs yet if still provisioning
        Write-Output "  ⓘ No logs available yet (service may still be initializing)"
    }
}

# Step 5: Verify Registry Authentication
Write-Output "`n[Step 5] Verifying Registry Authentication..."
try {
    $acrInfo = az acr show --name $ACR -o json | ConvertFrom-Json
    Write-Output "  Registry: $($acrInfo.name)"
    Write-Output "  Login Server: $($acrInfo.loginServer)"
    Write-Output "  Admin Enabled: $($acrInfo.adminUserEnabled)"
    Write-Output "✓ Registry is accessible"
}
catch {
    Write-Output "✗ Failed to verify registry: $_"
}

# Step 6: Verify Images in ACR
Write-Output "`n[Step 6] Verifying Images in ACR..."
try {
    $repos = az acr repository list --name $ACR -o json | ConvertFrom-Json
    Write-Output "Repositories in ACR:"
    $repos | ForEach-Object { Write-Output "  - $_" }
}
catch {
    Write-Output "✗ Failed to list repositories: $_"
}

# Step 7: Get Gateway URL
Write-Output "`n[Step 7] Getting Gateway URL..."
try {
    $fqdn = az containerapp show --name gateway --resource-group $RG --query properties.configuration.ingress.fqdn -o tsv 2>/dev/null
    if ($fqdn) {
        Write-Output "✓ Gateway FQDN: $fqdn"
        Write-Output "  Full URL: https://$fqdn"
    }
    else {
        Write-Output "⚠ Gateway FQDN not yet available (still provisioning)"
    }
}
catch {
    Write-Output "✗ Could not get Gateway URL: $_"
}

# Step 8: Summary and Recommendations
Write-Output "`n========================================="
Write-Output "SUMMARY AND RECOMMENDATIONS"
Write-Output "========================================="
Write-Output "`nIf services are not running:"
Write-Output "1. Wait 2-5 minutes for all services to fully provision"
Write-Output "2. Check logs for image pull errors"
Write-Output "3. Verify ACR credentials are correct"
Write-Output "4. Ensure --target-port matches app's listening port:"
Write-Output "   - Kafka: 9092"
Write-Output "   - Services: 8081-8083"
Write-Output "   - Gateway: 8080"
Write-Output "5. Verify ingress settings:"
Write-Output "   - Gateway: external"
Write-Output "   - Services: internal"

Write-Output "`n========================================="
Write-Output "Verification Complete"
Write-Output "========================================="
