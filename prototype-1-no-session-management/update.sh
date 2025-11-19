#!/bin/bash

# Quick update script for the Container App
# This rebuilds and redeploys using the Dockerfile

set -e

CONTAINER_APP_NAME="sessiondemo-app-dev"
RESOURCE_GROUP="rg-session-demo-dev"
ENVIRONMENT_NAME="sessiondemo-env-dev"
LOCATION="eastus"

echo "================================================"
echo "Quick Update - Session Demo Application"
echo "================================================"
echo ""

echo "Step 1: Building new Docker image via Azure..."
az containerapp up \
    --name $CONTAINER_APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --location $LOCATION \
    --environment $ENVIRONMENT_NAME \
    --source . \
    --ingress external \
    --target-port 8080

echo ""
echo "================================================"
echo "Update Complete!"
echo "================================================"
echo ""
echo "Application URL:"
echo "  https://sessiondemo-app-dev.lemonwave-fd6dab61.eastus.azurecontainerapps.io"
echo ""
echo "Please wait 1-2 minutes for the new revision to fully deploy,"
echo "then try logging in again with alice/password"
echo ""
