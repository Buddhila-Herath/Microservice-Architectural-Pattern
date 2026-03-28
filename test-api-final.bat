@echo off
setlocal enabledelayedexpansion

set RG=microservice

echo =========================================
echo Task 13 - API Test with Response Capture
echo =========================================
echo.

REM Get Gateway FQDN
for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group %RG% --query properties.configuration.ingress.fqdn -o tsv') do set GATEWAY_FQDN=%%a

set GATEWAY_URL=https://!GATEWAY_FQDN!

echo Gateway URL: !GATEWAY_URL!
echo.

REM Test 1: Health Check
echo [Test 1] Health Check
echo ----
curl -s -k "!GATEWAY_URL!/actuator/health"
echo.
echo.

REM Test 2: Create Order
echo [Test 2] Create Order
echo ----
echo Endpoint: POST !GATEWAY_URL!/orders
echo Payload: {"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}
echo Response:
curl -s -k -X POST "!GATEWAY_URL!/orders" ^
  -H "Content-Type: application/json" ^
  -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}" ^
  -w "\n\nHTTP Status: %%{http_code}\n"

echo.
echo =========================================
echo API Test Completed
echo =========================================

endlocal
