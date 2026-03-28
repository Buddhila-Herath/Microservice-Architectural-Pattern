@echo off
setlocal enabledelayedexpansion

set RG=microservice
set WAIT_COUNTER=0

:check_status
cls
echo =========================================
echo Task 13 - API Test Status
echo =========================================
echo.
echo Check #%WAIT_COUNTER%

REM Get service statuses
for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group %RG% --query properties.configuration.ingress.fqdn -o tsv 2^>nul') do set GATEWAY_FQDN=%%a

echo Gateway FQDN: !GATEWAY_FQDN!
echo.

for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group %RG% --query properties.provisioningState -o tsv 2^>nul') do set GW_STATE=%%a
for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group %RG% --query properties.runningStatus -o tsv 2^>nul') do set GW_RUNNING=%%a
for /f "tokens=*" %%a in ('az containerapp show --name order-service --resource-group %RG% --query properties.provisioningState -o tsv 2^>nul') do set OS_STATE=%%a
for /f "tokens=*" %%a in ('az containerapp show --name order-service --resource-group %RG% --query properties.runningStatus -o tsv 2^>nul') do set OS_RUNNING=%%a
for /f "tokens=*" %%a in ('az containerapp show --name kafka --resource-group %RG% --query properties.provisioningState -o tsv 2^>nul') do set KF_STATE=%%a
for /f "tokens=*" %%a in ('az containerapp show --name kafka --resource-group %RG% --query properties.runningStatus -o tsv 2^>nul') do set KF_RUNNING=%%a

echo Services Status:
echo   Gateway:     !GW_STATE! - !GW_RUNNING!
echo   Order-Svc:   !OS_STATE! - !OS_RUNNING!
echo   Kafka:       !KF_STATE! - !KF_RUNNING!
echo.

if "!GW_STATE!"=="Succeeded" (
    if "!GW_RUNNING!"=="Running" (
        echo Test 1: Health Check
        curl -s -k "https://!GATEWAY_FQDN!/actuator/health"
        echo.
        echo.
        echo Test 2: Create Order
        echo Sending POST to https://!GATEWAY_FQDN!/orders
        echo Payload: {"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}
        echo Response:
        curl -s -k -X POST "https://!GATEWAY_FQDN!/orders" ^
          -H "Content-Type: application/json" ^
          -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}" ^
          -w "\nHTTP Status: %%{http_code}\n"
        echo.
        echo TEST COMPLETED
        exit /b 0
    ) else (
        echo Gateway not yet running. Waiting...
        set /a WAIT_COUNTER=!WAIT_COUNTER!+1
        if !WAIT_COUNTER! lss 20 (
            timeout /t 15
            goto check_status
        ) else (
            echo Timeout waiting for gateway
            exit /b 1
        )
    )
) else (
    echo Gateway not yet fully provisioned. Waiting...
    set /a WAIT_COUNTER=!WAIT_COUNTER!+1
    if !WAIT_COUNTER! lss 20 (
        timeout /t 15
        goto check_status
    ) else (
        echo Timeout waiting for gateway provisioning
        exit /b 1
    )
)

endlocal
