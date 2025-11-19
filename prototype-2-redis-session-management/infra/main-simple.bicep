targetScope = 'resourceGroup'

@description('The base name for all resources')
param baseName string = 'sessiondemo-redis'

@description('The location for all resources')
param location string = resourceGroup().location

@description('The environment name (dev, staging, prod)')
param environmentName string = 'dev'

@description('Redis SKU name')
@allowed([
  'Basic'
  'Standard'
  'Premium'
])
param redisSku string = 'Standard'

@description('Redis SKU family')
@allowed([
  'C'
  'P'
])
param redisSkuFamily string = 'C'

@description('Redis cache capacity')
@allowed([
  0
  1
  2
  3
  4
  5
  6
])
param redisCapacity int = 1

// Variables
var uniqueSuffix = uniqueString(resourceGroup().id)
var redisName = '${baseName}-${uniqueSuffix}'
var containerAppEnvName = '${baseName}-env-${environmentName}'
var logAnalyticsName = '${baseName}-logs-${environmentName}'

// Log Analytics Workspace
resource logAnalytics 'Microsoft.OperationalInsights/workspaces@2022-10-01' = {
  name: logAnalyticsName
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

// Container Apps Environment
resource containerAppEnv 'Microsoft.App/managedEnvironments@2023-05-01' = {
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
  }
}

// Azure Cache for Redis
resource redisCache 'Microsoft.Cache/redis@2023-08-01' = {
  name: redisName
  location: location
  properties: {
    sku: {
      name: redisSku
      family: redisSkuFamily
      capacity: redisCapacity
    }
    enableNonSslPort: false
    minimumTlsVersion: '1.2'
    publicNetworkAccess: 'Enabled'
    redisConfiguration: {
      'maxmemory-policy': 'allkeys-lru'
    }
  }
}

// Outputs
output redisHostName string = redisCache.properties.hostName
output redisPort int = redisCache.properties.sslPort
output redisPrimaryKey string = redisCache.listKeys().primaryKey
output containerAppEnvironmentId string = containerAppEnv.id
output containerAppEnvironmentName string = containerAppEnv.name
output logAnalyticsWorkspaceId string = logAnalytics.id
