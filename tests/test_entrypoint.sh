#!/bin/bash
# Unit tests for entrypoint.sh script

# Test framework setup
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/tests/test_framework.sh"

# Test: Validate script exists and is executable
test_script_exists() {
    describe "Test entrypoint.sh existence and permissions"

    assert_file_exists "$ROOT_DIR/entrypoint.sh" "entrypoint.sh should exist"
    assert_file_executable "$ROOT_DIR/entrypoint.sh" "entrypoint.sh should be executable"
}

# Test: Environment variable handling
test_environment_variables() {
    describe "Test environment variable configuration"

    # Check for database configuration variables
    grep -q "HOST:=.*DB_PORT_5432_TCP_ADDR" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle HOST environment variable"

    grep -q "PORT:=.*DB_PORT_5432_TCP_PORT" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle PORT environment variable"

    grep -q "USER:=.*POSTGRES_USER" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle USER environment variable"

    grep -q "PASSWORD:=.*POSTGRES_PASSWORD" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle PASSWORD environment variable"
}

# Test: Default values
test_default_values() {
    describe "Test default database configuration values"

    grep -q "db" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should have 'db' as default host"

    grep -q "5432" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should have '5432' as default port"

    grep -q "odoo" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should have 'odoo' as default user"

    grep -q "odoo18@2024" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should have password configured"
}

# Test: Python package installation
test_pip_installation() {
    describe "Test pip package installation"

    grep -q "pip3 install.*requirements.txt" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should install Python packages from requirements.txt"
}

# Test: Logrotate configuration
test_logrotate_setup() {
    describe "Test logrotate setup"

    grep -q "dpkg -l.*logrotate" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should check for logrotate installation"

    grep -q "apt-get install.*logrotate" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should install logrotate if not present"

    grep -q "cp.*/etc/odoo/logrotate" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should copy logrotate configuration"

    grep -q "cron" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should start cron daemon"
}

# Test: Config file checking function
test_check_config_function() {
    describe "Test check_config function"

    grep -q "function check_config" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should define check_config function"

    grep -q 'grep -q -E.*\$ODOO_RC' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "check_config should search in ODOO_RC file"

    grep -q "DB_ARGS\+=.*--\${param}" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "check_config should build DB_ARGS array"
}

# Test: Command argument handling
test_command_handling() {
    describe "Test command argument handling"

    grep -q 'case "\$1" in' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should have case statement for argument handling"

    grep -q '-- | odoo' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle '-- | odoo' cases"

    grep -q 'scaffold' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle scaffold command"

    grep -q '\-\*)' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should handle options starting with -"

    grep -q 'wait-for-psql.py' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should wait for PostgreSQL before starting"
}

# Test: Error handling
test_error_handling() {
    describe "Test error handling"

    grep -q "set -e" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should exit on error (set -e)"

    grep -q "exit 1" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should have explicit error exit"
}

# Test: Database connection parameters
test_database_parameters() {
    describe "Test database connection parameter handling"

    # Check that all required database parameters are checked
    grep -q 'check_config "db_host"' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should configure db_host"

    grep -q 'check_config "db_port"' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should configure db_port"

    grep -q 'check_config "db_user"' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should configure db_user"

    grep -q 'check_config "db_password"' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should configure db_password"
}

# Test: Exec usage for proper signal handling
test_exec_usage() {
    describe "Test exec usage for signal handling"

    grep -q "exec odoo" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script should use exec for proper signal handling"

    # Count exec statements
    EXEC_COUNT=$(grep -c "exec" "$ROOT_DIR/entrypoint.sh")
    [[ $EXEC_COUNT -ge 3 ]]
    assert_equals "$?" "0" "Script should have multiple exec statements for different cases"
}

# Run all tests
run_test test_script_exists
run_test test_environment_variables
run_test test_default_values
run_test test_pip_installation
run_test test_logrotate_setup
run_test test_check_config_function
run_test test_command_handling
run_test test_error_handling
run_test test_database_parameters
run_test test_exec_usage

# Print summary
print_summary