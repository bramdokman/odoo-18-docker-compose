#!/bin/bash
# Edge case tests for Odoo Docker Compose setup

# Test framework setup
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/tests/test_framework.sh"

# Test: Missing destination argument
test_missing_destination() {
    describe "Test handling of missing destination argument"

    # The script should handle missing arguments gracefully
    # Check that run.sh uses positional parameters
    grep -q '\$1' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should use first positional parameter for destination"

    grep -q '\$2' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should use second positional parameter for port"

    grep -q '\$3' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should use third positional parameter for chat port"
}

# Test: Invalid port numbers
test_invalid_ports() {
    describe "Test handling of port configuration edge cases"

    # Check that sed commands exist for port replacement
    grep -q "sed.*PORT" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should have port replacement logic"

    # Verify the script doesn't validate port numbers (potential edge case)
    grep -q "if.*\[0-9\]" "$ROOT_DIR/run.sh" && EXIT_CODE=0 || EXIT_CODE=1
    assert_not_equals "$EXIT_CODE" "0" "Script doesn't validate port numbers (edge case to consider)"
}

# Test: Special characters in paths
test_special_characters_in_paths() {
    describe "Test handling of special characters in paths"

    # Check if script handles spaces in destination path
    grep -q "DESTINATION=\\\$1" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script assigns destination without quotes (potential issue with spaces)"

    # The script should properly handle the destination in commands
    # This is a potential edge case - paths with spaces might break
    echo "  ⚠ Note: Paths with spaces may cause issues - consider quoting variables"
}

# Test: Missing Docker/Docker Compose
test_missing_docker() {
    describe "Test handling when Docker is not installed"

    # Check that script attempts to detect docker-compose
    grep -q "type -p.*docker-compose" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should check for docker-compose availability"

    # Check fallback to 'docker compose' command
    grep -q "docker compose" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should have fallback to 'docker compose' syntax"
}

# Test: Permission denied scenarios
test_permission_issues() {
    describe "Test permission-related edge cases"

    # Check if script uses sudo for permission changes
    grep -q "sudo chown" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script uses sudo for ownership changes"

    grep -q "sudo chmod" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script uses sudo for permission changes"

    # Check if script handles sysctl permissions
    grep -q "sudo tee" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script uses sudo for sysctl configuration"

    grep -q "sudo sysctl" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script uses sudo for sysctl reload"
}

# Test: Existing destination directory
test_existing_destination() {
    describe "Test behavior with existing destination directory"

    # The script clones to destination - check if it handles existing directory
    grep -q "git clone.*\$DESTINATION" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script clones to destination (may fail if exists)"

    # Check if .git directory is removed
    grep -q "rm -rf.*\.git" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script removes .git directory after cloning"

    echo "  ⚠ Note: Script may fail if destination already exists"
}

# Test: Database connection failures in entrypoint
test_database_connection_failure() {
    describe "Test database connection failure handling"

    # Check if entrypoint waits for database
    grep -q "wait-for-psql.py" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint waits for PostgreSQL"

    # Check timeout configuration
    grep -q "timeout=30" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Database wait has 30 second timeout"

    # Check error handling
    grep -q "set -e" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Script exits on error (database connection failure will stop execution)"
}

# Test: Missing configuration files
test_missing_config_files() {
    describe "Test handling of missing configuration files"

    # Check if entrypoint handles missing requirements.txt
    grep -q "requirements.txt" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint references requirements.txt"

    # Check if entrypoint handles missing ODOO_RC
    grep -q 'if grep -q.*"$ODOO_RC"' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint checks ODOO_RC file conditionally"
}

# Test: Environment variable edge cases
test_env_variable_edge_cases() {
    describe "Test environment variable edge cases"

    # Check default value handling with :=
    grep -q ":=\${" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint uses := for default values"

    # Check nested variable substitution
    grep -q "\${DB_ENV_POSTGRES" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint handles nested environment variables"
}

# Test: macOS vs Linux differences
test_os_compatibility() {
    describe "Test OS compatibility handling"

    # Check macOS detection
    grep -q 'OSTYPE.*darwin' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script detects macOS"

    # Check different sed syntax for macOS
    grep -q "sed -i ''" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script uses macOS sed syntax"

    # Check Linux sed syntax
    grep -q 'sed -i.*\$DESTINATION' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script uses Linux sed syntax"

    # Check inotify configuration skipped on macOS
    grep -q "Running on macOS.*Skipping inotify" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script skips inotify on macOS"
}

# Test: File permission edge cases
test_file_permission_edge_cases() {
    describe "Test file permission edge cases"

    # Check if all files get 644 permissions
    grep -q "find.*-type f.*chmod 644" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "All files get 644 permissions"

    # Check if all directories get 755 permissions
    grep -q "find.*-type d.*chmod 755" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "All directories get 755 permissions"

    # Check entrypoint.sh gets executable permissions
    grep -q "chmod +x.*entrypoint.sh" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "entrypoint.sh is made executable"
}

# Test: Container command edge cases
test_container_command_edge_cases() {
    describe "Test container command argument handling"

    # Check scaffold command special handling
    grep -q 'if \[\[ "\$1" == "scaffold" \]\]' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Scaffold command has special handling"

    # Check wildcard case handling
    grep -q '\*)' "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint has wildcard case for unknown commands"

    # Check exec usage for signal forwarding
    grep -q "exec" "$ROOT_DIR/entrypoint.sh"
    assert_equals "$?" "0" "Entrypoint uses exec for proper signal handling"
}

# Test: Volume mount edge cases
test_volume_mount_edge_cases() {
    describe "Test volume mount edge cases"

    # Check PostgreSQL data directory
    grep -q "./postgresql:/var/lib/postgresql/data" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "PostgreSQL data mounted from relative path"

    # Check commented timezone mounts
    grep -q "#.*timezone" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Timezone mounts are commented (potential edge case)"

    grep -q "#.*localtime" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Localtime mounts are commented (potential edge case)"
}

# Test: Network and port conflicts
test_port_conflicts() {
    describe "Test potential port conflict scenarios"

    # Default ports that might conflict
    grep -q "10018" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Uses port 10018 (may conflict if in use)"

    grep -q "20018" "$ROOT_DIR/docker-compose.yml"
    assert_equals "$?" "0" "Uses port 20018 (may conflict if in use)"

    echo "  ⚠ Note: No port availability checking - may fail if ports are in use"
}

# Test: Large file/directory handling
test_large_file_handling() {
    describe "Test handling of large files and directories"

    # Check shallow clone to save space/time
    grep -q "git clone --depth=1" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Uses shallow clone for efficiency"

    # Check .git directory removal to save space
    grep -q "rm -rf.*\.git" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Removes .git directory to save space"
}

# Run all tests
run_test test_missing_destination
run_test test_invalid_ports
run_test test_special_characters_in_paths
run_test test_missing_docker
run_test test_permission_issues
run_test test_existing_destination
run_test test_database_connection_failure
run_test test_missing_config_files
run_test test_env_variable_edge_cases
run_test test_os_compatibility
run_test test_file_permission_edge_cases
run_test test_container_command_edge_cases
run_test test_volume_mount_edge_cases
run_test test_port_conflicts
run_test test_large_file_handling

# Print summary
print_summary