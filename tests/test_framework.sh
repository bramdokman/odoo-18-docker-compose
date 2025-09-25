#!/bin/bash
# Simple test framework for bash scripts

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counters
TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
CURRENT_TEST=""

# Describe test
describe() {
    CURRENT_TEST="$1"
    echo -e "${YELLOW}Testing:${NC} $1"
}

# Assert functions
assert_equals() {
    local actual="$1"
    local expected="$2"
    local message="${3:-Assertion failed}"

    ((TOTAL_TESTS++))
    if [[ "$actual" == "$expected" ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (expected: $expected, got: $actual)"
        ((FAILED_TESTS++))
    fi
}

assert_not_equals() {
    local actual="$1"
    local expected="$2"
    local message="${3:-Assertion failed}"

    ((TOTAL_TESTS++))
    if [[ "$actual" != "$expected" ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (values should not be equal: $actual)"
        ((FAILED_TESTS++))
    fi
}

assert_true() {
    local condition="$1"
    local message="${2:-Assertion failed}"

    ((TOTAL_TESTS++))
    if [[ "$condition" == "true" ]] || [[ "$condition" == "0" ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (expected true)"
        ((FAILED_TESTS++))
    fi
}

assert_false() {
    local condition="$1"
    local message="${2:-Assertion failed}"

    ((TOTAL_TESTS++))
    if [[ "$condition" == "false" ]] || [[ "$condition" != "0" ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (expected false)"
        ((FAILED_TESTS++))
    fi
}

assert_contains() {
    local haystack="$1"
    local needle="$2"
    local message="${3:-Assertion failed}"

    ((TOTAL_TESTS++))
    if [[ "$haystack" == *"$needle"* ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (expected to contain: $needle)"
        ((FAILED_TESTS++))
    fi
}

assert_not_contains() {
    local haystack="$1"
    local needle="$2"
    local message="${3:-Assertion failed}"

    ((TOTAL_TESTS++))
    if [[ "$haystack" != *"$needle"* ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (should not contain: $needle)"
        ((FAILED_TESTS++))
    fi
}

assert_file_exists() {
    local file="$1"
    local message="${2:-File should exist}"

    ((TOTAL_TESTS++))
    if [[ -f "$file" ]]; then
        echo -e "${GREEN}✓${NC} $message: $file"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message: $file"
        ((FAILED_TESTS++))
    fi
}

assert_dir_exists() {
    local dir="$1"
    local message="${2:-Directory should exist}"

    ((TOTAL_TESTS++))
    if [[ -d "$dir" ]]; then
        echo -e "${GREEN}✓${NC} $message: $dir"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message: $dir"
        ((FAILED_TESTS++))
    fi
}

assert_file_executable() {
    local file="$1"
    local message="${2:-File should be executable}"

    ((TOTAL_TESTS++))
    if [[ -x "$file" ]]; then
        echo -e "${GREEN}✓${NC} $message: $file"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message: $file"
        ((FAILED_TESTS++))
    fi
}

assert_empty() {
    local value="$1"
    local message="${2:-Value should be empty}"

    ((TOTAL_TESTS++))
    if [[ -z "$value" ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (got: $value)"
        ((FAILED_TESTS++))
    fi
}

assert_not_empty() {
    local value="$1"
    local message="${2:-Value should not be empty}"

    ((TOTAL_TESTS++))
    if [[ -n "$value" ]]; then
        echo -e "${GREEN}✓${NC} $message"
        ((PASSED_TESTS++))
    else
        echo -e "${RED}✗${NC} $message (value is empty)"
        ((FAILED_TESTS++))
    fi
}

# Run test function
run_test() {
    local test_function="$1"
    echo ""
    $test_function
}

# Print test summary
print_summary() {
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Test Summary:"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo -e "Total Tests: ${TOTAL_TESTS}"
    echo -e "${GREEN}Passed: ${PASSED_TESTS}${NC}"
    echo -e "${RED}Failed: ${FAILED_TESTS}${NC}"

    if [[ $FAILED_TESTS -eq 0 ]]; then
        echo -e "\n${GREEN}All tests passed! ✓${NC}"
        return 0
    else
        echo -e "\n${RED}Some tests failed! ✗${NC}"
        return 1
    fi
}

# Setup and teardown helpers
setup() {
    # Override in test files if needed
    :
}

teardown() {
    # Override in test files if needed
    :
}

# Mock helpers
mock_command() {
    local command="$1"
    local output="$2"

    eval "function $command() { echo '$output'; }"
}