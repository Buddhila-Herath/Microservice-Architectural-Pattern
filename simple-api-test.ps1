powershell -NoProfile -ExecutionPolicy Bypass -Command {

$RG = "microservice"

Write-Host "========================================="
Write-Host "Task 13 - Test API"
Write-Host "========================================="

# Get Gateway FQDN
Write-Host "`nRetrieving Gateway URL..."
$GATEWAY_FQDN = az containerapp show --name gateway --resource-group $RG --query "properties.configuration.ingress.fqdn" -o tsv

if (-not $GATEWAY_FQDN -or $GATEWAY_FQDN.Length -eq 0) {
    Write-Host "✗ Gateway FQDN not available"
    Write-Host "Checking gateway status..."
    az containerapp show --name gateway --resource-group $RG --query "properties.{provisioningState, runningStatus}" -o json
    exit 1
}

$GATEWAY_URL = "https://$GATEWAY_FQDN"
Write-Host "✓ Gateway URL: $GATEWAY_URL"

# Test health endpoint
Write-Host "`nTesting health endpoint..."
try {
    Invoke-RestMethod -Uri "$GATEWAY_URL/actuator/health" -SkipCertificateCheck -TimeoutSec 10 | ConvertTo-Json | Write-Host
    Write-Host "✓ Health check passed"
} catch {
    Write-Host "⚠ Health check failed: $($_.Exception.Message)"
}

# Test Order Creation API
Write-Host "`nTesting Order API..."
Write-Host "POST $GATEWAY_URL/orders"

$payload = '{"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}'

try {
    $result = Invoke-RestMethod -Uri "$GATEWAY_URL/orders" -Method Post -ContentType "application/json" -Body $payload -SkipCertificateCheck -TimeoutSec 30
    Write-Host "✓ API REQUEST SUCCESSFUL!"
    Write-Host "Response:"
    $result | ConvertTo-Json | Write-Host
} catch {
    $ex = $_.Exception
    Write-Host "✗ API REQUEST FAILED"
    Write-Host "Error: $($ex.Message)"
    
    if ($ex.Response) {
        Write-Host "HTTP Status: $($ex.Response.StatusCode)"
        Write-Host "Response Body:"
        $stream = $ex.Response.GetResponseStream()
        $reader = New-Object System.IO.StreamReader($stream)
        Write-Host $reader.ReadToEnd()
    }
}

Write-Host "`n========================================="
Write-Host "Test completed"
Write-Host "========================================="

}
