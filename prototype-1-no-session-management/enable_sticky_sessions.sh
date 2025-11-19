#!/bin/bash

##############################################################################
# Enable Sticky Sessions for Azure Container App
# This script enables session affinity (sticky sessions) to solve the 
# session loss problem when scaling across multiple replicas.
##############################################################################

set -e

# Variables
RESOURCE_GROUP="rg-session-demo-dev"
APP_NAME="sessiondemo-app-dev"
MIN_REPLICAS=2
MAX_REPLICAS=2

echo "================================================"
echo "Enabling Sticky Sessions for Container App"
echo "================================================"
echo ""
echo "Resource Group: $RESOURCE_GROUP"
echo "Container App: $APP_NAME"
echo "Replica Count: $MIN_REPLICAS - $MAX_REPLICAS"
echo ""

# Step 1: Enable sticky sessions with cookie-based affinity
echo "Step 1: Enabling sticky sessions (cookie-based affinity)..."
az containerapp ingress sticky-sessions set \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --affinity sticky

echo "✓ Sticky sessions enabled"
echo ""

# Step 2: Scale back to 2 replicas
echo "Step 2: Scaling to $MIN_REPLICAS replicas..."
az containerapp update \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --min-replicas $MIN_REPLICAS \
  --max-replicas $MAX_REPLICAS

echo "✓ Scaled to $MIN_REPLICAS replicas"
echo ""

# Step 3: Verify configuration
echo "Step 3: Verifying sticky session configuration..."
STICKY_CONFIG=$(az containerapp show \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --query "properties.configuration.ingress.stickySessions" \
  -o json)

echo "Current sticky sessions configuration:"
echo "$STICKY_CONFIG"
echo ""

# Step 4: Get the application URL
APP_URL=$(az containerapp show \
  --name $APP_NAME \
  --resource-group $RESOURCE_GROUP \
  --query "properties.configuration.ingress.fqdn" \
  -o tsv)

echo "================================================"
echo "Sticky Sessions Enabled Successfully!"
echo "================================================"
echo ""
echo "Application URL:"
echo "  https://$APP_URL"
echo ""
echo "What Changed:"
echo "  ✓ Session affinity: sticky (cookie-based)"
echo "  ✓ Replicas: $MIN_REPLICAS (min) / $MAX_REPLICAS (max)"
echo "  ✓ Session cookie: affinity cookie will be set"
echo ""
echo "How It Works:"
echo "  - Azure Container Apps will set an affinity cookie"
echo "  - Subsequent requests with this cookie will route to the same replica"
echo "  - Session state is preserved across requests"
echo ""
echo "Testing Instructions:"
echo "  1. Clear your browser cache/cookies (Cmd+Shift+Delete)"
echo "  2. Navigate to: https://$APP_URL"
echo "  3. Login with: alice / password"
echo "  4. You should see the dashboard with session information"
echo "  5. Refresh the page multiple times"
echo "  6. Observe:"
echo "     - Session ID remains the same (session persists)"
echo "     - Server hostname remains the same (sticky routing)"
echo "     - You stay logged in (no session loss)"
echo ""
echo "Note: Wait 1-2 minutes for the configuration to fully apply"
echo "      before testing."
echo ""
