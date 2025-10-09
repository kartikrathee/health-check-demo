#!/bin/bash
# Shell script to build, test, and validate the Spring Boot Actuator Health Indicator project

set -e

# Color codes for output formatting
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

print_status() { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }
print_header() {
    echo -e "\n${BLUE}================================${NC}"
    echo -e "${BLUE} $1${NC}"
    echo -e "${BLUE}================================${NC}\n"
}

check_maven() {
    print_status "Checking Maven installation..."
    if ! command -v mvn &> /dev/null; then
        print_error "Maven is not installed or not in PATH"
        exit 1
    fi
    print_success "Maven found: $(mvn -version | head -n 1)"
}

check_java() {
    print_status "Checking Java installation..."
    if ! command -v java &> /dev/null; then
        print_error "Java is not installed or not in PATH"
        exit 1
    fi
    
    # Check Java version (should be 17 or higher for this project)
    java_version=$(java -version 2>&1 | head -n 1 | cut -d'"' -f2 | cut -d'.' -f1)
    if [[ "$java_version" -lt 17 ]]; then
        print_warning "Java version $java_version detected. This project requires Java 17 or higher."
        print_warning "Some features may not work correctly."
    else
        print_success "Java found: $(java -version 2>&1 | head -n 1)"
    fi
}

validate_project_structure() {
    print_status "Validating project structure..."
    required_files=(
        "pom.xml"
        "src/main/java/com/example/HealthCheckApplication.java"
        "src/main/resources/application.yml"
        "src/test/java/com/example/DatabaseHealthIndicatorTest.java"
        "src/test/resources/application-test.yml"
    )
    
    for file in "${required_files[@]}"; do
        if [[ ! -f "$file" ]]; then
            print_error "Required file missing: $file"
            exit 1
        fi
    done
    
    # Check for HealthIndicator implementation
    if grep -q "HealthIndicator" src/main/java/com/example/HealthCheckApplication.java; then
        print_success "HealthIndicator implementation found"
    else
        print_error "HealthIndicator implementation not found in HealthCheckApplication.java"
        exit 1
    fi
    
    # Check for DatabaseHealthIndicator class
    if grep -q "class DatabaseHealthIndicator" src/main/java/com/example/HealthCheckApplication.java; then
        print_success "DatabaseHealthIndicator class found"
    else
        print_error "DatabaseHealthIndicator class not found in HealthCheckApplication.java"
        exit 1
    fi
    
    # Check for Spring Boot Actuator configuration
    if grep -q "spring-boot-starter-actuator" pom.xml; then
        print_success "Spring Boot Actuator dependency found"
    else
        print_error "Spring Boot Actuator dependency not found in pom.xml"
        exit 1
    fi
    
    print_success "Project structure validation passed"
}

clean_project() {
    print_status "Cleaning project..."
    mvn clean > /dev/null 2>&1 && print_success "Project cleaned successfully"
}

build_project() {
    print_status "Building project..."
    mvn compile -q && print_success "Project compiled successfully"
}

