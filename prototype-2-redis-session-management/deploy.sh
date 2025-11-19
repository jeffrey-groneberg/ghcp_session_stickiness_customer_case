#!/bin/bash

##############################################################################
# Azure Container Apps Deployment Script with Azure Managed Redis
# 
# This script automates the deployment of a Spring Boot application with
# Redis-based session management to Azure Container Apps.
#
# Prerequisites:
# - Azure CLI installed and logged in (az login)
# - Appropriate Azure subscription permissions
##############################################################################

set -e  # Exit on error

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration Variables
RESOURCE_GROUP="rg-session-demo-redis"
LOCATION="eastus"
REDIS_NAME="sessiondemo-redis-$(date +%s | tail -c 5)"  # Add unique suffix
CONTAINERAPPS_ENV="sessiondemo-env-redis"
APP_NAME="sessiondemo-app-redis"
MIN_REPLICAS=2
MAX_REPLICAS=4

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

# Check if Azure CLI is installed
if ! command -v az &> /dev/null; then
    print_error "Azure CLI is not installed. Please install it from: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    exit 1
fi

# Check if logged in to Azure
print_info "Checking Azure CLI login status..."
if ! az account show &> /dev/null; then
    print_error "Not logged in to Azure. Please run 'az login' first."
    exit 1
fi

SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
print_success "Logged in to Azure subscription: $SUBSCRIPTION_NAME ($SUBSCRIPTION_ID)"

# Confirm deployment
print_header "DEPLOYMENT CONFIGURATION"
echo "Resource Group:        $RESOURCE_GROUP"
echo "Location:              $LOCATION"
echo "Redis Name:            $REDIS_NAME"
echo "Container Apps Env:    $CONTAINERAPPS_ENV"
echo "App Name:              $APP_NAME"
echo "Replicas:              $MIN_REPLICAS - $MAX_REPLICAS"
echo ""

read -p "Do you want to proceed with deployment? (yes/no): " CONFIRM
if [[ "$CONFIRM" != "yes" && "$CONFIRM" != "y" ]]; then
    print_warning "Deployment cancelled by user."
    exit 0
fi

##############################################################################
# Step 1: Create Resource Group
##############################################################################
print_header "STEP 1: Creating Resource Group"
print_info "Creating resource group: $RESOURCE_GROUP in $LOCATION..."

if az group show --name "$RESOURCE_GROUP" &> /dev/null; then
    print_warning "Resource group $RESOURCE_GROUP already exists. Skipping creation."
else
    az group create \
        --name "$RESOURCE_GROUP" \
        --location "$LOCATION" \
        --output none
    print_success "Resource group created successfully."
fi

##############################################################################
# Step 2: Deploy Infrastructure using Bicep
##############################################################################
print_header "STEP 2: Deploying Infrastructure with Bicep"
print_info "Deploying Azure resources using Bicep (Redis, Container Apps Environment, Log Analytics)..."
print_info "This may take 10-15 minutes..."

DEPLOYMENT_NAME="session-demo-redis-$(date +%s)"

az deployment group create \
    --name "$DEPLOYMENT_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --template-file infra/main-simple.bicep \
    --parameters baseName="sessiondemo-redis" \
    --parameters location="$LOCATION" \
    --parameters environmentName="dev" \
    --output none

print_success "Infrastructure deployed successfully."

##############################################################################
# Step 3: Get Deployment Outputs
##############################################################################
print_header "STEP 3: Retrieving Deployment Outputs"

print_info "Getting deployment outputs..."

