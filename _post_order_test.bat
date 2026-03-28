@echo off
setlocal
for /f "tokens=*" %%a in ('az containerapp show --name gateway --resource-group microservice --query properties.configuration.ingress.fqdn -o tsv') do set GATEWAY_URL=https://%%a
echo Gateway=%GATEWAY_URL%
curl -s -k -m 90 -X POST "%GATEWAY_URL%/orders" -H "Content-Type: application/json" -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}" -w "\nHTTP:%{http_code}\n"
endlocal
