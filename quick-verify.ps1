powershell -NoProfile -ExecutionPolicy Bypass -Command {
$RG = "microservice"
$ENV = "managedEnvironment-microservice-bcb5"
$ACR = "sliitmicroregistry4645"

Write-Host "========================================="
Write-Host "DEPLOYMENT VERIFICATION"
Write-Host "========================================="

Write-Host "`n[1] ACR Credentials Check..."
$creds = az acr credential show --name $ACR
if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ ACR accessible"
} else {
    Write-Host "✗ ACR not accessible"
}

Write-Host "`n[2] Listing Container Apps..."
az containerapp list --resource-group $RG --output table

Write-Host "`n[3] Checking Kafka..."
az containerapp show --name kafka --resource-group $RG --query "properties.{provisioningState, runningStatus}" -o json

Write-Host "`n[4] Checking Order Service..."
az containerapp show --name order-service --resource-group $RG --query "properties.{provisioningState, runningStatus}" -o json

Write-Host "`n[5] Checking Inventory Service..."
az containerapp show --name inventory-service --resource-group $RG --query "properties.{provisioningState, runningStatus}" -o json

Write-Host "`n[6] Checking Notification Service..."
az containerapp show --name notification-service --resource-group $RG --query "properties.{provisioningState, runningStatus}" -o json

Write-Host "`n[7] Checking Gateway..."
az containerapp show --name gateway --resource-group $RG --query "properties.{provisioningState, runningStatus, fqdn:configuration.ingress.fqdn}" -o json

Write-Host "`n[8] Getting Gateway URL..."
$fqdn = az containerapp show --name gateway --resource-group $RG --query properties.configuration.ingress.fqdn -o tsv
if ($fqdn) {
    Write-Host "Gateway URL: https://$fqdn"
} else {
    Write-Host "Gateway FQDN not yet available"
}

Write-Host "`n========================================="
Write-Host "Verification Complete"
Write-Host "========================================="
}
