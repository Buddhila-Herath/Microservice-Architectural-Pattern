@echo off
setlocal enabledelayedexpansion

for /f "tokens=*" %%a in ('powershell -Command "az containerapp show --name gateway --resource-group microservice --query properties.configuration.ingress.fqdn -o tsv"') do set GATEWAY_FQDN=%%a

set GATEWAY_URL=https://!GATEWAY_FQDN!

echo =========================================
echo Task 13 - API Test
echo =========================================
echo.
echo Gateway URL: !GATEWAY_URL!
echo.

echo [Test] Creating Order via POST /orders
echo Payload: {"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}
echo.

curl -s -k -X POST "!GATEWAY_URL!/orders" ^
  -H "Content-Type: application/json" ^
  -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}" ^
  -w "\n\nHTTP Status Code: %%{http_code}\n"

echo.
echo=========================================
echo Test Complete
echo=========================================
