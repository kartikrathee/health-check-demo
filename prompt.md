# Spring Boot Actuator Custom Database Health Indicator - Single File Solution

## Overview

Create a single-file Spring Boot application that implements a custom database health indicator for Spring Boot Actuator.

## Technical Specifications

- **Java Version**: 17
- **Build Tool**: Maven
- **Database**: H2 in-memory database
- **Architecture**: Single Java file containing all components
- **Framework**: Spring Boot with Actuator integration

## Implementation Requirements

### 1. Single Java File (HealthCheckApplication.java)

The main file should contain:

- Main Spring Boot application class with `@SpringBootApplication`
- Custom health indicator as inner class implementing `HealthIndicator` interface
- Database health check using `SELECT 1` validation query
- Proper error handling for database connectivity issues

### 2. Health Indicator Functionality

- **Component Name**: "db"
- **Validation Query**: Execute lightweight `SELECT 1` query for validation
- **Success Response**: Return `Health.up()` with database metadata when query succeeds
- **Failure Response**: Return `Health.down()` with error details when query fails
- **Additional Details**: Include response time and database information in health details

### 3. Maven Configuration (pom.xml)

Required dependencies:

- Spring Boot parent
- `spring-boot-starter-web`
- `spring-boot-starter-actuator`
- `spring-boot-starter-data-jdbc`
- `h2` database
- Java 17 configuration

### 4. Application Configuration (application.yml)

Configuration should include:

- Enable actuator health endpoint
- Configure H2 database connection
- Expose health endpoint details
- Set appropriate logging levels

## Expected Behavior

### Endpoints

- `/actuator/health` - Shows overall health including "db" component
- `/actuator/health/db` - Shows detailed database health status

### Health Status

- **UP**: When database is accessible
- **DOWN**: When database connection fails
- **Details**: Include meaningful error messages and database connection details

### Sample Response Format

```json
{
  "status": "UP",
  "components": {
    "db": {
      "status": "UP",
      "details": {
        "database": "H2",
        "validationQuery": "SELECT 1",
        "responseTime": "5ms",
        "url": "jdbc:h2:mem:testdb"
      }
    }
  }
}
```

## Deliverables

### File Structure

```
├── HealthCheckApplication.java  # Single file with all components (~100-150 lines)
├── pom.xml                     # Maven configuration
└── application.yml             # Application properties
```

### Running the Application

The solution should be runnable with:

```bash
mvn spring-boot:run
```

### Testing

Test the implementation by accessing:

- `http://localhost:8080/actuator/health`
- `http://localhost:8080/actuator/health/db`

## Skills Demonstrated

- Spring Boot Actuator integration
- Custom health indicator implementation
- Database connectivity validation patterns
- Proper error handling and reporting
- Single-file application architecture
- Maven project configuration
- Spring Boot configuration management

## Success Criteria

- ✅ Single Java file contains all necessary components
- ✅ Health indicator properly validates database connectivity
- ✅ Actuator endpoints return correct health status
- ✅ Application runs successfully with `mvn spring-boot:run`
- ✅ Proper error handling for database failures
- ✅ Meaningful health status details included
