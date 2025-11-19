#!/bin/bash

# Deployment script for Session Demo Application to Azure Container Apps
# Uses az containerapp up for direct JAR deployment

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
RESOURCE_GROUP="rg-session-demo-dev"
LOCATION="eastus"
CONTAINER_APP_NAME="sessiondemo-app-dev"
ENVIRONMENT_NAME="sessiondemo-env-dev"
JAR_NAME="session-demo-no-management-1.0.0.jar"

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}Session Demo - Azure Container Apps Deployment${NC}"
echo -e "${BLUE}Direct JAR Deployment with az containerapp up${NC}"
echo -e "${BLUE}================================================${NC}"
echo ""

# Disable Azure CLI auto-upgrade
export AZURE_CORE_COLLECT_TELEMETRY=no
export AZURE_CORE_NO_COLOR=true

# Step 1: Azure Login
echo -e "${YELLOW}Step 1: Checking Azure login status...${NC}"
if ! az account show --output none 2>/dev/null; then
    echo -e "${RED}Not logged in. Running az login...${NC}"
    az login --tenant MngEnv583925.onmicrosoft.com
else
    echo -e "${GREEN}✓ Already logged in to Azure${NC}"
    ACCOUNT=$(az account show --query name -o tsv 2>/dev/null | head -n 1)
    echo -e "${GREEN}  Active subscription: $ACCOUNT${NC}"
fi
echo ""

# Step 2: Create Resource Group
echo -e "${YELLOW}Step 2: Creating Resource Group...${NC}"
if az group show --name $RESOURCE_GROUP &> /dev/null; then
    echo -e "${GREEN}✓ Resource group already exists${NC}"
else
    az group create \
        --name $RESOURCE_GROUP \
        --location $LOCATION \
        --output none
    echo -e "${GREEN}✓ Resource group created${NC}"
fi
echo ""

# Step 3: Deploy Container Apps Environment
echo -e "${YELLOW}Step 3: Deploying Container Apps Environment...${NC}"
DEPLOYMENT_OUTPUT=$(az deployment group create \
    --resource-group $RESOURCE_GROUP \
    --template-file infra/main.bicep \
    --parameters infra/main.parameters.json \
    --output json)

ENVIRONMENT_ID=$(echo $DEPLOYMENT_OUTPUT | jq -r '.properties.outputs.containerAppEnvironmentId.value')
echo -e "${GREEN}✓ Container Apps Environment ready${NC}"
echo ""

# Step 4: Build JAR
# Step 4: Deploy with Dockerfile (pom.xml will be used inside Docker build)
echo -e "${YELLOW}Step 4: Deploying to Azure Container Apps...${NC}"
echo -e "${BLUE}Using Dockerfile multi-stage build: Maven will build from pom.xml inside container${NC}"

az containerapp up \
    --name $CONTAINER_APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --location $LOCATION \
    --environment $ENVIRONMENT_NAME \
    --source . \
    --ingress external \
    --target-port 8080

echo -e "${GREEN}✓ Container App deployed${NC}"
echo ""

# Step 5: Configure replica count
echo -e "${YELLOW}Step 5: Configuring replica count (min: 2, max: 2)...${NC}"
az containerapp update \
    --name $CONTAINER_APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --min-replicas 2 \
    --max-replicas 2

echo -e "${GREEN}✓ Replica count configured${NC}"
echo ""

# Step 6: Disable Session Affinity
echo -e "${YELLOW}Step 6: Disabling session affinity...${NC}"
az containerapp ingress sticky-sessions set \
    --name $CONTAINER_APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --affinity none

echo -e "${GREEN}✓ Session affinity disabled (sticky sessions: none)${NC}"
echo ""

# Step 7: Get Application URL
APP_URL=$(az containerapp show \
    --name $CONTAINER_APP_NAME \
    --resource-group $RESOURCE_GROUP \
    --query properties.configuration.ingress.fqdn \
    --output tsv)

# Step 8: Verify Deployment
echo -e "${YELLOW}Step 8: Verifying deployment...${NC}"
echo -e "${BLUE}Waiting for app to be ready (30 seconds)...${NC}"
sleep 30

HEALTH_URL="https://$APP_URL/actuator/health"
if curl -f -s $HEALTH_URL > /dev/null; then
    echo -e "${GREEN}✓ Application is healthy${NC}"
else
    echo -e "${YELLOW}⚠ Health check failed. App may still be starting...${NC}"
fi
echo ""

# Step 9: Display Summary
echo -e "${GREEN}================================================${NC}"
echo -e "${GREEN}Deployment Complete!${NC}"
echo -e "${GREEN}================================================${NC}"
echo ""
echo -e "${BLUE}Application URL:${NC}"
echo -e "  ${GREEN}https://$APP_URL${NC}"
echo ""
echo -e "${BLUE}Demo Credentials:${NC}"
echo -e "  Username: ${GREEN}alice${NC}, ${GREEN}bob${NC}, or ${GREEN}charlie${NC}"
echo -e "  Password: ${GREEN}password${NC}"
echo ""
echo -e "${BLUE}Current Configuration:${NC}"
echo -e "  Deployment Method: ${YELLOW}Direct JAR (az containerapp up)${NC}"
echo -e "  Runtime: ${YELLOW}Java 21 (auto-detected)${NC}"
echo -e "  Replicas: ${YELLOW}2 (min and max)${NC}"
echo -e "  Session Affinity: ${RED}DISABLED${NC} (no sticky sessions)"
echo -e "  Expected Behavior: ${RED}Session loss across instances${NC}"
echo ""
echo -e "${BLUE}Next Steps:${NC}"
echo -e "  1. Test the application at: https://$APP_URL"
echo -e "  2. Follow TESTING.md to verify session loss"
echo -e "  3. Refresh the page multiple times to see session changes"
echo ""
echo -e "${YELLOW}Useful Commands:${NC}"
echo -e "  View logs: az containerapp logs show --name $CONTAINER_APP_NAME --resource-group $RESOURCE_GROUP --follow"
echo -e "  Check replicas: az containerapp replica list --name $CONTAINER_APP_NAME --resource-group $RESOURCE_GROUP -o table"
echo -e "  Update JAR: ./mvnw clean package && az containerapp update --name $CONTAINER_APP_NAME --resource-group $RESOURCE_GROUP --artifact target/$JAR_NAME"
echo ""
