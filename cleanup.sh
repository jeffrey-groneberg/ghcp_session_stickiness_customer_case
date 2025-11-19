#!/bin/bash

#######################################
# Azure Resource Cleanup Script
# 
# This script deletes all resource groups
# created by the session management prototypes
# to avoid unnecessary Azure costs.
#######################################

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Resource groups to delete
RESOURCE_GROUPS=(
    "rg-session-demo-dev"           # Prototype 1: Session Affinity
    "rg-session-demo-redis-dev"     # Prototype 2: Redis Session Management
)

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Azure Resource Cleanup Script${NC}"
echo -e "${YELLOW}========================================${NC}"
echo ""

# Check if Azure CLI is installed
if ! command -v az &> /dev/null; then
    echo -e "${RED}Error: Azure CLI is not installed.${NC}"
    echo "Please install it from: https://docs.microsoft.com/en-us/cli/azure/install-azure-cli"
    exit 1
fi

# Check if logged in to Azure
echo "Checking Azure login status..."
if ! az account show &> /dev/null; then
    echo -e "${RED}Error: Not logged in to Azure.${NC}"
    echo "Please run 'az login' first."
    exit 1
fi

# Display current subscription
SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
SUBSCRIPTION_ID=$(az account show --query id -o tsv)
echo -e "${GREEN}✓${NC} Logged in to Azure"
echo -e "  Subscription: ${SUBSCRIPTION_NAME}"
echo -e "  ID: ${SUBSCRIPTION_ID}"
echo ""

# List resource groups that will be deleted
echo -e "${YELLOW}The following resource groups will be deleted:${NC}"
echo ""

FOUND_GROUPS=()
for RG in "${RESOURCE_GROUPS[@]}"; do
    if az group exists --name "$RG" 2>/dev/null | grep -q "true"; then
        echo -e "  ${RED}✗${NC} $RG (EXISTS - will be deleted)"
        FOUND_GROUPS+=("$RG")
    else
        echo -e "  ${GREEN}✓${NC} $RG (does not exist - skipping)"
    fi
done

echo ""

# Exit if no resource groups found
if [ ${#FOUND_GROUPS[@]} -eq 0 ]; then
    echo -e "${GREEN}No resource groups found to delete. Cleanup complete!${NC}"
    exit 0
fi

# Confirmation prompt
echo -e "${YELLOW}WARNING: This action cannot be undone!${NC}"
echo -e "${YELLOW}All resources in these groups will be permanently deleted.${NC}"
echo ""
read -p "Are you sure you want to proceed? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo -e "${YELLOW}Cleanup cancelled by user.${NC}"
    exit 0
fi

echo ""
echo -e "${YELLOW}Starting cleanup...${NC}"
echo ""

# Delete each resource group
for RG in "${FOUND_GROUPS[@]}"; do
    echo -e "Deleting resource group: ${RED}$RG${NC}"
    
    if az group delete --name "$RG" --yes --no-wait 2>&1; then
        echo -e "${GREEN}✓${NC} Deletion initiated for $RG (running in background)"
    else
        echo -e "${RED}✗${NC} Failed to delete $RG"
    fi
    echo ""
done

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Cleanup Process Initiated${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Resource groups are being deleted in the background."
echo "This process may take several minutes to complete."
echo ""
echo "To check the status of deletions, run:"
echo -e "  ${YELLOW}az group list --output table${NC}"
echo ""
echo "Or check specific resource groups:"
for RG in "${FOUND_GROUPS[@]}"; do
    echo -e "  ${YELLOW}az group show --name $RG${NC}"
done
echo ""
echo -e "${GREEN}Cleanup script completed successfully!${NC}"
