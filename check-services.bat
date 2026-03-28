@echo off
setlocal enabledelayedexpansion

echo =========================================
echo Checking Order Service Status
echo =========================================
echo.

for /f "tokens=*" %%a in ('powershell -Command "az containerapp show --name order-service --resource-group microservice --query properties.provisioningState -o tsv"') do set OS_STATE=%%a

for /f "tokens=*" %%a in ('powershell -Command "az containerapp show --name order-service --resource-group microservice --query properties.runningStatus -o tsv"') do set OS_RUNNING=%%a

echo Order Service Provisioning State: !OS_STATE!
echo Order Service Running Status: !OS_RUNNING!
echo.

if "!OS_STATE!"=="Succeeded" (
    if "!OS_RUNNING!"=="Running" (
        echo [OK] Order Service is running
        echo.
        echo Getting revision status...
        powershell -Command "az containerapp revision list --name order-service --resource-group microservice --query \"[0].{healthState, runningState, runningStateDetails, replicas}\" -o json" 
        echo.
        echo Getting logs...
        powershell -Command "az containerapp logs show --name order-service --resource-group microservice --tail 50"
    ) else (
        echo [ERROR] Order Service not running. Status: !OS_RUNNING!
    )
) else (
    echo [ERROR] Order Service not provisioned. State: !OS_STATE!
)

echo.
echo =========================================
echo Also checking Gateway status:
echo =========================================
for /f "tokens=*" %%a in ('powershell -Command "az containerapp show --name gateway --resource-group microservice --query properties.runningStatus -o tsv"') do set GW_RUNNING=%%a

echo Gateway Running Status: !GW_RUNNING!
echo.

for /f "tokens=*" %%a in ('powershell -Command "az containerapp logs show --name gateway --resource-group microservice --tail 20"') do echo %%a

endlocal
