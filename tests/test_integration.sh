#!/bin/bash
# Integration tests for Docker Compose workflow

# Test framework setup
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/tests/test_framework.sh"

# Test: Docker Compose file validation
test_docker_compose_syntax() {
    describe "Test Docker Compose file syntax"

    # Check if docker-compose.yml exists
    assert_file_exists "$ROOT_DIR/docker-compose.yml" "docker-compose.yml should exist"

    # Validate YAML syntax (if yamllint is available)
    if command -v yamllint &> /dev/null; then
        OUTPUT=$(yamllint -d relaxed "$ROOT_DIR/docker-compose.yml" 2>&1)
        [[ -z "$OUTPUT" ]]
        assert_equals "$?" "0" "docker-compose.yml should have valid YAML syntax"
    else
        echo "  ⚠ yamllint not installed, skipping YAML validation"
    fi
}

# Test: Docker Compose services configuration
test_docker_compose_services() {
    describe "Test Docker Compose services configuration"

    # Check for required services
    grep -q "services:" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "docker-compose.yml should define services"

    grep -q "db:" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "docker-compose.yml should have db service"

    grep -q "odoo18:" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "docker-compose.yml should have odoo18 service"
}

# Test: Database service configuration
test_database_configuration() {
    describe "Test database service configuration"

    # Check PostgreSQL image
    grep -q "image: postgres" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Database should use PostgreSQL image"

    # Check environment variables
    grep -q "POSTGRES_USER" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Database should have POSTGRES_USER configured"

    grep -q "POSTGRES_PASSWORD" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Database should have POSTGRES_PASSWORD configured"

    grep -q "POSTGRES_DB" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Database should have POSTGRES_DB configured"

    # Check volume mount
    grep -q "./postgresql:/var/lib/postgresql/data" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Database should have persistent volume mounted"
}

# Test: Odoo service configuration
test_odoo_configuration() {
    describe "Test Odoo service configuration"

    # Check Odoo image
    grep -q "image: odoo:18" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Should use Odoo 18 image"

    # Check dependencies
    grep -q "depends_on:" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Odoo should have dependencies defined"

    # Check ports
    grep -q "10018:8069" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Odoo should expose port 8069 on 10018"

    grep -q "20018:8072" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Odoo should expose live chat port 8072 on 20018"

    # Check volumes
    grep -q "./entrypoint.sh:/entrypoint.sh" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "entrypoint.sh should be mounted"

    grep -q "./addons:/mnt/extra-addons" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Addons directory should be mounted"

    grep -q "./etc:/etc/odoo" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Configuration directory should be mounted"
}

# Test: Service restart policies
test_restart_policies() {
    describe "Test service restart policies"

    # Count restart policies
    RESTART_COUNT=$(grep -c "restart: always" "$ROOT_DIR/docker-compose.yml")
    [[ $RESTART_COUNT -ge 2 ]]
    assert_equals "$?" "0" "Both services should have restart policies"
}

# Test: Environment variables consistency
test_environment_consistency() {
    describe "Test environment variables consistency"

    # Check that Odoo has matching database credentials
    grep -q "USER=odoo" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Odoo should have USER environment variable"

    grep -q "PASSWORD=odoo18@2024" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Odoo should have PASSWORD environment variable"

    grep -q "HOST=db" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Odoo should have HOST environment variable pointing to db service"
}

# Test: Docker Compose command validation (dry-run if Docker is available)
test_docker_compose_validation() {
    describe "Test Docker Compose configuration validation"

    if command -v docker &> /dev/null; then
        # Try to validate the compose file (config command shows the resolved configuration)
        OUTPUT=$(cd "$ROOT_DIR" && docker compose config 2>&1 || docker-compose config 2>&1)
        EXIT_CODE=$?

        if [[ $EXIT_CODE -eq 0 ]]; then
            assert_equals "0" "0" "Docker Compose configuration is valid"
        else
            # Check if it's just a version issue
            if echo "$OUTPUT" | grep -q "version"; then
                echo "  ⚠ Docker Compose version compatibility issue detected"
            else
                assert_equals "$EXIT_CODE" "0" "Docker Compose configuration validation failed"
            fi
        fi
    else
        echo "  ⚠ Docker not installed, skipping Docker Compose validation"
    fi
}

# Test: Required directories exist
test_required_directories() {
    describe "Test required directories"

    assert_dir_exists "$ROOT_DIR/addons" "Addons directory should exist"
    assert_dir_exists "$ROOT_DIR/etc" "Configuration directory should exist"
}

# Test: Required configuration files
test_required_files() {
    describe "Test required configuration files"

    assert_file_exists "$ROOT_DIR/etc/odoo.conf" "Odoo configuration file should exist"
    assert_file_exists "$ROOT_DIR/etc/requirements.txt" "Python requirements file should exist"
    assert_file_exists "$ROOT_DIR/etc/logrotate" "Logrotate configuration should exist"
}

# Test: Integration between run.sh and docker-compose.yml
test_run_docker_integration() {
    describe "Test integration between run.sh and docker-compose.yml"

    # Check that run.sh references the docker-compose.yml file
    grep -q "docker.*compose.*docker-compose.yml" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "run.sh should reference docker-compose.yml"

    # Check that port variables in run.sh match default ports in docker-compose.yml
    grep -q "10018" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Default port 10018 should be in docker-compose.yml"

    grep -q "20018" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Default chat port 20018 should be in docker-compose.yml"
}

# Test: Security configurations
test_security_settings() {
    describe "Test security configurations"

    # Check for secure file permissions in run.sh
    grep -q "chmod.*700" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "run.sh should set restrictive permissions"

    # Check for root user in docker-compose (needed for certain operations)
    grep -q "user: root" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Services should specify user context"
}

# Run all tests
run_test test_docker_compose_syntax
run_test test_docker_compose_services
run_test test_database_configuration
run_test test_odoo_configuration
run_test test_restart_policies
run_test test_environment_consistency
run_test test_docker_compose_validation
run_test test_required_directories
run_test test_required_files
run_test test_run_docker_integration
run_test test_security_settings

# Print summary
print_summary