REDIS_HOST=$(az deployment group show \
    --name "$DEPLOYMENT_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query properties.outputs.redisHostName.value -o tsv)

REDIS_PORT=$(az deployment group show \
    --name "$DEPLOYMENT_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query properties.outputs.redisPort.value -o tsv)

CONTAINERAPPS_ENV=$(az deployment group show \
    --name "$DEPLOYMENT_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query properties.outputs.containerAppEnvironmentName.value -o tsv)

# Get Redis password separately (not exposed in outputs for security)
REDIS_NAME=$(az redis list --resource-group "$RESOURCE_GROUP" --query "[0].name" -o tsv)
REDIS_PASSWORD=$(az redis list-keys \
    --name "$REDIS_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query primaryKey -o tsv)

print_success "Redis hostname: $REDIS_HOST"
print_success "Redis port: $REDIS_PORT"
print_success "Container Apps environment: $CONTAINERAPPS_ENV"

##############################################################################
# Step 4: Build Application
##############################################################################
print_header "STEP 4: Building Application"

print_info "Cleaning and building Maven project..."
./mvnw clean package -DskipTests

if [ -f "target/session-demo-redis-management-1.0.0.jar" ]; then
    print_success "Application built successfully."
else
    print_error "Build failed. JAR file not found."
    exit 1
fi

##############################################################################
# Step 5: Deploy Container App with Source
##############################################################################
print_header "STEP 5: Deploying Application to Container App"

print_info "Deploying Container App with Dockerfile build..."
print_info "This will build the container image and deploy it (may take 5-10 minutes)..."

# Deploy using az containerapp up (creates or updates the app)
az containerapp up \
    --name "$APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --location "$LOCATION" \
    --environment "$CONTAINERAPPS_ENV" \
    --source . \
    --ingress external \
    --target-port 8080 \
    --env-vars \
        "REDIS_HOST=$REDIS_HOST" \
        "REDIS_PORT=$REDIS_PORT" \
        "REDIS_PASSWORD=$REDIS_PASSWORD" \
        "REDIS_SSL_ENABLED=true"

print_success "Application deployed successfully."

# Configure replica count
print_info "Configuring replica count (min: $MIN_REPLICAS, max: $MAX_REPLICAS)..."
az containerapp update \
    --name "$APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --min-replicas "$MIN_REPLICAS" \
    --max-replicas "$MAX_REPLICAS" \
    --output none

print_success "Replica count configured."

##############################################################################
# Step 6: Display Deployment Information
##############################################################################
print_header "DEPLOYMENT SUMMARY"

APP_URL=$(az containerapp show \
    --name "$APP_NAME" \
    --resource-group "$RESOURCE_GROUP" \
    --query properties.configuration.ingress.fqdn -o tsv)

PORTAL_URL="https://portal.azure.com/#@/resource/subscriptions/$SUBSCRIPTION_ID/resourceGroups/$RESOURCE_GROUP/overview"

print_success "Deployment completed successfully!"
echo ""
echo -e "${GREEN}Application URL:${NC}       https://$APP_URL"
echo -e "${GREEN}Login credentials:${NC}     username: user, password: password"
echo -e "${GREEN}Azure Portal:${NC}          $PORTAL_URL"
echo ""
echo -e "${BLUE}Redis Details:${NC}"
echo "  Host:                  $REDIS_HOST"
echo "  Port:                  $REDIS_PORT"
echo "  SSL Enabled:           true"
echo ""
echo -e "${BLUE}Container App Details:${NC}"
echo "  Name:                  $APP_NAME"
echo "  Resource Group:        $RESOURCE_GROUP"
echo "  Min Replicas:          $MIN_REPLICAS"
echo "  Max Replicas:          $MAX_REPLICAS"
echo ""

print_info "Testing application health..."
sleep 10  # Wait for app to be fully ready

if curl -s -o /dev/null -w "%{http_code}" "https://$APP_URL/actuator/health" | grep -q "200"; then
    print_success "Application is healthy and responding!"
else
    print_warning "Application may still be starting. Check the health endpoint manually."
fi

##############################################################################
# Step 7: Display Next Steps
##############################################################################
print_header "NEXT STEPS"
echo "1. Open the application:       https://$APP_URL"
echo "2. Login with test credentials: user / password"
echo "3. Verify session persistence across replicas by refreshing the page multiple times"
echo "4. Check logs:                 az containerapp logs show --name $APP_NAME --resource-group $RESOURCE_GROUP --follow"
echo "5. Monitor in Azure Portal:    $PORTAL_URL"
echo ""
echo "To view Redis session data:"
echo "  redis-cli -h $REDIS_HOST -p $REDIS_PORT -a [password] --tls"
echo "  KEYS spring:session:*"
echo ""

print_header "CLEANUP"
echo "To delete all resources created by this script:"
echo "  az group delete --name $RESOURCE_GROUP --yes --no-wait"
echo ""

print_success "Script completed successfully!"
