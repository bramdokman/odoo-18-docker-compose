#!/bin/bash
#
# Code Quality Check Script
# Purpose: Run static analysis and quality checks on the codebase
# Usage: ./quality-check.sh
#

set -euo pipefail

# Constants
readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly NC='\033[0m'

# Functions
print_header() {
    echo
    echo "════════════════════════════════════════════════════"
    echo "  $1"
    echo "════════════════════════════════════════════════════"
    echo
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Check if a command exists
command_exists() {
    command -v "$1" &> /dev/null
}

# Check shell scripts
check_shell_scripts() {
    print_header "Shell Script Analysis"

    local has_errors=false

    # Find all shell scripts
    local scripts=()
    mapfile -t scripts < <(find "$SCRIPT_DIR" -type f -name "*.sh" -o -type f -exec grep -l '^#!/bin/bash' {} \;)

    if [ ${#scripts[@]} -eq 0 ]; then
        print_warning "No shell scripts found"
        return 0
    fi

    echo "Found ${#scripts[@]} shell script(s) to check:"
    echo

    for script in "${scripts[@]}"; do
        local script_name=$(basename "$script")
        echo -n "Checking $script_name... "

        # Check if executable
        if [ -x "$script" ]; then
            echo -n "[executable] "
        else
            echo -n "[not executable] "
        fi

        # Basic syntax check
        if bash -n "$script" 2>/dev/null; then
            print_success "Syntax OK"
        else
            print_error "Syntax errors found"
            has_errors=true
        fi

        # ShellCheck if available
        if command_exists shellcheck; then
            echo -n "  Running ShellCheck... "
            if shellcheck "$script" > /dev/null 2>&1; then
                print_success "No issues"
            else
                print_warning "Issues found (run 'shellcheck $script' for details)"
            fi
        fi
    done

    if [ "$has_errors" = true ]; then
        return 1
    fi

    return 0
}

# Check Docker Compose files
check_docker_compose() {
    print_header "Docker Compose Analysis"

    local compose_files=()
    mapfile -t compose_files < <(find "$SCRIPT_DIR" -type f \( -name "docker-compose.yml" -o -name "docker-compose.yaml" -o -name "compose.yml" -o -name "compose.yaml" \))

    if [ ${#compose_files[@]} -eq 0 ]; then
        print_warning "No Docker Compose files found"
        return 0
    fi

    echo "Found ${#compose_files[@]} Docker Compose file(s):"
    echo

    for file in "${compose_files[@]}"; do
        local file_name=$(basename "$file")
        echo -n "Checking $file_name... "

        # Check if docker compose can parse the file
        if command_exists docker; then
            if docker compose -f "$file" config > /dev/null 2>&1; then
                print_success "Valid syntax"
            else
                print_error "Invalid syntax"
                return 1
            fi
        else
            print_warning "Docker not available for validation"
        fi

        # Check for security issues
        echo "  Security checks:"

        # Check for hardcoded passwords
        if grep -q "PASSWORD=" "$file" 2>/dev/null; then
            print_warning "    Found hardcoded passwords (consider using secrets)"
        else
            print_success "    No hardcoded passwords found"
        fi

        # Check for running as root
        if grep -q "user: root" "$file" 2>/dev/null; then
            print_warning "    Container running as root (security risk)"
        fi

        # Check for latest tags
        if grep -E "image:.*:latest" "$file" > /dev/null 2>&1; then
            print_warning "    Using 'latest' tag (consider specific versions)"
        fi
    done

    return 0
}

# Check for code quality metrics
check_metrics() {
    print_header "Code Quality Metrics"

    # Count lines of code
    echo "Lines of Code (excluding comments and blanks):"
    echo

    # Shell scripts
    local sh_lines=$(find "$SCRIPT_DIR" -name "*.sh" -exec grep -v '^\s*#' {} \; 2>/dev/null | grep -v '^\s*$' | wc -l)
    echo "  Shell Scripts:     $sh_lines lines"

    # YAML files
    local yaml_lines=$(find "$SCRIPT_DIR" \( -name "*.yml" -o -name "*.yaml" \) -exec grep -v '^\s*#' {} \; 2>/dev/null | grep -v '^\s*$' | wc -l)
    echo "  YAML Files:        $yaml_lines lines"

    echo
    echo "File Count:"
    echo "  Shell Scripts:     $(find "$SCRIPT_DIR" -name "*.sh" | wc -l)"
    echo "  YAML Files:        $(find "$SCRIPT_DIR" \( -name "*.yml" -o -name "*.yaml" \) | wc -l)"
    echo "  Total Files:       $(find "$SCRIPT_DIR" -type f | wc -l)"

    # Check for TODO items
    echo
    echo "TODO Items:"
    local todos=$(grep -r "TODO\|FIXME\|XXX" "$SCRIPT_DIR" 2>/dev/null | grep -v ".git" | wc -l)
    if [ "$todos" -gt 0 ]; then
        print_warning "Found $todos TODO/FIXME items"
    else
        print_success "No TODO/FIXME items found"
    fi
}

# Generate quality report
generate_report() {
    print_header "Quality Report Summary"

    local report_file="$SCRIPT_DIR/quality-report.txt"

    {
        echo "Code Quality Report"
        echo "Generated: $(date)"
        echo "================================"
        echo

        echo "Analysis Results:"
        echo "- Shell Scripts: CHECKED"
        echo "- Docker Compose: CHECKED"
        echo "- Security: REVIEWED"
        echo

        echo "Recommendations:"
        echo "1. Consider using Docker secrets for passwords"
        echo "2. Run containers as non-root users"
        echo "3. Use specific version tags instead of 'latest'"
        echo "4. Add comprehensive error handling"
        echo "5. Implement automated testing"

    } > "$report_file"

    print_success "Report saved to quality-report.txt"
}

# Main execution
main() {
    print_header "Odoo Docker Compose - Code Quality Check"

    local exit_code=0

    # Run checks
    check_shell_scripts || exit_code=1
    check_docker_compose || exit_code=1
    check_metrics

    # Generate report
    generate_report

    print_header "Quality Check Complete"

    if [ $exit_code -eq 0 ]; then
        print_success "All checks passed!"
    else
        print_error "Some checks failed. Please review the issues above."
    fi

    return $exit_code
}

# Run main function
main "$@"