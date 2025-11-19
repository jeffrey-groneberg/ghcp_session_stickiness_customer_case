targetScope = 'resourceGroup'

@description('The base name for all resources')
param baseName string = 'sessiondemo-redis'

@description('The location for all resources')
param location string = resourceGroup().location

@description('The environment name (dev, staging, prod)')
param environmentName string = 'dev'

@description('Minimum number of container replicas')
@minValue(1)
@maxValue(10)
param minReplicas int = 2

@description('Maximum number of container replicas')
@minValue(1)
@maxValue(30)
param maxReplicas int = 4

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

@description('Container image to deploy')
param containerImage string = ''

@description('Use source-to-cloud build')
param useSourceBuild bool = true

// Variables
var uniqueSuffix = uniqueString(resourceGroup().id)
var redisName = '${baseName}-${uniqueSuffix}'
var containerAppName = '${baseName}-app-${environmentName}'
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
    features: {
      enableLogAccessUsingOnlyResourcePermissions: true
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

// Container App
resource containerApp 'Microsoft.App/containerApps@2023-05-01' = {
  name: containerAppName
  location: location
  properties: {
    managedEnvironmentId: containerAppEnv.id
    configuration: {
      ingress: {
        external: true
        targetPort: 8080
        transport: 'auto'
        allowInsecure: false
      }
      secrets: [
        {
          name: 'redis-password'
          value: redisCache.listKeys().primaryKey
        }
      ]
    }
    template: {
      containers: [
        {
          name: 'session-demo-redis'
          image: useSourceBuild ? 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest' : containerImage
          resources: {
            cpu: json('0.5')
            memory: '1Gi'
          }
          env: [
            {
              name: 'REDIS_HOST'
              value: redisCache.properties.hostName
            }
            {
              name: 'REDIS_PORT'
              value: '6380'
            }
            {
              name: 'REDIS_PASSWORD'
              secretRef: 'redis-password'
            }
            {
              name: 'REDIS_SSL_ENABLED'
              value: 'true'
            }
          ]
          probes: [
            {
              type: 'Liveness'
              httpGet: {
                path: '/actuator/health'
                port: 8080
                scheme: 'HTTP'
              }
              initialDelaySeconds: 30
              periodSeconds: 10
              failureThreshold: 3
            }
            {
              type: 'Readiness'
              httpGet: {
                path: '/actuator/health'
                port: 8080
                scheme: 'HTTP'
              }
              initialDelaySeconds: 10
              periodSeconds: 5
              failureThreshold: 3
            }
          ]
        }
      ]
      scale: {
        minReplicas: minReplicas
        maxReplicas: maxReplicas
        rules: [
          {
            name: 'http-rule'
            http: {
              metadata: {
                concurrentRequests: '100'
              }
            }
          }
        ]
      }
    }
  }
}

// Outputs
output containerAppUrl string = 'https://${containerApp.properties.configuration.ingress.fqdn}'
output containerAppName string = containerApp.name
output redisHostName string = redisCache.properties.hostName
output redisPort int = 6380
output redisPrimaryKey string = redisCache.listKeys().primaryKey
output resourceGroupName string = resourceGroup().name
output logAnalyticsWorkspaceId string = logAnalytics.id
output containerAppEnvironmentId string = containerAppEnv.id
