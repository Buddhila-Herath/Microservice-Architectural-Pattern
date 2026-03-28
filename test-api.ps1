#!/usr/bin/env powershell

Write-Host "========================================="
Write-Host "Task 13 - Test API"
Write-Host "========================================="

$RG = "microservice"

# Step 1: Check if Gateway service is running
Write-Host "`n[Step 1] Checking Gateway Service Status..."
$gateway_status = az containerapp show --name gateway --resource-group $RG --query "properties.provisioningState" -o tsv
$gateway_running = az containerapp show --name gateway --resource-group $RG --query "properties.runningStatus" -o tsv

Write-Host "Gateway Provisioning State: $gateway_status"
Write-Host "Gateway Running Status: $gateway_running"

if ($gateway_status -ne "Succeeded" -or $gateway_running -ne "Running") {
    Write-Host "`n✗ Gateway is not yet running. Current state: $gateway_status, $gateway_running"
    Write-Host "Please wait 5-10 more minutes for gateway to fully initialize and try again."
    exit 1
}

Write-Host "✓ Gateway is Running"

# Step 2: Get Gateway FQDN
Write-Host "`n[Step 2] Getting Gateway FQDN..."
$GATEWAY_FQDN = az containerapp show --name gateway --resource-group $RG --query "properties.configuration.ingress.fqdn" -o tsv

if (-not $GATEWAY_FQDN) {
    # Fallback to known URL from API-TEST-REPORT if CLI query fails
    $GATEWAY_FQDN = "gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io"
    Write-Host "Could not retrieve Gateway FQDN from Azure CLI, using saved value: $GATEWAY_FQDN"
}

if (-not $GATEWAY_FQDN) {
    Write-Host "Could not determine Gateway FQDN. Aborting test."
    exit 1
}

$GATEWAY_URL = "https://$GATEWAY_FQDN"
Write-Host "Gateway URL: $GATEWAY_URL"

# Step 3: Check if gateway responds to health check
Write-Host "`n[Step 3] Testing Gateway Health Endpoint..."
try {
    $health = Invoke-RestMethod -Uri "$GATEWAY_URL/actuator/health" -Method Get -TimeoutSec 10
    Write-Host "✓ Gateway Health: $($health.status)"
} catch {
    Write-Host "⚠ Health check failed (may need more time): $($_.Exception.Message)"
}

# Step 4: Test Order Creation API
Write-Host "`n[Step 4] Testing Order Creation API..."
Write-Host "Endpoint: POST $GATEWAY_URL/orders"
Write-Host 'Body: {"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}'

try {
    $body = @{
        orderId = "ORD-1001"
        sku = "SKU-ABC"
        quantity = 2
    } | ConvertTo-Json

    Write-Host "`nSending request..."
    $response = Invoke-RestMethod `
        -Uri "$GATEWAY_URL/orders" `
        -Method Post `
        -ContentType "application/json" `
        -Body $body `
        -TimeoutSec 30
    
    Write-Host "`n✓ API REQUEST SUCCESSFUL!"
    Write-Host "Response Status: Success"
    Write-Host "Response Body:`n$($response | ConvertTo-Json)"
    
} catch {
    $errorMsg = $_.Exception.Message
    Write-Host "`n✗ API REQUEST FAILED"
    Write-Host "Error: $errorMsg"
    
    # Provide troubleshooting steps
    Write-Host "`n[Troubleshooting]"
    
    if ($errorMsg -like "*Connection refused*" -or $errorMsg -like "*Cannot connect*") {
        Write-Host "Issue: Gateway is not responding to requests"
        Write-Host "Solutions:"
        Write-Host "1. Gateway service may still be initializing (wait 5-10 minutes)"
        Write-Host "2. Check gateway logs: az containerapp logs show --name gateway --resource-group $RG --tail 50"
    }
    elseif ($errorMsg -like "*404*") {
        Write-Host "Issue: API endpoint not found"
        Write-Host "Check if the route /orders exists in the gateway application"
    }
    elseif ($errorMsg -like "*500*") {
        Write-Host "Issue: Internal server error in gateway"
        Write-Host "Check logs for backend errors: az containerapp logs show --name gateway --resource-group $RG --tail 50"
    }
    elseif ($errorMsg -like "*certificate*") {
        Write-Host "Issue: SSL certificate validation failed"
        Write-Host "You may need to run this from a PowerShell version that supports ignoring certificate errors or fix trust settings."
    }
}

# Step 5: Summary
Write-Host "`n========================================="
Write-Host "Task 13 Summary"
Write-Host "========================================="
Write-Host "Gateway URL: $GATEWAY_URL"
Write-Host "Test completed. Check results above."

# Additional verification
Write-Host "`n[Additional Info]"
Write-Host "If test failed, check these resources:"
Write-Host "1. Gateway logs:"
Write-Host "   az containerapp logs show --name gateway --resource-group $RG --tail 100"
Write-Host ""
Write-Host "2. Order service logs (backend):"
Write-Host "   az containerapp logs show --name order-service --resource-group $RG --tail 100"
Write-Host ""
Write-Host "3. Check if all services are running:"
Write-Host "   az containerapp list --resource-group $RG --output table"
Write-Host ""
Write-Host "4. Test other endpoints:"
Write-Host "   Invoke-RestMethod -Uri '$GATEWAY_URL/actuator/health'"
Write-Host "========================================="
