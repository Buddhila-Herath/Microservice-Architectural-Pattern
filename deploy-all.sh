#!/bin/bash
# Simple deployment script

RG="microservice"
ENV="managedEnvironment-microservice-bcb5"
ACR="sliitmicroregistry4645"

echo "========================================="
echo "Retrieving ACR Credentials..."
ACR_USER=$(az acr credential show --name $ACR --query username -o tsv)
ACR_PASS=$(az acr credential show --name $ACR --query passwords[0].value -o tsv)
echo "✓ Credentials obtained"

echo ""
echo "========================================="
echo "Task 8: Deploying Kafka..."
az containerapp create \
  --name kafka \
  --resource-group $RG \
  --environment $ENV \
  --image confluentinc/cp-kafka:7.6.0 \
  --ingress internal \
  --target-port 9092 \
  --cpu 0.5 \
  --memory 1.0Gi
echo "✓ Kafka deployment initiated"

echo ""
echo "========================================="
echo "Task 9: Deploying Backend Services..."

echo "Deploying Order Service..."
az containerapp create \
  --name order-service \
  --resource-group $RG \
  --environment $ENV \
  --image "${ACR}.azurecr.io/order:v1" \
  --registry-server "${ACR}.azurecr.io" \
  --registry-username $ACR_USER \
  --registry-password $ACR_PASS \
  --ingress internal \
  --target-port 8081 \
  --cpu 0.5 \
  --memory 1.0Gi
echo "✓ Order Service deployment initiated"

echo ""
echo "Deploying Inventory Service..."
az containerapp create \
  --name inventory-service \
  --resource-group $RG \
  --environment $ENV \
  --image "${ACR}.azurecr.io/inventory:v1" \
  --registry-server "${ACR}.azurecr.io" \
  --registry-username $ACR_USER \
  --registry-password $ACR_PASS \
  --ingress internal \
  --target-port 8082 \
  --cpu 0.5 \
  --memory 1.0Gi
echo "✓ Inventory Service deployment initiated"

echo ""
echo "Deploying Notification Service..."
az containerapp create \
  --name notification-service \
  --resource-group $RG \
  --environment $ENV \
  --image "${ACR}.azurecr.io/notification:v1" \
  --registry-server "${ACR}.azurecr.io" \
  --registry-username $ACR_USER \
  --registry-password $ACR_PASS \
  --ingress internal \
  --target-port 8083 \
  --cpu 0.5 \
  --memory 1.0Gi
echo "✓ Notification Service deployment initiated"

echo ""
echo "========================================="
echo "Task 10: Deploying Gateway..."
az containerapp create \
  --name gateway \
  --resource-group $RG \
  --environment $ENV \
  --image "${ACR}.azurecr.io/gateway:v1" \
  --registry-server "${ACR}.azurecr.io" \
  --registry-username $ACR_USER \
  --registry-password $ACR_PASS \
  --ingress external \
  --target-port 8080 \
  --cpu 0.5 \
  --memory 1.0Gi
echo "✓ Gateway deployment initiated"

echo ""
echo "========================================="
echo "Waiting for deployments to initialize (30 seconds)..."
sleep 30

echo ""
echo "========================================="
echo "Task 11: Getting Gateway URL..."
GATEWAY_FQDN=$(az containerapp show --name gateway --resource-group $RG --query properties.configuration.ingress.fqdn -o tsv 2>/dev/null)
if [ ! -z "$GATEWAY_FQDN" ]; then
    echo "✓ Gateway FQDN: $GATEWAY_FQDN"
    echo "  Full URL: https://$GATEWAY_FQDN"
else
    echo "⚠ Gateway FQDN not yet generated (may need more time)"
fi

echo ""
echo "========================================="
echo "Task 12: Listing All Container Apps..."
az containerapp list --resource-group $RG --output table

echo ""
echo "========================================="
echo "Checking Service Status..."
for service in kafka order-service inventory-service notification-service gateway; do
    state=$(az containerapp show --name $service --resource-group $RG --query "properties.provisioningState" -o tsv 2>/dev/null)
    running=$(az containerapp show --name $service --resource-group $RG --query "properties.runningStatus" -o tsv 2>/dev/null)
    echo "$service - Provisioning: $state, Running: $running"
done

echo ""
echo "========================================="
echo "Deployment script completed!"
echo "Note: Services may take 5-10 minutes to fully initialize"
echo "========================================="
