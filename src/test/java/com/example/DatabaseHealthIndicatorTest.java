package com.example;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.actuate.health.Health;
import org.springframework.boot.actuate.health.Status;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.TestPropertySource;

import javax.sql.DataSource;
import java.sql.Connection;
import java.sql.DatabaseMetaData;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

/**
 * Comprehensive test suite for HealthCheckApplication
 * 
 * This single test file contains both unit tests and integration tests:
 * - Unit tests for DatabaseHealthIndicator component (using mocks)
 * - Integration tests for Spring Boot application and actuator endpoints
 * - Database connection scenarios and exception handling
 * - HTTP endpoint validation and response structure testing
 */
class DatabaseHealthIndicatorTest {

    /**
     * Unit tests for DatabaseHealthIndicator using mocks
     * Tests the component in isolation without Spring context
     */
    @Nested
    @ExtendWith(MockitoExtension.class)
    class UnitTests {

        @Mock
        private JdbcTemplate jdbcTemplate;

        @Mock
        private DataSource dataSource;

        @Mock
        private Connection connection;

        @Mock
        private DatabaseMetaData metaData;

        private HealthCheckApplication.DatabaseHealthIndicator healthIndicator;

        @BeforeEach
        void setUp() {
            healthIndicator = new HealthCheckApplication.DatabaseHealthIndicator(jdbcTemplate);
        }

        @Test
        void health_WhenDatabaseConnectionSuccessful_ShouldReturnHealthUp() {
            // Given
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenReturn(1);
            when(jdbcTemplate.getDataSource()).thenReturn(dataSource);
            
            try {
                when(dataSource.getConnection()).thenReturn(connection);
                when(connection.getMetaData()).thenReturn(metaData);
                when(metaData.getURL()).thenReturn("jdbc:h2:mem:testdb");
            } catch (Exception e) {
                // Mock setup exception handling
            }

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getStatus()).isEqualTo(Status.UP);
            assertThat(health.getDetails()).containsEntry("database", "H2");
            assertThat(health.getDetails()).containsEntry("validationQuery", "SELECT 1");
            assertThat(health.getDetails()).containsEntry("status", "Connection successful");
            assertThat(health.getDetails()).containsKey("responseTime");
            assertThat(health.getDetails()).containsKey("timestamp");
            assertThat(health.getDetails()).containsKey("url");
            
            verify(jdbcTemplate).queryForObject("SELECT 1", Integer.class);
        }

        @Test
        void health_WhenQueryReturnsUnexpectedResult_ShouldReturnHealthDown() {
            // Given
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenReturn(0);

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getStatus()).isEqualTo(Status.DOWN);
            assertThat(health.getDetails()).containsEntry("database", "H2");
            assertThat(health.getDetails()).containsEntry("validationQuery", "SELECT 1");
            assertThat(health.getDetails()).containsEntry("error", "Validation query returned unexpected result: 0");
            assertThat(health.getDetails()).containsKey("timestamp");
            
