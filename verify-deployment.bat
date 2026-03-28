@echo off
REM Deployment verification script

echo.
echo ========================================
echo Checking Container Apps Status
echo ========================================
echo.

REM List all container apps
az containerapp list --resource-group microservice --output table

echo.
echo ========================================
echo Checking Kafka Service
echo ========================================
echo.
az containerapp show --name kafka --resource-group microservice --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}" -o json

echo.
echo ========================================
echo Checking Order Service
echo ========================================
echo.
az containerapp show --name order-service --resource-group microservice --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}" -o json

echo.
echo ========================================
echo Checking Inventory Service
echo ========================================
echo.
az containerapp show --name inventory-service --resource-group microservice --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}" -o json

echo.
echo ========================================
echo Checking Notification Service
echo ========================================
echo.
az containerapp show --name notification-service --resource-group microservice --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus}" -o json

echo.
echo ========================================
echo Checking Gateway Service
echo ========================================
echo.
az containerapp show --name gateway --resource-group microservice --query "properties.{name: name, provisioningState: provisioningState, runningStatus: runningStatus, fqdn: configuration.ingress.fqdn}" -o json

echo.
echo ========================================
echo Getting Gateway URL
echo ========================================
echo.
for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group microservice --query properties.configuration.ingress.fqdn -o tsv') do set GATEWAY_FQDN=%%a
echo Gateway FQDN: %GATEWAY_FQDN%
if not "%GATEWAY_FQDN%"=="" (
    echo Gateway URL: https://%GATEWAY_FQDN%
)

echo.
echo Verification Complete
