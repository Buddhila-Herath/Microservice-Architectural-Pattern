# MICROSERVICES DEPLOYMENT - STEP-BY-STEP GUIDE

## Environment Variables (Run These First)
```powershell
$RG = "microservice"
$LOC = "westus2"
$ENV = "managedEnvironment-microservice-bcb5"
$ACR = "sliitmicroregistry4645"
$TAG = "v1"

# Get ACR Credentials
$ACR_USER = $(az acr credential show --name $ACR --query username -o tsv)
$ACR_PASS = $(az acr credential show --name $ACR --query passwords[0].value -o tsv)

Write-Host "Environment ready: ACR=$ACR, RG=$RG, ENV=$ENV"
```

## TASK 8 - Deploy Kafka

```powershell
az containerapp create `
  --name kafka `
  --resource-group $RG `
  --environment $ENV `
  --image confluentinc/cp-kafka:7.6.0 `
  --ingress internal `
  --target-port 9092 `
  --cpu 0.5 `
  --memory 1.0Gi
```

**Expected:**
- Command returns container app ID
- Status: "Running" or "Provisioning"

**If Error - ImagePullBackOff:**
```powershell
az containerapp logs show --name kafka --resource-group $RG
```

## TASK 9 - Deploy Backend Services

### Deploy Order Service
```powershell
az containerapp create `
  --name order-service `
  --resource-group $RG `
  --environment $ENV `
  --image "${ACR}.azurecr.io/order:${TAG}" `
  --registry-server "${ACR}.azurecr.io" `
  --registry-username $ACR_USER `
  --registry-password $ACR_PASS `
  --ingress internal `
  --target-port 8081 `
  --cpu 0.5 `
  --memory 1.0Gi
```

### Deploy Inventory Service
```powershell
az containerapp create `
  --name inventory-service `
  --resource-group $RG `
  --environment $ENV `
  --image "${ACR}.azurecr.io/inventory:${TAG}" `
  --registry-server "${ACR}.azurecr.io" `
  --registry-username $ACR_USER `
  --registry-password $ACR_PASS `
  --ingress internal `
  --target-port 8082 `
  --cpu 0.5 `
  --memory 1.0Gi
```

### Deploy Notification Service
```powershell
az containerapp create `
  --name notification-service `
  --resource-group $RG `
  --environment $ENV `
  --image "${ACR}.azurecr.io/notification:${TAG}" `
  --registry-server "${ACR}.azurecr.io" `
  --registry-username $ACR_USER `
  --registry-password $ACR_PASS `
  --ingress internal `
  --target-port 8083 `
  --cpu 0.5 `
  --memory 1.0Gi
```

## TASK 10 - Deploy Gateway
```powershell
az containerapp create `
  --name gateway `
  --resource-group $RG `
  --environment $ENV `
  --image "${ACR}.azurecr.io/gateway:${TAG}" `
  --registry-server "${ACR}.azurecr.io" `
  --registry-username $ACR_USER `
  --registry-password $ACR_PASS `
  --ingress external `
  --target-port 8080 `
  --cpu 0.5 `
  --memory 1.0Gi
```

## TASK 11 - Get Gateway URL
```powershell
$GATEWAY_FQDN = az containerapp show `
  --name gateway `
  --resource-group $RG `
  --query properties.configuration.ingress.fqdn `
  -o tsv

$GATEWAY_URL = "https://$GATEWAY_FQDN"
Write-Host "Gateway URL: $GATEWAY_URL"
```

## TASK 12 - Verify Deployment

### List All Container Apps
```powershell
az containerapp list --resource-group $RG --output table
```

### Check Individual Service Status
```powershell
# Check Kafka
az containerapp show --name kafka --resource-group $RG `
  --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}"

# Check Order Service
az containerapp show --name order-service --resource-group $RG `
  --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}"

# Check Inventory Service
az containerapp show --name inventory-service --resource-group $RG `
  --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}"

# Check Notification Service
az containerapp show --name notification-service --resource-group $RG `
  --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}"

# Check Gateway
az containerapp show --name gateway --resource-group $RG `
  --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus, fqdn: configuration.ingress.fqdn}"
```

## ERROR CHECKING & FIXING

### Check for Image Pull Failures
```powershell
# For each service, check logs for "ImagePullBackOff"
az containerapp logs show --name kafka --resource-group $RG

# If ImagePullBackOff appears:
# 1. Verify ACR credentials
az acr credential show --name $ACR

# 2. Verify image exists in ACR
az acr repository list --name $ACR

# 3. Verify image tag exists
az acr repository show-tags --name $ACR --repository order
az acr repository show-tags --name $ACR --repository inventory
az acr repository show-tags --name $ACR --repository notification
az acr repository show-tags --name $ACR --repository gateway
```

### Check Registry Authentication
```powershell
# Verify ACR is accessible
az acr show --name $ACR

# Test ACR login
az acr login --name $ACR

# Verify credentials
$ACR_USER = az acr credential show --name $ACR --query username -o tsv
$ACR_PASS = az acr credential show --name $ACR --query passwords[0].value -o tsv
Write-Host "ACR User: $ACR_USER"
```

### Check Port Configuration
```powershell
# Verify each service is using correct port:
# Kafka: 9092
# Order: 8081
# Inventory: 8082
# Notification: 8083
# Gateway: 8080

az containerapp show --name order-service --resource-group $RG `
  --query "properties.template.containers[0].env" -o json

# Look for SPRING_APPLICATION_JSON or PORT environment variables
```

### Check Kafka Connectivity
```powershell
# Check backend service logs for Kafka connection errors
az containerapp logs show --name order-service --resource-group $RG --tail 50

# Look for:
# - "KafkaProducerConfig"
# - "bootstrap.servers"
# - "ConnectionRefused"
# - "kafka-0"
```

### Verify Ingress Configuration
```powershell
# Gateway should have external ingress (has FQDN)
az containerapp show --name gateway --resource-group $RG `
  --query "properties.configuration.ingress" -o json

# Backend services should have internal ingress (no FQDN)
az containerapp show --name order-service --resource-group $RG `
  --query "properties.configuration.ingress" -o json
```

## MONITORING & TROUBLESHOOTING

### View Real-time Logs
```powershell
# Follow logs for a service
az containerapp logs show --name order-service --resource-group $RG --follow

# Get last N lines
az containerapp logs show --name order-service --resource-group $RG --tail 100
```

### Wait for Deployment to Complete
```powershell
# Check provisioning status periodically
for ($i = 0; $i -lt 10; $i++) {
    Write-Host "Check #$i"
    az containerapp list --resource-group $RG --output table
    Start-Sleep -Seconds 30
}
```

### Restart a Failed Service
```powershell
# If a service fails, you might need to delete and redeploy
az containerapp delete --name order-service --resource-group $RG --yes

# Then rerun the deployment command
```

## SUCCESS INDICATORS

✓ All container apps show `provisioningState: "Succeeded"`
✓ All container apps show `runningStatus: "Running"`
✓ Gateway shows `FQDN` value
✓ No "ImagePullBackOff" errors in logs
✓ No "ConnectionRefused" errors for Kafka
✓ Backend services can resolve each other by name
✓ Gateway is accessible at the provided FQDN

## TYPICAL DEPLOYMENT TIME

- Kafka: 2-3 minutes
- Backend Services: 3-5 minutes each (usually in parallel)
- Gateway: 2-3 minutes
- **Total: 10-20 minutes for all services to be fully running**