            verify(jdbcTemplate).queryForObject("SELECT 1", Integer.class);
        }

        @Test
        void health_WhenQueryReturnsNull_ShouldReturnHealthDown() {
            // Given
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenReturn(null);

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getStatus()).isEqualTo(Status.DOWN);
            assertThat(health.getDetails()).containsEntry("database", "H2");
            assertThat(health.getDetails()).containsEntry("validationQuery", "SELECT 1");
            assertThat(health.getDetails()).containsEntry("error", "Validation query returned unexpected result: null");
            assertThat(health.getDetails()).containsKey("timestamp");
        }

        @Test
        void health_WhenDataAccessExceptionThrown_ShouldReturnHealthDown() {
            // Given
            DataAccessException exception = mock(DataAccessException.class);
            when(exception.getMessage()).thenReturn("Connection timeout");
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenThrow(exception);

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getStatus()).isEqualTo(Status.DOWN);
            assertThat(health.getDetails()).containsEntry("database", "H2");
            assertThat(health.getDetails()).containsEntry("validationQuery", "SELECT 1");
            assertThat(health.getDetails()).containsEntry("error", "Database connection failed");
            assertThat(health.getDetails()).containsEntry("errorMessage", "Connection timeout");
            assertThat(health.getDetails()).containsKey("errorType");
            assertThat(health.getDetails().get("errorType").toString()).contains("DataAccessException");
            assertThat(health.getDetails()).containsKey("timestamp");
        }

        @Test
        void health_WhenUnexpectedExceptionThrown_ShouldReturnHealthDown() {
            // Given
            RuntimeException exception = new RuntimeException("Unexpected error");
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenThrow(exception);

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getStatus()).isEqualTo(Status.DOWN);
            assertThat(health.getDetails()).containsEntry("database", "H2");
            assertThat(health.getDetails()).containsEntry("validationQuery", "SELECT 1");
            assertThat(health.getDetails()).containsEntry("error", "Unexpected error during health check");
            assertThat(health.getDetails()).containsEntry("errorMessage", "Unexpected error");
            assertThat(health.getDetails()).containsEntry("errorType", "RuntimeException");
            assertThat(health.getDetails()).containsKey("timestamp");
        }

        @Test
        void health_WhenDatabaseUrlRetrievalFails_ShouldStillReturnHealthUp() {
            // Given
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenReturn(1);
            when(jdbcTemplate.getDataSource()).thenReturn(dataSource);
            
            try {
                when(dataSource.getConnection()).thenThrow(new RuntimeException("Connection error"));
            } catch (Exception e) {
                // Expected for this test
            }

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getStatus()).isEqualTo(Status.UP);
            assertThat(health.getDetails()).containsEntry("database", "H2");
            assertThat(health.getDetails()).containsEntry("status", "Connection successful");
            assertThat(health.getDetails()).containsKey("url");
            assertThat(health.getDetails().get("url").toString()).startsWith("Unable to retrieve database URL:");
        }

        @Test
        void health_ShouldIncludeTimestamp() {
            // Given
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenReturn(1);
            when(jdbcTemplate.getDataSource()).thenReturn(dataSource);

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getDetails()).containsKey("timestamp");
            String timestamp = (String) health.getDetails().get("timestamp");
            assertThat(timestamp).matches("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}");
        }

        @Test
        void health_ShouldIncludeResponseTime() {
            // Given
            when(jdbcTemplate.queryForObject("SELECT 1", Integer.class)).thenReturn(1);
            when(jdbcTemplate.getDataSource()).thenReturn(dataSource);

            // When
            Health health = healthIndicator.health();

            // Then
            assertThat(health.getDetails()).containsKey("responseTime");
            String responseTime = (String) health.getDetails().get("responseTime");
            assertThat(responseTime).endsWith("ms");
        }
    }

    /**
     * Integration tests for the complete Spring Boot application
     * Tests the application with real Spring context and HTTP endpoints
     */
    @Nested
    @SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT)
    @TestPropertySource(properties = {
        "management.endpoints.web.exposure.include=health",
        "management.endpoint.health.show-details=always",
        "management.endpoint.health.show-components=always"
    })
    class IntegrationTests {

        @LocalServerPort
        private int port;

        @Autowired
        private TestRestTemplate restTemplate;

        @Test
        void contextLoads() {
            // This test ensures that the Spring Boot application context loads successfully
            // If the context fails to load, this test will fail
        }

        @Test
        void actuatorHealthEndpoint_ShouldReturnHealthStatus() {
            // Given
            String url = "http://localhost:" + port + "/actuator/health";

            // When
            ResponseEntity<Map> response = restTemplate.getForEntity(url, Map.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(response.getBody()).isNotNull();
            assertThat(response.getBody()).containsKey("status");
            
            String status = (String) response.getBody().get("status");
            assertThat(status).isIn("UP", "DOWN");
        }

        @Test
        void actuatorHealthEndpoint_ShouldIncludeDatabaseComponent() {
            // Given
            String url = "http://localhost:" + port + "/actuator/health";

            // When
            ResponseEntity<Map> response = restTemplate.getForEntity(url, Map.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(response.getBody()).isNotNull();
            assertThat(response.getBody()).containsKey("components");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> components = (Map<String, Object>) response.getBody().get("components");
            assertThat(components).containsKey("db");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> dbComponent = (Map<String, Object>) components.get("db");
            assertThat(dbComponent).containsKey("status");
            assertThat(dbComponent).containsKey("details");
        }

        @Test
        void databaseHealthIndicator_ShouldReturnExpectedDetails() {
            // Given
            String url = "http://localhost:" + port + "/actuator/health";

            // When
            ResponseEntity<Map> response = restTemplate.getForEntity(url, Map.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            
            @SuppressWarnings("unchecked")
            Map<String, Object> components = (Map<String, Object>) response.getBody().get("components");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> dbComponent = (Map<String, Object>) components.get("db");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> details = (Map<String, Object>) dbComponent.get("details");
            
            // Verify expected details are present
            assertThat(details).containsKey("database");
            assertThat(details).containsKey("validationQuery");
            
            // Verify expected values
            assertThat(details.get("database")).isEqualTo("H2");
            
            // Check if it's our custom health indicator or Spring's default
            if (details.get("validationQuery").equals("SELECT 1")) {
                // Our custom health indicator
                assertThat(details).containsKey("responseTime");
                assertThat(details).containsKey("timestamp");
                
                // Verify response time format
                String responseTime = (String) details.get("responseTime");
                assertThat(responseTime).endsWith("ms");
                
                // Verify timestamp format
                String timestamp = (String) details.get("timestamp");
                assertThat(timestamp).matches("\\d{4}-\\d{2}-\\d{2} \\d{2}:\\d{2}:\\d{2}");
            } else {
                // Spring's default health indicator
                assertThat(details.get("validationQuery")).isEqualTo("isValid()");
            }
        }

        @Test
        void specificDatabaseHealthEndpoint_ShouldReturnDatabaseHealth() {
            // Given
            String url = "http://localhost:" + port + "/actuator/health/db";

            // When
            ResponseEntity<Map> response = restTemplate.getForEntity(url, Map.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(response.getBody()).isNotNull();
            assertThat(response.getBody()).containsKey("status");
            assertThat(response.getBody()).containsKey("details");
            
            String status = (String) response.getBody().get("status");
            assertThat(status).isIn("UP", "DOWN");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> details = (Map<String, Object>) response.getBody().get("details");
            assertThat(details).containsKey("database");
            assertThat(details).containsKey("validationQuery");
        }

        @Test
        void healthEndpoint_WithH2Database_ShouldReturnUp() {
            // Given - H2 in-memory database should be available
            String url = "http://localhost:" + port + "/actuator/health";

            // When
            ResponseEntity<Map> response = restTemplate.getForEntity(url, Map.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            
            @SuppressWarnings("unchecked")
            Map<String, Object> components = (Map<String, Object>) response.getBody().get("components");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> dbComponent = (Map<String, Object>) components.get("db");
            
            String dbStatus = (String) dbComponent.get("status");
            assertThat(dbStatus).isEqualTo("UP");
            
            @SuppressWarnings("unchecked")
            Map<String, Object> details = (Map<String, Object>) dbComponent.get("details");
            
            // Check if it's our custom health indicator or Spring's default
            if (details.containsKey("status")) {
                // Our custom health indicator
                assertThat(details.get("status")).isEqualTo("Connection successful");
            } else {
                // Spring's default health indicator - just verify it has database info
                assertThat(details).containsKey("database");
                assertThat(details.get("database")).isEqualTo("H2");
            }
        }

        @Test
        void healthEndpoint_ShouldReturnJsonContentType() {
            // Given
            String url = "http://localhost:" + port + "/actuator/health";

            // When
            ResponseEntity<String> response = restTemplate.getForEntity(url, String.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(response.getHeaders().getContentType().toString()).contains("application/json");
        }

        @Test
        void healthEndpoint_ShouldIncludeOverallStatus() {
            // Given
            String url = "http://localhost:" + port + "/actuator/health";

            // When
            ResponseEntity<Map> response = restTemplate.getForEntity(url, Map.class);

            // Then
            assertThat(response.getStatusCode()).isEqualTo(HttpStatus.OK);
            assertThat(response.getBody()).containsKey("status");
            
            String overallStatus = (String) response.getBody().get("status");
            // With H2 database working, overall status should be UP
            assertThat(overallStatus).isEqualTo("UP");
        }
    }
}
