#!/usr/bin/env pwsh
# Microservices Deployment Script

$RG = "microservice"
$ENV = "managedEnvironment-microservice-bcb5"
$ACR = "sliitmicroregistry4645"

Write-Host "Setting up deployment environment..."
$ACR_USER = az acr credential show --name $ACR --query username -o tsv
$ACR_PASS = az acr credential show --name $ACR --query passwords[0].value -o tsv

Write-Host "Deploying Kafka..."
az containerapp create --name kafka --resource-group $RG --environment $ENV --image confluentinc/cp-kafka:7.6.0 --ingress internal --target-port 9092 --cpu 0.5 --memory 1.0Gi 2>&1

Write-Host "Deploying Order Service..."
az containerapp create --name order-service --resource-group $RG --environment $ENV --image "${ACR}.azurecr.io/order:v1" --registry-server "${ACR}.azurecr.io" --registry-username $ACR_USER --registry-password $ACR_PASS --ingress internal --target-port 8081 --cpu 0.5 --memory 1.0Gi 2>&1

Write-Host "Deploying Inventory Service..."
az containerapp create --name inventory-service --resource-group $RG --environment $ENV --image "${ACR}.azurecr.io/inventory:v1" --registry-server "${ACR}.azurecr.io" --registry-username $ACR_USER --registry-password $ACR_PASS --ingress internal --target-port 8082 --cpu 0.5 --memory 1.0Gi 2>&1

Write-Host "Deploying Notification Service..."
az containerapp create --name notification-service --resource-group $RG --environment $ENV --image "${ACR}.azurecr.io/notification:v1" --registry-server "${ACR}.azurecr.io" --registry-username $ACR_USER --registry-password $ACR_PASS --ingress internal --target-port 8083 --cpu 0.5 --memory 1.0Gi 2>&1

Write-Host "Deploying Gateway..."
az containerapp create --name gateway --resource-group $RG --environment $ENV --image "${ACR}.azurecr.io/gateway:v1" --registry-server "${ACR}.azurecr.io" --registry-username $ACR_USER --registry-password $ACR_PASS --ingress external --target-port 8080 --cpu 0.5 --memory 1.0Gi 2>&1

Write-Host "Waiting 30 seconds for services to initialize..."
Start-Sleep -Seconds 30

Write-Host "Listing all deployed container apps..."
az containerapp list --resource-group $RG --output table

Write-Host "Getting Gateway URL..."
$GATEWAY_FQDN = az containerapp show --name gateway --resource-group $RG --query properties.configuration.ingress.fqdn -o tsv 2>/dev/null
if ($GATEWAY_FQDN) {
    Write-Host "Gateway URL: https://$GATEWAY_FQDN"
}

Write-Host "Checking service statuses..."
$services = @("kafka","order-service","inventory-service","notification-service","gateway")
foreach ($svc in $services) {
    $state = az containerapp show --name $svc --resource-group $RG --query "properties.provisioningState" -o tsv 2>/dev/null
    Write-Host "$svc - Provisioning State: $state"
}
