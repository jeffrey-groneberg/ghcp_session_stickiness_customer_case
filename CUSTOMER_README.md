# Session Management Solutions for Spring Boot on Azure Container Apps

This repository demonstrates two approaches to handling session management in horizontally scaled Spring Boot applications deployed on Azure Container Apps.

## Overview

When scaling monolithic Spring Boot applications across multiple instances, maintaining user session state becomes a critical challenge. This demonstration showcases two proven solutions:

1. **Session Affinity (Sticky Sessions)** - Route requests from the same user to the same instance
2. **Externalized Session Management with Redis** - Store session data in a shared cache accessible by all instances

## Prerequisites

Before deploying either prototype, ensure you have:

- **Azure CLI** installed and authenticated (`az login`)
- **Azure Subscription** with contributor access
- **Java 21 LTS** installed locally (for local testing)
- **Maven** installed (wrapper included in projects)
- Basic familiarity with Spring Boot and Azure Container Apps

## Architecture Comparison

| Aspect | Session Affinity | Redis Session Management |
|--------|------------------|--------------------------|
| **Session Storage** | In-memory on each instance | Centralized in Azure Managed Redis |
| **Scalability** | Limited by instance memory | Highly scalable, shared across all instances |
| **Session Persistence** | Lost if instance restarts | Persists through instance restarts |
| **Implementation Complexity** | Simple (configuration only) | Moderate (requires Redis setup and Spring Session) |
| **Cost** | Lower (no external dependencies) | Higher (requires Redis cache) |
| **Instance Failure Handling** | Sessions lost on that instance | Sessions preserved, accessible from any instance |
| **Load Distribution** | Uneven (users stick to instances) | Even distribution across all instances |
| **Best For** | Simple apps, read-heavy workloads | Production apps, high availability requirements |
| **Network Latency** | Lower (local memory access) | Slightly higher (network call to Redis) |
| **Session Sharing** | Not possible between instances | Shared across all instances |

### Pros and Cons Summary

#### Session Affinity (Sticky Sessions)
**Pros:**
- ✅ Simple to implement (configuration change only)
- ✅ No external dependencies or additional costs
- ✅ Fast session access (in-memory)
- ✅ No code changes required

**Cons:**
- ❌ Sessions lost if instance crashes or restarts
- ❌ Uneven load distribution across instances
- ❌ Limited scalability (bound by instance memory)
- ❌ Cannot share sessions between instances
- ❌ Challenges with zero-downtime deployments

#### Externalized Session Management with Redis
**Pros:**
- ✅ High availability - sessions persist through restarts
- ✅ True horizontal scalability
- ✅ Even load distribution across instances
- ✅ Sessions shared across all instances
- ✅ Supports zero-downtime deployments
- ✅ Better for production environments

**Cons:**
- ❌ Additional infrastructure cost (Redis)
- ❌ Slightly higher latency (network calls)
- ❌ More complex setup and configuration
- ❌ Requires code changes (Spring Session dependencies)
- ❌ Additional maintenance overhead

---

## Prototype 1: Session Affinity (Sticky Sessions)

### What This Demonstrates

This prototype shows how to enable session affinity in Azure Container Apps. Without session affinity, users will experience session loss when requests are routed to different instances. Enabling sticky sessions routes all requests from a user to the same instance.

### Step 1: Review the Application

Navigate to the prototype directory:
```bash
cd prototype-1-no-session-management
```

The application includes:
- **Login endpoint** - Authenticates users and creates sessions
- **Dashboard endpoint** - Protected page showing user-specific data
- **Logout endpoint** - Invalidates user sessions
- **Thymeleaf templates** - Simple UI for testing

### Step 2: Test Locally (Optional)

Build and run the application locally:
```bash
./mvnw clean package -DskipTests
./mvnw spring-boot:run
```

Access the application at `http://localhost:8080` and verify login/logout functionality works.

### Step 3: Deploy to Azure Container Apps

The deployment script provisions all necessary Azure resources and deploys the application:

```bash
chmod +x deploy.sh
./deploy.sh
```

The script will:
1. Create a resource group (`rg-session-demo-dev`)
2. Create a Container Apps Environment
3. Build and deploy the application with **2 replicas**
4. Configure the app **WITHOUT sticky sessions initially**

