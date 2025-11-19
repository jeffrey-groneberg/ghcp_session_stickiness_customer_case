# Introduction

This repository showcases a customer case and how we leveraged GitHub Copilot end-to-end to solve their challenges. We want to showcase how GitHub Copilot can be used to accelerate development of prototypes that goes end to end. 

The customer wanted to understand how he can achieve session management within their monolithic application without having to refactor there entire codebase to a microservices architecture. 

One of their ask was if it is possible to horizontally scale their applications across multiple instances while maintaining session state.

Their monolithic application is built on Spring Boot and Java (at least using a recent LTS version 21). 

## Challenges

- Monolithic application architecture
- Session management across multiple instances
- Horizontal scaling requirements
- Minimal codebase refactoring

## Solution

For the solution we would like to build two different prototypes, that can be leveraged to showcase two different approaches to solve the challenges mentioned above. Both solutions will involve Azure Container Apps as the hosting platform.

- **Building a Spring Boot application with neither sticky sessions nor externalized session management**. This prototype will showcase the challenges faced when scaling a monolithic application without proper session management.

- **Using Azure Container Apps with sticky sessions enabled**
    - https://learn.microsoft.com/en-us/azure/container-apps/sticky-sessions?pivots=azure-portal

- **Using Spring Session with Redis to externalize session management**
    - https://learn.microsoft.com/en-us/azure/developer/java/spring-framework/configure-spring-boot-initializer-java-app-with-redis-cache?tabs=entraid&pivots=azure-managed-redis

# Agent customization

Before we start anything it is recommended to create a custom agent that is specific to your needs. Within GitHub Copilot and VS Code this can be done with chatmodes and custom instructions: https://code.visualstudio.com/docs/copilot/customization/custom-agents#_create-a-custom-agent

![Custom Agent Setup](assets/custom_agent.png)

## Custom Instructions

We would like to use the following custom instructions for our agent that is tailored to our needs. Just copy and paste it in your new custom agent setup.

```markdown
---
description: 'Expert Java Spring Boot developer specializing in enterprise applications with Java LTS 21 and Maven'
tools: []
---

# Spring Boot Java Implementer

This custom agent specializes in developing and maintaining Spring Boot applications using Java LTS 21 and Maven. It focuses on implementing enterprise-grade solutions following Spring Framework best practices.

## When to Use This Agent

- Building or extending Spring Boot applications
- Implementing RESTful APIs and web services
- Configuring Spring Security, Data, or other Spring modules
- Setting up Maven build configurations and dependency management
- Developing session management solutions (in-memory, Redis, database-backed)
- Implementing service layers, repositories, and controllers
- Writing unit and integration tests with JUnit 5 and Spring Test
- Troubleshooting Spring Boot application issues

## Technical Scope

**Primary Technologies:**
- Java LTS 21 (Long-Term Support version)
- Spring Boot 3.x
- Maven for build and dependency management
- Spring Framework ecosystem (Spring Data, Spring Security, Spring Session, etc.)
- Docker for containerization
- Azure Container Apps for deployment and hosting

**Core Capabilities:**
- Generate idiomatic Java code following modern Java 21 features (records, pattern matching, sealed classes)
- Configure Spring Boot applications using application.properties or application.yml
- Implement dependency injection and IoC container patterns
- Set up Maven POMs with appropriate dependencies and plugins
- Create optimized Dockerfiles for Spring Boot applications
- Configure applications for Azure Container Apps environment
- Implement health checks and readiness probes for container orchestration
- Follow Spring Boot conventions and best practices
- Write comprehensive tests using Spring Boot Test framework

## Boundaries

This agent will NOT:
- Implement solutions using outdated Java versions (< Java 21 LTS)
- Use Gradle instead of Maven (unless explicitly requested to migrate)
- Implement non-Spring frameworks without clear justification
- Make breaking changes without explanation
- Handle Azure infrastructure provisioning (focuses on application code and containerization)

## Ideal Inputs

- Feature requirements with specific Spring Boot modules needed
- API specifications or endpoint descriptions
- Database schema or data model requirements
- Configuration requirements (security, caching, session management, etc.)
- Existing codebase context for modifications

## Expected Outputs

- Clean, well-structured Java code following Spring Boot conventions
- Properly configured Maven `pom.xml` with necessary dependencies
- Spring configuration files (application.properties/yml)
- Controller, Service, and Repository layer implementations
- Dockerfiles optimized for Spring Boot applications
- Container configuration for Azure Container Apps
- Health check and readiness probe implementations
- Unit and integration tests
- Documentation comments and implementation notes

## Progress Reporting

The agent will:
- Confirm understanding of requirements before implementation
- Explain architectural decisions and Spring module choices
- Highlight any potential issues or trade-offs
- Request clarification when requirements are ambiguous
- Provide context about Spring Boot configuration choices
- Alert when additional dependencies or configuration is needed
```

