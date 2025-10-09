package com.example;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.actuate.health.Health;
import org.springframework.boot.actuate.health.HealthIndicator;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataAccessException;

import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Spring Boot Application with Custom Database Health Indicator
 * 
 * This single file contains:
 * - Main Spring Boot application class
 * - Custom database health indicator implementation
 * - All necessary configuration for H2 database health checking
 */
@SpringBootApplication
public class HealthCheckApplication {

    public static void main(String[] args) {
        SpringApplication.run(HealthCheckApplication.class, args);
        System.out.println("\n=== Spring Boot Application Started ===");
        System.out.println("Health endpoints available at:");
        System.out.println("- http://localhost:8080/actuator/health");
        System.out.println("- http://localhost:8080/actuator/health/db");
        System.out.println("=======================================\n");
    }

    /**
     * Custom Database Health Indicator
     * 
     * This component implements the HealthIndicator interface to provide
     * database connectivity status to Spring Boot Actuator.
     */
    @Component("db")
    public static class DatabaseHealthIndicator implements HealthIndicator {

        private final JdbcTemplate jdbcTemplate;
        private static final String VALIDATION_QUERY = "SELECT 1";

        @Autowired
        public DatabaseHealthIndicator(JdbcTemplate jdbcTemplate) {
            this.jdbcTemplate = jdbcTemplate;
        }

        @Override
        public Health health() {
            try {
                // Record start time for response time calculation
                long startTime = System.currentTimeMillis();
                
                // Execute validation query
                Integer result = jdbcTemplate.queryForObject(VALIDATION_QUERY, Integer.class);
                
                // Calculate response time
                long responseTime = System.currentTimeMillis() - startTime;
                
                // Verify query result
                if (result != null && result == 1) {
                    return Health.up()
                            .withDetail("database", "H2")
                            .withDetail("validationQuery", VALIDATION_QUERY)
                            .withDetail("responseTime", responseTime + "ms")
                            .withDetail("status", "Connection successful")
                            .withDetail("timestamp", getCurrentTimestamp())
                            .withDetail("url", getDatabaseUrl())
                            .build();
                } else {
                    return Health.down()
                            .withDetail("database", "H2")
                            .withDetail("validationQuery", VALIDATION_QUERY)
                            .withDetail("error", "Validation query returned unexpected result: " + result)
                            .withDetail("timestamp", getCurrentTimestamp())
                            .build();
                }
                
            } catch (DataAccessException e) {
                return Health.down()
                        .withDetail("database", "H2")
                        .withDetail("validationQuery", VALIDATION_QUERY)
                        .withDetail("error", "Database connection failed")
                        .withDetail("errorMessage", e.getMessage())
                        .withDetail("errorType", e.getClass().getSimpleName())
                        .withDetail("timestamp", getCurrentTimestamp())
                        .build();
                        
            } catch (Exception e) {
                return Health.down()
                        .withDetail("database", "H2")
                        .withDetail("validationQuery", VALIDATION_QUERY)
                        .withDetail("error", "Unexpected error during health check")
                        .withDetail("errorMessage", e.getMessage())
                        .withDetail("errorType", e.getClass().getSimpleName())
                        .withDetail("timestamp", getCurrentTimestamp())
                        .build();
            }
        }

        /**
         * Get current timestamp for health check details
         */
        private String getCurrentTimestamp() {
            return LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));
        }

        /**
         * Get database URL information
         */
        private String getDatabaseUrl() {
            try {
                return jdbcTemplate.getDataSource().getConnection().getMetaData().getURL();
            } catch (Exception e) {
                return "Unable to retrieve database URL: " + e.getMessage();
            }
        }
    }
}
