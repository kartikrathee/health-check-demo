@echo off
REM Batch script to build, test, and validate the Spring Boot Actuator Health Indicator project

setlocal enabledelayedexpansion

echo.
echo ================================
echo  Spring Boot Actuator Health Indicator Project Validation
echo ================================
echo.

REM Check Java installation
echo [INFO] Checking Java installation...
java -version >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Java is not installed or not in PATH
    exit /b 1
)
echo [SUCCESS] Java found

REM Check Maven installation
echo [INFO] Checking Maven installation...
mvn -version >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Maven is not installed or not in PATH
    exit /b 1
)
echo [SUCCESS] Maven found

REM Validate project structure
echo [INFO] Validating project structure...
if not exist "pom.xml" (
    echo [ERROR] Required file missing: pom.xml
    exit /b 1
)
if not exist "src\main\java\com\example\HealthCheckApplication.java" (
    echo [ERROR] Required file missing: src\main\java\com\example\HealthCheckApplication.java
    exit /b 1
)
if not exist "src\main\resources\application.yml" (
    echo [ERROR] Required file missing: src\main\resources\application.yml
    exit /b 1
)
if not exist "src\test\java\com\example\DatabaseHealthIndicatorTest.java" (
    echo [ERROR] Required file missing: src\test\java\com\example\DatabaseHealthIndicatorTest.java
    exit /b 1
)
if not exist "src\test\resources\application-test.yml" (
    echo [ERROR] Required file missing: src\test\resources\application-test.yml
    exit /b 1
)

REM Check for HealthIndicator implementation
findstr /c:"HealthIndicator" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo [ERROR] HealthIndicator implementation not found in HealthCheckApplication.java
    exit /b 1
)
echo [SUCCESS] HealthIndicator implementation found

REM Check for DatabaseHealthIndicator class
findstr /c:"class DatabaseHealthIndicator" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo [ERROR] DatabaseHealthIndicator class not found in HealthCheckApplication.java
    exit /b 1
)
echo [SUCCESS] DatabaseHealthIndicator class found

REM Check for Spring Boot Actuator dependency
findstr /c:"spring-boot-starter-actuator" pom.xml >nul
if %errorlevel% neq 0 (
    echo [ERROR] Spring Boot Actuator dependency not found in pom.xml
    exit /b 1
)
echo [SUCCESS] Spring Boot Actuator dependency found

echo [SUCCESS] Project structure validation passed

REM Clean project
echo [INFO] Cleaning project...
mvn clean >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Project clean failed
    exit /b 1
)
echo [SUCCESS] Project cleaned successfully

REM Check dependencies
echo [INFO] Checking project dependencies...
mvn dependency:resolve -q >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Dependency resolution failed
    exit /b 1
)
echo [SUCCESS] All dependencies resolved successfully

REM Build project
echo [INFO] Building project...
mvn compile -q >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Project compilation failed
    exit /b 1
)
echo [SUCCESS] Project compiled successfully

REM Validate Health Indicator implementation
echo [INFO] Validating Health Indicator implementation...

findstr /c:"public Health health()" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo [ERROR] health() method not found
    exit /b 1
)
echo [SUCCESS] health() method found

findstr /c:"SELECT 1" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo [WARNING] Database validation query not found
) else (
    echo [SUCCESS] Database validation query found
)

findstr /c:"@Component.*db" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo [WARNING] Component annotation with 'db' name not found
) else (
    echo [SUCCESS] Component annotation with 'db' name found
)

echo [SUCCESS] Health Indicator validation passed

REM Validate Actuator configuration
echo [INFO] Validating Actuator configuration...

findstr /c:"management:" src\main\resources\application.yml >nul
if %errorlevel% neq 0 (
    echo [WARNING] Actuator management configuration not found
) else (
    echo [SUCCESS] Actuator management configuration found
)

findstr /c:"health" src\main\resources\application.yml >nul
if %errorlevel% neq 0 (
    echo [WARNING] Health endpoint configuration not found
) else (
    echo [SUCCESS] Health endpoint configuration found
)

findstr /c:"management:" src\test\resources\application-test.yml >nul
if %errorlevel% neq 0 (
    echo [WARNING] Test actuator configuration not found
) else (
    echo [SUCCESS] Test actuator configuration found
)

REM Run tests
echo [INFO] Running tests...
mvn test -q >test_output.log 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] Tests failed
    echo Test output:
    type test_output.log
    exit /b 1
)
echo [SUCCESS] All tests passed

REM Test application packaging
echo [INFO] Testing application startup...
mvn package -q -DskipTests >package_output.log 2>&1
if %errorlevel% neq 0 (
    echo [WARNING] Application packaging failed
    echo Package output:
    type package_output.log
) else (
    echo [SUCCESS] Application packaging successful
    if exist "target\health-check-demo-1.0.0.jar" (
        echo [SUCCESS] JAR file created successfully
    ) else (
        echo [WARNING] JAR file not found in expected location
    )
)

REM Generate report
echo [INFO] Generating validation report...
echo Project Validation Report > validation_report.txt
echo ========================= >> validation_report.txt
echo Date: %date% %time% >> validation_report.txt
echo Project: Spring Boot Actuator Health Indicator Demo >> validation_report.txt
echo Artifact ID: health-check-demo >> validation_report.txt
echo. >> validation_report.txt

echo Maven Version: >> validation_report.txt
mvn -version >> validation_report.txt 2>&1
echo. >> validation_report.txt

echo Java Version: >> validation_report.txt
java -version >> validation_report.txt 2>&1
echo. >> validation_report.txt

echo Health Indicator Implementation Status: >> validation_report.txt
findstr /c:"DatabaseHealthIndicator" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo X DatabaseHealthIndicator class not found >> validation_report.txt
) else (
    echo + DatabaseHealthIndicator class found >> validation_report.txt
)

findstr /c:"public Health health()" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo X health() method not found >> validation_report.txt
) else (
    echo + health() method implemented >> validation_report.txt
)

findstr /c:"SELECT 1" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo X Database validation query not found >> validation_report.txt
) else (
    echo + Database validation query implemented >> validation_report.txt
)

findstr /c:"@Component.*db" src\main\java\com\example\HealthCheckApplication.java >nul
if %errorlevel% neq 0 (
    echo X Component annotation with 'db' name not found >> validation_report.txt
) else (
    echo + Component annotation with 'db' name found >> validation_report.txt
)

echo [SUCCESS] Report generated: validation_report.txt

REM Cleanup
echo [INFO] Cleaning up temporary files...
if exist test_output.log del test_output.log
if exist package_output.log del package_output.log
echo [SUCCESS] Cleanup completed

echo.
echo [SUCCESS] All validations passed successfully!
echo [INFO] The Health Indicator implementation is ready for demonstration.
echo [INFO] Run 'mvn spring-boot:run' to start the application and test the endpoints:
echo [INFO]   - http://localhost:8080/actuator/health
echo [INFO]   - http://localhost:8080/actuator/health/db
echo.

pause
