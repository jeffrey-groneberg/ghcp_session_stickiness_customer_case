// Parameters
@description('The location for all resources')
param location string = resourceGroup().location

@description('The base name for all resources')
param baseName string = 'sessiondemo'

@description('The environment name (dev, test, prod)')
param environment string = 'dev'

// Variables
var containerAppEnvName = '${baseName}-env-${environment}'
var logAnalyticsWorkspaceName = '${baseName}-logs-${environment}'

// Log Analytics Workspace for Container Apps Environment
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: logAnalyticsWorkspaceName
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

// Container Apps Environment
resource containerAppEnvironment 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: containerAppEnvName
  location: location
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalytics.properties.customerId
        sharedKey: logAnalytics.listKeys().primarySharedKey
      }
    }
    zoneRedundant: false
  }
}

// Outputs
output containerAppEnvironmentName string = containerAppEnvironment.name
output containerAppEnvironmentId string = containerAppEnvironment.id
output logAnalyticsWorkspaceId string = logAnalytics.id
output resourceGroupName string = resourceGroup().name
output location string = location
