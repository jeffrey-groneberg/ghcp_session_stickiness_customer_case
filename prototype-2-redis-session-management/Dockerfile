# Build stage
FROM maven:3.9-eclipse-temurin-21-alpine AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN mvn clean package -DskipTests

# Runtime stage
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Copy the application JAR
COPY --from=build /app/target/session-demo-redis-management-*.jar app.jar

# Environment variables for Redis connection (can be overridden at runtime)
ENV REDIS_HOST=localhost
ENV REDIS_PORT=10000
ENV REDIS_PASSWORD=
ENV REDIS_USERNAME=
ENV REDIS_SSL_ENABLED=true

# Expose application port
EXPOSE 8080

# Health check for container orchestration
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
  CMD wget --no-verbose --tries=1 --spider http://localhost:8080/actuator/health || exit 1

# Run the application
ENTRYPOINT ["java", "-jar", "app.jar"]