**Note:** The deployment uses Azure Container Apps' built-in source-to-cloud deployment with Java 21 buildpacks - no Docker installation required!

### Step 4: Demonstrate Session Loss

After deployment completes, you'll receive an application URL (e.g., `https://sessiondemo-app-dev.xxxxx.azurecontainerapps.io`).

1. **Open the application URL** in your browser
2. **Try to log in** with any username/password (e.g., `user` / `password`)
3. **Observe:** You'll likely encounter errors or get logged out randomly

**Why?** With 2 replicas and no sticky sessions, each request may hit a different instance. Since sessions are stored in-memory, Instance A doesn't know about sessions created on Instance B.

### Step 5: Verify the Problem

Scale down to 1 replica to confirm session loss is the issue:

```bash
az containerapp update \
  --name sessiondemo-app-dev \
  --resource-group rg-session-demo-dev \
  --min-replicas 1 \
  --max-replicas 1
```

Now try logging in again - it should work! This proves the session loss occurs when scaling across multiple instances.

### Step 6: Enable Sticky Sessions

Enable session affinity to solve the problem:

```bash
chmod +x enable_sticky_sessions.sh
./enable_sticky_sessions.sh
```

This script:
1. Enables sticky sessions (affinity) on the Container App
2. Scales back to 2 replicas

### Step 7: Verify Sticky Sessions Work

1. **Refresh the application URL** in your browser
2. **Log in** with any username/password
3. **Navigate around** - you should remain logged in
4. **Check the session instance** displayed on the dashboard

**Why it works:** The load balancer now uses cookies to route all your requests to the same instance where your session exists.

### Step 8: Verify in Azure Portal

You can verify sticky sessions are enabled in the Azure Portal:

```bash
# Get the direct portal link
echo "https://portal.azure.com/#@/resource/subscriptions/$(az account show --query id -o tsv)/resourceGroups/rg-session-demo-dev/providers/Microsoft.App/containerApps/sessiondemo-app-dev/configuration"
```

Look for the **Session Affinity** setting under the Ingress configuration - it should be **Enabled (Sticky)**.

---

## Prototype 2: Externalized Session Management with Redis

### What This Demonstrates

This prototype shows how to use Azure Managed Redis with Spring Session to externalize session storage. Sessions are stored in Redis instead of in-memory, allowing all instances to access the same session data.

### Step 1: Review the Application

Navigate to the prototype directory:
```bash
cd prototype-2-redis-session-management
```

Key differences from Prototype 1:
- **Spring Session Data Redis** dependency in `pom.xml`
- **Redis connection configuration** in `application.properties`
- **Session storage** in Azure Managed Redis instead of in-memory
- Same UI and functionality as Prototype 1

### Step 2: Deploy to Azure Container Apps

The deployment script provisions Redis and the application:

```bash
chmod +x deploy.sh
./deploy.sh
```

The script will:
1. Create a resource group (`rg-session-demo-redis-dev`)
2. Create a Container Apps Environment
3. **Provision Azure Managed Redis** (cache tier)
4. Build and deploy the application with **2 replicas**
5. Configure the app **WITHOUT sticky sessions** (not needed!)
6. Connect the app to Redis for session storage

**Note:** This deployment may take 5-10 minutes due to Redis provisioning.

### Step 3: Test Session Management

After deployment completes, you'll receive an application URL.

1. **Open the application URL** in your browser
2. **Log in** with any username/password (e.g., `user` / `password`)
3. **Navigate around** - you remain logged in seamlessly
4. **Refresh multiple times** - session persists across requests

**Why it works:** All instances read/write sessions to the same Redis cache. It doesn't matter which instance handles your request - they all see the same session data.

### Step 4: Verify Redis Session Storage

You can verify sessions are stored in Redis using Azure Portal or CLI:

```bash
# Get Redis connection info
az redis show \
  --name sessiondemo-redis-dev \
  --resource-group rg-session-demo-redis-dev \
  --query "[hostName,sslPort,provisioningState]" \
  --output table
```

Sessions are stored with the key prefix `spring:session:sessions:*`.

### Step 5: Test Instance Resilience

To demonstrate session persistence through instance failures:

