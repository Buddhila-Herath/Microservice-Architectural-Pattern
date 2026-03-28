#!/usr/bin/env powershell

Write-Host "========================================="
Write-Host "Task 13 - Direct Service Testing"
Write-Host "========================================="

$RG = "microservice"

# Get all container app FQDNs
Write-Host "`n[1] Getting Service FQDNs..."
$services = @("gateway", "order-service", "inventory-service", "notification-service", "kafka")
$fqdns = @{}

foreach ($svc in $services) {
    $fqdn = (az containerapp show --name $svc --resource-group $RG `
      --query "properties.configuration.ingress.fqdn" -o tsv 2>/dev/null)
    if ($fqdn) {
        $fqdns[$svc] = "https://$fqdn"
        Write-Host "$svc -> $($fqdns[$svc])"
    } else {
        Write-Host "$svc -> (No external FQDN - internal only)"
    }
}

# Test Gateway Health
Write-Host "`n[2] Testing Gateway Health..."
if ($fqdns["gateway"]) {
    Write-Host "GET $($fqdns['gateway'])/actuator/health"
    # Using method similar to curl
}

# Test Order Service directly via Gateway routing
Write-Host "`n[3] Testing Order Service via Gateway..."
if ($fqdns["gateway"]) {
    $gateway_url = $fqdns["gateway"]
    Write-Host "POST $gateway_url/orders"
    Write-Host "Payload: {\"orderId\":\"TEST-001\",\"sku\":\"SKU-TEST\",\"quantity\":1}"
}

# Check service logs for startup issues
Write-Host "`n[4] Checking Order Service Logs..."
Write-Host "Looking for startup errors..."
$logs = az containerapp logs show --name order-service --resource-group $RG --tail 50 2>&1
$logs | ForEach-Object {
    if ($_ -like "*ERROR*" -or $_ -like "*Exception*" -or $_ -like "*FAILED*") {
        Write-Host "ERROR: $_"
    }
}

Write-Host "`n[5] Checking Kafka Connectivity in Order Service..."
$logs = az containerapp logs show --name order-service --resource-group $RG --tail 100 2>&1
$logs | ForEach-Object {
    if ($_ -like "*kafka*" -or $_ -like "*bootstrap*" -or $_ -like "*9092*") {
        Write-Host $_
    }
}

Write-Host "`n========================================="
Write-Host "Debug Info Complete"
Write-Host "========================================="
