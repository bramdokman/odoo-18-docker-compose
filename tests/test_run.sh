#!/bin/bash
# Unit tests for run.sh script

# Test framework setup
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
source "$ROOT_DIR/tests/test_framework.sh"

# Test: Validate argument handling
test_argument_validation() {
    describe "Test argument validation"

    # Test missing arguments
    OUTPUT=$(bash "$ROOT_DIR/run.sh" 2>&1 || true)
    assert_not_empty "$OUTPUT" "Should produce output when no arguments provided"

    # Test with all required arguments
    # Note: We don't actually run the full script in tests to avoid side effects
    assert_file_exists "$ROOT_DIR/run.sh" "run.sh script should exist"
    assert_file_executable "$ROOT_DIR/run.sh" "run.sh should be executable"
}

# Test: macOS detection
test_macos_detection() {
    describe "Test macOS detection logic"

    # Extract the macOS detection logic
    grep -q 'OSTYPE.*darwin' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should contain macOS detection logic"
}

# Test: Linux detection
test_linux_detection() {
    describe "Test Linux detection logic"

    # Check for Linux-specific sysctl configuration
    grep -q 'fs.inotify.max_user_watches' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should contain Linux inotify configuration"
}

# Test: Docker Compose detection
test_docker_compose_detection() {
    describe "Test Docker Compose detection"

    # Check for both docker-compose and docker compose command support
    grep -q 'docker-compose' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should support docker-compose command"

    grep -q 'docker compose' "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should support docker compose command"
}

# Test: Port configuration
test_port_configuration() {
    describe "Test port configuration in docker-compose.yml"

    # Check for sed commands that replace ports
    grep -q "sed.*10018.*PORT" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should configure main port"

    grep -q "sed.*20018.*CHAT" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should configure chat port"
}

# Test: Directory creation
test_directory_creation() {
    describe "Test directory creation logic"

    grep -q "mkdir -p.*postgresql" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should create postgresql directory"
}

# Test: Permission settings
test_permission_settings() {
    describe "Test permission settings"

    # Check for chmod commands
    grep -q "chmod.*700" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should set restrictive permissions"

    grep -q "chmod.*755" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should set directory permissions"

    grep -q "chmod.*644" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should set file permissions"
}

# Test: Git clone validation
test_git_clone() {
    describe "Test git clone command"

    grep -q "git clone.*--depth=1" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should use shallow clone for efficiency"

    grep -q "rm -rf.*\.git" "$ROOT_DIR/run.sh"
    assert_equals "$?" "0" "Script should remove .git directory after cloning"
}

# Run all tests
run_test test_argument_validation
run_test test_macos_detection
run_test test_linux_detection
run_test test_docker_compose_detection
run_test test_port_configuration
run_test test_directory_creation
run_test test_permission_settings
run_test test_git_clone

# Print summary
print_summary