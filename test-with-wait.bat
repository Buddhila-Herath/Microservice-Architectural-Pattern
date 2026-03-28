@echo off
setlocal enabledelayedexpansion

echo =========================================
echo Task 13 - API Test (with wait for Kafka)
echo =========================================
echo.

echo [Step 1] Getting Gateway FQDN...
for /f "tokens=*" %%a in ('powershell -Command "az containerapp show --name gateway --resource-group microservice --query properties.configuration.ingress.fqdn -o tsv"') do set GATEWAY_FQDN=%%a

set GATEWAY_URL=https://!GATEWAY_FQDN!
echo Gateway URL: !GATEWAY_URL!
echo.

echo [Step 2] Checking if services are ready...
for /f "tokens=*" %%a in ('powershell -Command "az containerapp show --name order-service --resource-group microservice --query properties.runningStatus -o tsv"') do set OS_STATUS=%%a
echo Order Service Status: !OS_STATUS!
echo.

if "!OS_STATUS!"=="Running" (
    echo [Step 3] Services are ready. Testing API...
    echo.
    echo Making POST request to: !GATEWAY_URL!/orders
    echo Payload: {"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}
    echo.
    
    curl -v -k -X POST "!GATEWAY_URL!/orders" ^
      -H "Content-Type: application/json" ^
      -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}"
    
    echo.
    echo HTTP request completed.
) else (
    echo Order Service is not yet running. Current status: !OS_STATUS!
    echo This is normal if just deployed. Your Kafka instance is initializing.
    echo Please wait 5-10 minutes and try again.
)

echo.
echo =========================================
echo Test Complete
echo =========================================
