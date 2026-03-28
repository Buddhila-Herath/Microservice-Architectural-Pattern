#!/usr/bin/env pwsh
# Comprehensive deployment script for all microservices

# Set environment variables
$RG = "microservice"
$ENV = "managedEnvironment-microservice-bcb5"
$ACR = "sliitmicroregistry4645"

Write-Host "========================================="
Write-Host "Microservices Deployment Script"
Write-Host "========================================="
Write-Host "Resource Group: $RG"
Write-Host "Environment: $ENV"
Write-Host "Registry: $ACR"

# Get ACR credentials
Write-Host "`n[*] Retrieving ACR credentials..."
$ACR_USER = $(az acr credential show --name $ACR --query username -o tsv)
$ACR_PASS = $(az acr credential show --name $ACR --query passwords[0].value -o tsv)

if ($ACR_USER) {
    Write-Host "✓ ACR credentials obtained"
}
else {
    Write-Host "✗ Failed to get ACR credentials"
    exit 1
}

# Task 8: Deploy Kafka
Write-Host "`n========================================="
Write-Host "Task 8: Deploy Kafka"
Write-Host "========================================="
try
{
    az containerapp create `
        --name kafka `
        --resource-group $RG `
        --environment $ENV `
        --image confluentinc/cp-kafka:7.6.0 `
        --ingress internal `
        --target-port 9092 `
        --cpu 0.5 `
        --memory 1.0Gi
    Write-Host "✓ Kafka deployment initiated"
}
catch
{
    Write-Host "⚠ Kafka already exists or deployment failed: $_"
}

# Task 9: Deploy Backend Services
Write-Host "`n========================================="
Write-Host "Task 9: Deploy Backend Services"
Write-Host "========================================="

# Deploy Order Service
Write-Host "`n[*] Deploying Order Service..."
try
{
    az containerapp create `
        --name order-service `
        --resource-group $RG `
        --environment $ENV `
        --image "${ACR}.azurecr.io/order:v1" `
        --registry-server "${ACR}.azurecr.io" `
        --registry-username $ACR_USER `
        --registry-password $ACR_PASS `
        --ingress internal `
        --target-port 8081 `
        --cpu 0.5 `
        --memory 1.0Gi
    Write-Host "✓ Order Service deployment initiated"
}
catch
{
    Write-Host "⚠ Order Service deployment failed: $_"
}

# Deploy Inventory Service
Write-Host "`n[*] Deploying Inventory Service..."
try
{
    az containerapp create `
        --name inventory-service `
        --resource-group $RG `
        --environment $ENV `
        --image "${ACR}.azurecr.io/inventory:v1" `
        --registry-server "${ACR}.azurecr.io" `
        --registry-username $ACR_USER `
        --registry-password $ACR_PASS `
        --ingress internal `
        --target-port 8082 `
        --cpu 0.5 `
        --memory 1.0Gi
    Write-Host "✓ Inventory Service deployment initiated"
}
catch
{
    Write-Host "⚠ Inventory Service deployment failed: $_"
}

# Deploy Notification Service
Write-Host "`n[*] Deploying Notification Service..."
try
{
    az containerapp create `
        --name notification-service `
        --resource-group $RG `
        --environment $ENV `
        --image "${ACR}.azurecr.io/notification:v1" `
        --registry-server "${ACR}.azurecr.io" `
        --registry-username $ACR_USER `
        --registry-password $ACR_PASS `
        --ingress internal `
        --target-port 8083 `
        --cpu 0.5 `
        --memory 1.0Gi
    Write-Host "✓ Notification Service deployment initiated"
}
catch
{
    Write-Host "⚠ Notification Service deployment failed: $_"
}

# Task 10: Deploy Gateway
Write-Host "`n========================================="
Write-Host "Task 10: Deploy Gateway"
Write-Host "========================================="
try
{
    az containerapp create `
        --name gateway `
        --resource-group $RG `
        --environment $ENV `
        --image "${ACR}.azurecr.io/gateway:v1" `
        --registry-server "${ACR}.azurecr.io" `
        --registry-username $ACR_USER `
        --registry-password $ACR_PASS `
        --ingress external `
        --target-port 8080 `
        --cpu 0.5 `
        --memory 1.0Gi
    Write-Host "✓ Gateway deployment initiated"
}
catch
{
    Write-Host "⚠ Gateway deployment failed: $_"
}

# Wait for deployments
Write-Host "`n========================================="
Write-Host "Waiting for deployments to complete..."
Write-Host "========================================="
Start-Sleep -Seconds 40

# Task 11: Get Gateway URL
Write-Host "`n========================================="
Write-Host "Task 11: Get Gateway URL"
Write-Host "========================================="
try
{
    $GATEWAY_FQDN = az containerapp show `
        --name gateway `
        --resource-group $RG `
        --query properties.configuration.ingress.fqdn `
        -o tsv
    
    if ($GATEWAY_FQDN)
    {
        $GATEWAY_URL = "https://$GATEWAY_FQDN"
        Write-Host "✓ Gateway URL retrieved"
        Write-Host "  URL: $GATEWAY_URL"
    }
}
catch
{
    Write-Host "⚠ Could not retrieve Gateway URL: $_"
}

# Task 12: Verify Deployment
Write-Host "`n========================================="
Write-Host "Task 12: Verify Deployment"
Write-Host "========================================="
Write-Host "`nAll Container Apps:"
az containerapp list `
    --resource-group $RG `
    --output table

# Verification Details
Write-Host "`n========================================="
Write-Host "Detailed Status Check"
Write-Host "========================================="

$services = @("kafka", "order-service", "inventory-service", "notification-service", "gateway")

foreach ($svc in $services) {
    Write-Host "`n[$svc]"
    $state = az containerapp show --name $svc --resource-group $RG --query "properties.provisioningState" -o tsv 2>/dev/null
    $running = az containerapp show --name $svc --resource-group $RG --query "properties.runningStatus" -o tsv 2>/dev/null
    
    Write-Host "  Provisioning State: $state"
    Write-Host "  Running Status: $running"
}

# Check for errors in logs
Write-Host "`n========================================="
Write-Host "Checking for deployment errors..."
Write-Host "========================================="

foreach ($svc in $services) {
    Write-Host "`nLogs for $svc (last 10 lines):"
    $logs = az containerapp logs show --name $svc --resource-group $RG --tail 10 2>/dev/null
    if ($logs) {
        Write-Host $logs
    } else {
        Write-Host "  No logs available yet (service may still be starting)"
    }
}

Write-Host "`n========================================="
Write-Host "Deployment script completed"
Write-Host "========================================="