1. **Log in to the application**
2. **Note your session data** on the dashboard
3. **Restart the Container App** (simulates instance failure):
   ```bash
   az containerapp revision restart \
     --name sessiondemo-app-dev \
     --resource-group rg-session-demo-redis-dev \
     --revision $(az containerapp revision list \
       --name sessiondemo-app-dev \
       --resource-group rg-session-demo-redis-dev \
       --query "[0].name" -o tsv)
   ```
4. **Refresh your browser** - you're still logged in!

**Why it works:** Sessions persist in Redis even when application instances restart.

### Step 6: Verify in Azure Portal

View your deployed resources:

```bash
# Get portal link for Container App
echo "https://portal.azure.com/#@/resource/subscriptions/$(az account show --query id -o tsv)/resourceGroups/rg-session-demo-redis-dev/providers/Microsoft.App/containerApps/sessiondemo-app-dev/overview"

# Get portal link for Redis Cache
echo "https://portal.azure.com/#@/resource/subscriptions/$(az account show --query id -o tsv)/resourceGroups/rg-session-demo-redis-dev/providers/Microsoft.Cache/redis/sessiondemo-redis-dev/overview"
```

Verify:
- **Container App** has 2 replicas running
- **Session Affinity** is disabled (not needed)
- **Redis Cache** is running and connected

---

## Cleanup

To avoid incurring costs, delete the resource groups when done:

```bash
# Cleanup Prototype 1
az group delete --name rg-session-demo-dev --yes --no-wait

# Cleanup Prototype 2
az group delete --name rg-session-demo-redis-dev --yes --no-wait
```

---

## Decision Guide: Which Approach Should You Use?

### Choose Session Affinity (Sticky Sessions) if:
- You have a simple application with low session data volume
- Cost optimization is a primary concern
- Your workload is primarily read-heavy
- You can tolerate session loss during deployments or failures
- You're doing a proof-of-concept or development environment

### Choose Redis Session Management if:
- You need high availability and fault tolerance
- You're running a production application
- You require zero-downtime deployments
- Session data needs to persist through restarts
- You're scaling to many instances
- You need to share sessions across different applications
- Regulatory compliance requires session persistence

### Hybrid Approach
Some organizations use sticky sessions for development/staging environments (cost savings) and Redis for production (reliability).

---

## Technical Implementation Notes

### Session Affinity Implementation
- Enabled via Azure Container Apps ingress configuration
- Uses cookie-based routing (`AppContainersAffinity` cookie)
- No application code changes required
- Sessions still stored in-memory (Java HttpSession)

### Redis Session Implementation
- Uses Spring Session Data Redis
- Automatic session serialization/deserialization
- Configurable session timeout (default: 30 minutes)
- Redis connection secured with SSL and access keys
- Requires minimal code changes (dependency + configuration)

---

## Support and Resources

- **Azure Container Apps Documentation**: https://learn.microsoft.com/en-us/azure/container-apps/
- **Azure Container Apps Sticky Sessions**: https://learn.microsoft.com/en-us/azure/container-apps/sticky-sessions
- **Spring Session with Redis**: https://learn.microsoft.com/en-us/azure/developer/java/spring-framework/configure-spring-boot-initializer-java-app-with-redis-cache
- **Azure Managed Redis**: https://learn.microsoft.com/en-us/azure/azure-cache-for-redis/

---

## Troubleshooting

### Prototype 1 Issues

**Problem:** Login fails even with 1 replica
- **Solution:** Check CSRF configuration in Spring Security - may need to disable for testing

**Problem:** Sticky sessions not working
- **Solution:** Verify the `AppContainersAffinity` cookie is set in browser dev tools

### Prototype 2 Issues

**Problem:** Application can't connect to Redis
- **Solution:** Check Redis access keys and connection string in Container App environment variables

**Problem:** Sessions not persisting
- **Solution:** Verify Spring Session Redis is properly configured in `application.properties`

**Problem:** Redis provisioning failed
- **Solution:** Check Azure quota for Redis in your region; try a different region

---

## Questions?

This demonstration was built to showcase session management strategies for scaling monolithic Spring Boot applications on Azure Container Apps. For questions or feedback about these prototypes, please refer to the main repository README.