run_tests() {
    print_status "Running tests..."
    if mvn test -q > test_output.log 2>&1; then
        print_success "All tests passed"
        # Show summary from Surefire reports
        total_tests=0
        total_failures=0
        total_errors=0
        
        for report in target/surefire-reports/TEST-*.xml; do
            if [[ -f "$report" ]]; then
                test_count=$(grep -o 'tests="[0-9]*"' "$report" | grep -o '[0-9]*' | head -1)
                failures=$(grep -o 'failures="[0-9]*"' "$report" | grep -o '[0-9]*' | head -1)
                errors=$(grep -o 'errors="[0-9]*"' "$report" | grep -o '[0-9]*' | head -1)
                
                # Handle empty values
                test_count=${test_count:-0}
                failures=${failures:-0}
                errors=${errors:-0}
                
                total_tests=$((total_tests + test_count))
                total_failures=$((total_failures + failures))
                total_errors=$((total_errors + errors))
            fi
        done
        
        print_success "Test Summary: $total_tests tests run, $total_failures failures, $total_errors errors"
        
        # Check for specific HealthIndicator tests
        if grep -q "DatabaseHealthIndicator" target/surefire-reports/*.txt 2>/dev/null; then
            print_success "DatabaseHealthIndicator tests executed"
        fi
    else
        print_error "Tests failed"
        echo "Test output:"
        cat test_output.log
        exit 1
    fi
}

check_dependencies() {
    print_status "Checking project dependencies..."
    mvn dependency:resolve -q > /dev/null 2>&1 && print_success "All dependencies resolved successfully"
    
    # Check for key dependencies
    print_status "Verifying key dependencies..."
    if mvn dependency:list -q | grep -q "spring-boot-starter-web"; then
        print_success "Spring Boot Web starter found"
    else
        print_warning "Spring Boot Web starter not found"
    fi
    
    if mvn dependency:list -q | grep -q "spring-boot-starter-actuator"; then
        print_success "Spring Boot Actuator starter found"
    else
        print_error "Spring Boot Actuator starter not found"
        exit 1
    fi
    
    if mvn dependency:list -q | grep -q "spring-boot-starter-data-jdbc"; then
        print_success "Spring Boot Data JDBC starter found"
    else
        print_warning "Spring Boot Data JDBC starter not found"
    fi
    
    if mvn dependency:list -q | grep -q "h2"; then
        print_success "H2 Database found"
    else
        print_warning "H2 Database not found"
    fi
    
    if mvn dependency:list -q | grep -q "spring-boot-starter-test"; then
        print_success "Spring Boot Test starter found"
    else
        print_warning "Spring Boot Test starter not found"
    fi
}

validate_health_indicator() {
    print_status "Validating Health Indicator implementation..."
    
    # Check for health() method
    if grep -q "public Health health()" src/main/java/com/example/HealthCheckApplication.java; then
        print_success "health() method found"
    else
        print_error "health() method not found"
        exit 1
    fi
    
    # Check for validation query
    if grep -q "SELECT 1" src/main/java/com/example/HealthCheckApplication.java; then
        print_success "Database validation query found"
    else
        print_warning "Database validation query not found"
    fi
    
    # Check for @Component annotation
    if grep -q "@Component.*db" src/main/java/com/example/HealthCheckApplication.java; then
        print_success "Component annotation with 'db' name found"
    else
        print_warning "Component annotation with 'db' name not found"
    fi
    
    print_success "Health Indicator validation passed"
}

validate_actuator_config() {
    print_status "Validating Actuator configuration..."
    
    # Check application.yml for actuator configuration
    if grep -q "management:" src/main/resources/application.yml; then
        print_success "Actuator management configuration found"
    else
        print_warning "Actuator management configuration not found"
    fi
    
    if grep -q "health" src/main/resources/application.yml; then
        print_success "Health endpoint configuration found"
    else
        print_warning "Health endpoint configuration not found"
    fi
    
    # Check test configuration
    if grep -q "management:" src/test/resources/application-test.yml; then
        print_success "Test actuator configuration found"
    else
        print_warning "Test actuator configuration not found"
    fi
}

generate_report() {
    print_status "Generating validation report..."
    echo "Project Validation Report" > validation_report.txt
    echo "=========================" >> validation_report.txt
    echo "Date: $(date)" >> validation_report.txt
    echo "Project: Spring Boot Actuator Health Indicator Demo" >> validation_report.txt
    echo "Artifact ID: health-check-demo" >> validation_report.txt
    echo "" >> validation_report.txt

    echo "Maven Version:" >> validation_report.txt
    mvn -version >> validation_report.txt 2>&1
    echo "" >> validation_report.txt

    echo "Java Version:" >> validation_report.txt
    java -version >> validation_report.txt 2>&1
    echo "" >> validation_report.txt

    echo "Project Dependencies:" >> validation_report.txt
    mvn dependency:list -q >> validation_report.txt 2>&1
    echo "" >> validation_report.txt

    echo "Test Results Summary:" >> validation_report.txt
    for report in target/surefire-reports/TEST-*.xml; do
        if [[ -f "$report" ]]; then
            echo "Test Results Summary ($(basename "$report")):" >> validation_report.txt
            grep -E "(tests=|failures=|errors=|time=)" "$report" >> validation_report.txt 2>/dev/null || echo "No test results found" >> validation_report.txt
        fi
    done
    
    echo "" >> validation_report.txt
    echo "Health Indicator Implementation Status:" >> validation_report.txt
    if grep -q "DatabaseHealthIndicator" src/main/java/com/example/HealthCheckApplication.java; then
        echo "✓ DatabaseHealthIndicator class found" >> validation_report.txt
    else
        echo "✗ DatabaseHealthIndicator class not found" >> validation_report.txt
    fi
    
    if grep -q "public Health health()" src/main/java/com/example/HealthCheckApplication.java; then
        echo "✓ health() method implemented" >> validation_report.txt
    else
        echo "✗ health() method not found" >> validation_report.txt
    fi
    
    if grep -q "SELECT 1" src/main/java/com/example/HealthCheckApplication.java; then
        echo "✓ Database validation query implemented" >> validation_report.txt
    else
        echo "✗ Database validation query not found" >> validation_report.txt
    fi
    
    if grep -q "@Component.*db" src/main/java/com/example/HealthCheckApplication.java; then
        echo "✓ Component annotation with 'db' name found" >> validation_report.txt
    else
        echo "✗ Component annotation with 'db' name not found" >> validation_report.txt
    fi

    print_success "Report generated: validation_report.txt"
}

run_application_test() {
    print_status "Testing application startup..."
    
    # Try to compile and package the application
    if mvn package -q -DskipTests > package_output.log 2>&1; then
        print_success "Application packaging successful"
        
        # Check if JAR file was created
        if [[ -f "target/health-check-demo-1.0.0.jar" ]]; then
            print_success "JAR file created successfully"
        else
            print_warning "JAR file not found in expected location"
        fi
    else
        print_warning "Application packaging failed"
        echo "Package output:"
        cat package_output.log
    fi
}

test_health_endpoints() {
    print_status "Testing health endpoints (if application is running)..."
    
    # Check if application is running on port 8080
    if curl -s http://localhost:8080/actuator/health > /dev/null 2>&1; then
        print_success "Health endpoint is accessible"
        
        # Test specific database health endpoint
        if curl -s http://localhost:8080/actuator/health/db > /dev/null 2>&1; then
            print_success "Database health endpoint is accessible"
        else
            print_warning "Database health endpoint not accessible"
        fi
    else
        print_warning "Application not running or health endpoint not accessible"
        print_status "To test endpoints manually, run: mvn spring-boot:run"
        print_status "Then access: http://localhost:8080/actuator/health"
    fi
}

cleanup() {
    print_status "Cleaning up temporary files..."
    rm -f test_output.log package_output.log
    print_success "Cleanup completed"
}

main() {
    print_header "Spring Boot Actuator Health Indicator Project Validation"
    
    check_java
    check_maven
    validate_project_structure
    clean_project
    check_dependencies
    build_project
    validate_health_indicator
    validate_actuator_config
    run_tests
    run_application_test
    test_health_endpoints
    generate_report
    
    print_success "All validations passed successfully!"
    print_status "The Health Indicator implementation is ready for demonstration."
    print_status "Run 'mvn spring-boot:run' to start the application and test the endpoints:"
    print_status "  - http://localhost:8080/actuator/health"
    print_status "  - http://localhost:8080/actuator/health/db"
    cleanup
}

trap cleanup EXIT
main "$@"