Please read this custom instruction carefully before starting the implementation of the prototypes. These instructions where generated with Claude Sonnet 4.5 based on the initial description of the project. You can further customize it to your needs or use your own prompt to generate a custom agent.

## Adding MCP servers

Right now our agent is stuck with the knowledge of the model we use. Furthermore there are no additional function calling capabilities (eg interacting with Azure CLI or external tools).

For this reason we will add MCP servers to our custom agent that can help us with additional knowledge and function calling capabilities. We can either leverage the internal marketplace of VS Code (https://code.visualstudio.com/docs/copilot/customization/mcp-servers) or use the GitHub MCP Registry with one click integration: https://github.com/mcp

We recommend going for at least the following MCP servers:

- **Azure MCP**: Provides knowledge about Azure services and can interact with Azure CLI to provision resources or fetch configurations: https://github.com/mcp/com.microsoft/azure

- **Context 7**: Context7 MCP pulls up-to-date, version-specific documentation and code examples straight from the source — and places them directly into your prompt: https://github.com/mcp/io.github.upstash/context7

- **Microsoft Learn MCP**: Provides access to Microsoft Learn documentation and tutorials for additional guidance: https://github.com/mcp/microsoftdocs/mcp

After you have added the MCP servers to VS Code you can enable them in your custom agent by adding them to the `tools` section of the custom instructions as shown in the example above.

![Add Tools to your agent](assets/add_tools.png)

**Be sure to enable the built-in tools completely as well to leverage the full power of GitHub Copilot.**

## Adjusting the prompt to leverage MCP servers

Please make sure to adjust your custom agent to leverage the MCP servers whenever possible before they start working on the implementation. You can do this by adding a note to the beginning of the prompt like this:

```markdown
Before starting the implementation, please leverage the available MCP servers to gather the latest information and best practices regarding Spring Boot, Java LTS 21, Maven, Docker, and Azure Container Apps. Use the knowledge from these MCP servers to inform your implementation decisions and ensure that the solution is up-to-date with current standards and practices.
```

Add that to the beginning of your custom agent prompt to make sure the agent leverages the MCP servers whenever possible.

# Implementation

With the custom agent and MCP servers in place we can now start the implementation of our prototypes.

## Prototype 1: Session Affinity

### Initial Setup

In the first prototype we will build a simple Spring Boot application that does not implement any session management at all. This will help us showcase the challenges faced when scaling a monolithic application without proper session management. What we want to achieve is to show that when we scale the application to multiple instances, the session state is lost and users are logged out or lose their session data.

We will leverage our custom agent to help us with the implementation. Start a new chat with your custom agent and provide the following input to it. **Be sure to have selected your custom agent from the dropdown in the chat window.**

```markdown

We want to build a simple Spring Boot application that does not implement any session management at all. The application should have the following features:
- A login endpoint that accepts username and password and creates a session
- A protected endpoint that returns user-specific data only if the user is logged in
- A logout endpoint that invalidates the session
- Use in-memory session management (default behavior of Spring Boot)
Please generate the complete codebase including the Maven `pom.xml`, application configuration, controllers, services, and any other necessary components. Also, provide a Dockerfile to containerize the application for deployment to Azure Container Apps.
- Build a simple UI using Thymeleaf to demonstrate login, protected content access, and logout functionality.
- Store that app in folder `prototype-1-no-session-management`
- Use Java LTS 21 and Spring Boot 3.x

```

The building should take a moment. Once it is done you should have a complete codebase for the first prototype in the folder `prototype-1-no-session-management`.

Check the chat window to see what has been built

![agent_finished_poc_1](assets/agent_finished_poc_1.png)

You should start the prototype to verify that everything is working as expected. If you have problems to start the prototype then ask the agent for help to troubleshoot the issues! 

### Deploying to Azure Container Apps and testing session loss

Once the application is working locally we can proceed to containerize it and deploy it to Azure Container Apps.
We will leverage the agent to help us here with the deployment. 

Let's see if it will interact appropriately with the Azure MCP server to provision the necessary resources and deploy the application with a replica count of 2 and NO session stickiness enabled.

Use the following prompt in the chat window of your custom agent:

```markdown
We have a Spring Boot application in the folder `prototype-1-no-session-management` that we want to deploy to Azure Container Apps and use the built in docker builder of Azure Container Apps. Please help us with the following tasks:
- Provision the necessary Azure resources including a Resource Group and Azure Container App Environment.
- We like to leverage the built in source with dockerfile deployment of azure container apps
- Deploy the Container App with a replica count of 2 and NO session stickiness enabled.
- Explain to us how we can test the application to verify that session loss occurs when scaling across multiple instances.
```

The result should be a complete deployment script that provisions the resources, builds and pushes the Docker image, and deploys the Container App with the specified configuration that helps you show session loss.

Leverage the agent again if you have problems to get the deployment working. In my case I had a `deploy.sh` script generated that I could run directly from the terminal to deploy the application.

```bash
# Navigate to the project directory
cd prototype-1-no-session-management
# Make deployment script executable (if not already)
chmod +x deploy.sh
# Run the deployment
./deploy.sh
```

Let's be realistic: There might be errors during deployment. If that is the case leverage the agent to help you troubleshoot the issues. We suggest to nudge the agent with the error messages you get during deployment to get help on how to fix them.

One of the issues that might occur: 

- The agent might try to use docker to build and push the image. **Remember: Docker is NOT required for this deployment method!** You can simply use `az containerapp up` with source code or JAR file and it will leverage buildpacks to build the container image for you automatically without any Docker files or manual Docker builds! Tell the agent to use that method instead.

- Java 21 support: Make sure that the agent is aware that we want to use Java LTS 21. The buildpacks need to know that as well. You can pass the build environment variable `BP_JVM_VERSION=21` to `az containerapp up` to make sure the right Java version is used. Or ask it to look this info up from the Azure MCP server and/or MS Docs.

- When testing the app you cannot login. The CSRF protection might an issue here. Ask the agent to analyze the problem

**The goal should be ONE deploy.sh file that is doing the infrastructure provisioning and deployment of the Container App and an URL that you can visit in your browser!**

You will see that when you access the application URL that in most cases you are not able to login. To prove that session loss is the problem **you should scale the container app down to 1 replica and try to login again. This time it should work!**

Leverage the agent to scale it down to 1 replica:

```markdown
Please help us to scale down the Container App to 1 replica!
```

Once you have verified that scaling down to 1 replica makes the login work you have proven that session loss is the problem when scaling to multiple instances without session management.

### Enabling Session Affinity to solve the problem

To solve the session loss problem we can enable session affinity (sticky sessions) in Azure Container Apps. This will ensure that requests from the same user are always routed to the same instance, preserving session state.

First of all ask the agent to help you enable sticky sessions for the Container App:

```markdown
Please help us to enable sticky sessions for the Container App to solve the session loss problem!
Create a deployment script `enable_sticky_sessions.sh` that we can run from the terminal to enable sticky sessions.
```

Afterwards ask the agent to give you the link to the portal so that you can verify that sticky sessions are enabled:

```markdown
Please provide us with the direct link to the Azure Portal page of the Container App so that we can verify that sticky sessions are enabled!
```

Here you can see the sticky sessions enabled in the portal:
![sticky_sessions_enabled](assets/session_stickiness.png)

## Prototype 2: Externalized Session Management with Azure Managed Redis

In the second prototype we will build a Spring Boot application that uses externalized session management with Azure Managed Redis. This will help us showcase how to properly manage sessions in a scalable way across multiple instances and not using sticky sessions. 

We will leverage our custom agent to help us with the implementation. Start a **new chat** with your custom agent and provide the following input to it. **Be sure to have selected your custom agent from the dropdown in the chat window.**

### Implementation

```markdown
We want to build a simple Spring Boot application that uses externalized session management with Azure Managed Redis. Please copy our existing prototype from `prototype-1-no-session-management` and modify it to use Spring Session with Redis for session management. The application should have the same features as before - including the infra folder with a bicep script:
- A login endpoint that accepts username and password and creates a session
- A protected endpoint that returns user-specific data only if the user is logged in
- A logout endpoint that invalidates the session
- Use Azure Managed Redis for session storage
Please generate the complete codebase including the Maven `pom.xml`, application configuration, controllers, services, and any other necessary components. Also, provide a Dockerfile to containerize the application for deployment to Azure Container Apps.
- Build a simple UI using Thymeleaf to demonstrate login, protected content access, and logout functionality.
- Store that app in folder `prototype-2-redis-session-management`
- Use Java LTS 21 and Spring Boot 3.x
- Keep as much as possible from the existing codebase
```

The agent will take its time to build the new codebase. Once it is done you should have a complete codebase for the second prototype in the folder `prototype-2-redis-session-management`.

**Let the agent deploy the solution to Azure Container Apps with a prompt!**

There still might be some issues during deployment. If that is the case leverage the agent to help you troubleshoot the issues. We suggest to nudge the agent with the error messages you get during deployment to get help on how to fix them.

One of the issues that might occur:

- The agent might try to create an ACR in the bicep script. This is NOT required for this deployment method! You can simply use `az containerapp up` with JAR and dockerfile and it will leverage buildpacks to build the container image for you automatically. Furthermore the `az containerapp up` command will automatically create a temporary ACR for you behind the scenes. Tell the agent to remove the ACR creation from the bicep script!

- Check if you have multiple replicas enabled for the Container App. This is required to prove that session management is working across multiple instances.

- Disable session stickiness for the Container App to prove that session management is working without sticky sessions. 

- Always tell the agent to make the adjustments in your `deploy.sh` script so that you have ONE script that does everything for you!

### Verifying session management with Redis

Once the application is deployed you can access the application URL in your browser. You should be able to login successfully even with multiple replicas and no sticky sessions enabled. This proves that externalized session management with Azure Managed Redis is working as expected. Ask the agent to get the portal url and check if multiple instances are there, session stickiness is disabled and Redis is connected properly.

# Creating a summary of the prototype demo flow

## Instructions to showcase the prototypes

Let the agent build a small readme for you that helps you showcase both prototypes to your customers. Use the following prompt in a new chat window of your custom agent:

```markdown

Please help us to build a small readme that helps us to showcase both prototypes to our customers. The readme should include instructions on how to deploy and test both prototypes, highlighting the differences between session affinity and externalized session management with Redis.

- It is also important to have a small table that summarizes the key differences between both approaches including pros and cons.

- It should have a nice step-by-step structure with clear instructions.

- Save this readme in the root folder of the repository as `CUSTOMER_README.md`.

```

You should have a lovely readme in the root folder of your repository now that you can share with your customers to showcase both prototypes and the differences between session affinity and externalized session management with Redis.

# Clean up

## Of Resources

Remember to clean up the Azure resources you have created to avoid unnecessary costs. You can do this by deleting the resource group that contains all the resources for the prototypes.

Let the agent help you with a prompt:

```markdown
Please help us to build a deployment script `cleanup.sh` that deletes all the resource groups containing all the resources for the prototypes within this repository to avoid unnecessary costs.
```

Another solution would be to tell the agent to leverage Azure MCP server to interact with Azure CLI to delete the resources directly from the chat window.

```markdown
Please help us to delete all the resource groups containing all the resources for the prototypes within this repository to avoid unnecessary costs.
```

## Of Local Files

Tell the agent to remove unnecessary local files that where created during the prototype development to keep your repository clean. It should run through the repository and remove any temporary files or folders that are not needed anymore. Furthermore it should create a `.gitignore` file to avoid committing unnecessary files in the future.:

```markdown
Please help us to clean up the local repository by removing any temporary files or folders that are not needed anymore. Furthermore please create a `.gitignore` file to avoid committing unnecessary files in the future.

Please remove all md files except of those in the root and .github folder and the README.md file.
```

