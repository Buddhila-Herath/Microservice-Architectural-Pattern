@echo off
REM Task 13 - Test API

setlocal enabledelayedexpansion

set RG=microservice

echo =========================================
echo Task 13 - Test API
echo =========================================

REM Get Gateway FQDN
for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group %RG% --query properties.configuration.ingress.fqdn -o tsv') do set GATEWAY_FQDN=%%a

if "%GATEWAY_FQDN%"=="" (
    echo Gateway FQDN not available
    echo Checking gateway status...
    az containerapp show --name gateway --resource-group %RG% --query "properties.{provisioningState, runningStatus}" -o json
    exit /b 1
)

set GATEWAY_URL=https://!GATEWAY_FQDN!
echo Gateway URL: !GATEWAY_URL!

REM Test health endpoint
echo.
echo Testing health endpoint...
curl -k -X GET "!GATEWAY_URL!/actuator/health"

REM Test Order Creation API
echo.
echo.
echo Testing Order API...
echo POST !GATEWAY_URL!/orders

curl -k -X POST "!GATEWAY_URL!/orders" ^
  -H "Content-Type: application/json" ^
  -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}"

echo.
echo.
echo =========================================
echo Task 13 - Test completed
echo =========================================

endlocal
