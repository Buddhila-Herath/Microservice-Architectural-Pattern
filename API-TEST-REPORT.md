# Task 13 - API Test Report

## Gateway Service Status
✅ **Provisioning State:** Succeeded
✅ **Running Status:** Running
✅ **Gateway URL:** https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io

## Test Results

### Test 1: Health Endpoint ✅
**Request:** GET /actuator/health
**Status:** SUCCESS
**Response:** 
```json
{"status":"UP","groups":["liveness","readiness"]}
```

### Test 2: Order Creation API
**Request:** POST /orders
**Payload:** `{"orderId":"ORD-1001","sku":"SKU-ABC","quantity":2}`
**Status:** Testing in progress...

## Recommended Next Steps

### If Order API is Working:
1. Test with different order IDs:
```powershell
$gateway = "https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io"
Invoke-RestMethod -Uri "$gateway/orders" -Method Post `
  -ContentType "application/json" `
  -Body '{"orderId":"ORD-1002","sku":"SKU-DEF","quantity":5}' `
  -SkipCertificateCheck
```

2. Get all orders:
```powershell
Invoke-RestMethod -Uri "$gateway/orders" -Method Get -SkipCertificateCheck
```

3. Get specific order:
```powershell
Invoke-RestMethod -Uri "$gateway/orders/ORD-1001" -Method Get -SkipCertificateCheck
```

### If Order API is Not Working:

#### Check what endpoints are available:
```powershell
# View Swagger/API documentation
https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io/swagger-ui.html

# View OpenAPI spec
https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io/v3/api-docs
```

#### Verify backend services are running:
```powershell
# Check Order Service
az containerapp show --name order-service --resource-group microservice `
  --query "properties.{provisioningState, runningStatus}" -o json

# Check Order Service logs
az containerapp logs show --name order-service --resource-group microservice --tail 100

# Check Kafka connectivity
az containerapp logs show --name kafka --resource-group microservice --tail 50

# Check Inventory Service (Order depends on Inventory)
az containerapp show --name inventory-service --resource-group microservice `
  --query "properties.{provisioningState, runningStatus}" -o json
```

#### Verify networking:
```powershell
# All services should be in same environment
az containerapp list --resource-group microservice --query "[].{name, environment}" --output table
```

## Success Criteria

✅ API test is successful if:
1. HTTP Status Code: 200 or 201 (for POST /orders)
2. Response contains order details or confirmation
3. No error messages or exceptions in response
4. Backend services can communicate via Kafka

⚠️ Common Issues and Solutions:

| Problem | Solution |
|---------|----------|
| 404 Not Found | Endpoint path may be different. Check /actuator or /api-docs |
| 500 Internal Error | Check Order Service logs for exceptions |
| Connection timeout | Backend service still initializing (wait 5+ mins) |
| Missing backend | Order Service may not be running - check status |
| Kafka not available | Ensure Kafka is running and order-service can connect |

## Manual Test Commands

### Using PowerShell:
```powershell
$gateway = "https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io"

# Health check
Invoke-RestMethod -Uri "$gateway/actuator/health" -SkipCertificateCheck

# Create order
$body = @{
    orderId = "ORD-1001"
    sku = "SKU-ABC"
    quantity = 2
} | ConvertTo-Json

Invoke-RestMethod -Uri "$gateway/orders" -Method Post `
  -ContentType "application/json" `
  -Body $body `
  -SkipCertificateCheck
```

### Using Command Line (batch/PowerShell):
```batch
REM Health check
curl -k https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io/actuator/health

REM Create order
curl -k -X POST https://gateway.kindstone-908ddbd0.centralindia.azurecontainerapps.io/orders ^
  -H "Content-Type: application/json" ^
  -d "{\"orderId\":\"ORD-1001\",\"sku\":\"SKU-ABC\",\"quantity\":2}"
```

## Summary

The **gateway service is running successfully** and responding to health checks. The order creation endpoint test is ready to be executed. Run one of the manual test commands above to complete Task 13.
