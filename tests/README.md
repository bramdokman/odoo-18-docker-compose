# Odoo Docker Compose - Test Suite

This directory contains comprehensive test coverage for the Odoo 18 Docker Compose setup.

## Test Structure

```
tests/
├── test_framework.sh      # Core testing framework with assertions
├── test_run.sh            # Unit tests for run.sh script
├── test_entrypoint.sh     # Unit tests for entrypoint.sh script
├── test_integration.sh    # Integration tests for Docker Compose workflow
├── test_edge_cases.sh     # Edge case and error handling tests
├── run_tests.sh           # Main test runner with coverage reporting
└── README.md              # This file
```

## Running Tests

### Quick Start

```bash
# Run all tests with coverage
./tests/run_tests.sh

# Or use Make
make test
```

### Individual Test Suites

```bash
# Run unit tests for run.sh
./tests/test_run.sh

# Run unit tests for entrypoint.sh
./tests/test_entrypoint.sh

# Run integration tests
./tests/test_integration.sh

# Run edge case tests
./tests/test_edge_cases.sh
```

### Using Make

```bash
# Run all tests with coverage
make test

# Run specific test suites
make test-unit
make test-integration
make test-edge

# Run linting
make lint

# Run security scan
make security-scan

# Clean test artifacts
make clean
```

## Test Framework

The test suite uses a custom lightweight bash testing framework (`test_framework.sh`) that provides:

### Assertion Functions

- `assert_equals` - Check if two values are equal
- `assert_not_equals` - Check if two values are not equal
- `assert_true` - Check if condition is true
- `assert_false` - Check if condition is false
- `assert_contains` - Check if string contains substring
- `assert_not_contains` - Check if string doesn't contain substring
- `assert_file_exists` - Check if file exists
- `assert_dir_exists` - Check if directory exists
- `assert_file_executable` - Check if file is executable
- `assert_empty` - Check if value is empty
- `assert_not_empty` - Check if value is not empty

### Test Organization

```bash
# Example test structure
test_example_feature() {
    describe "Test example feature"

    # Test implementation
    assert_equals "actual" "expected" "Description of what's being tested"
}

# Run the test
run_test test_example_feature
```

## Coverage Reporting

The test suite generates coverage reports in multiple formats:

### JSON Coverage Report (`coverage.json`)

```json
{
  "timestamp": "2024-01-01T00:00:00Z",
  "overall": {
    "percentage": 75,
    "covered_lines": 150,
    "total_lines": 200
  },
  "files": {
    "run.sh": {
      "percentage": 80,
      "covered": 80,
      "total": 100
    }
  }
}
```

### HTML Coverage Report (`coverage.html`)

A visual HTML report with:
- Overall coverage percentage
- Per-file coverage breakdown
- Color-coded coverage indicators
- Responsive design for easy viewing

## Test Categories

### Unit Tests

#### `test_run.sh`
- Argument validation
- OS detection (macOS/Linux)
- Docker Compose command detection
- Port configuration
- Directory creation
- Permission settings
- Git operations

#### `test_entrypoint.sh`
- Environment variable handling
- Default values
- Python package installation
- Logrotate configuration
- Config file parsing
- Command argument handling
- Error handling
- Database parameters

### Integration Tests

#### `test_integration.sh`
- Docker Compose syntax validation
- Service configuration
- Database setup
- Odoo configuration
- Restart policies
- Environment consistency
- Volume mounts
- Security settings

### Edge Case Tests

#### `test_edge_cases.sh`
- Missing arguments
- Invalid ports
- Special characters in paths
- Missing Docker/Docker Compose
- Permission issues
- Existing destinations
- Database connection failures
- Missing configuration files
- OS compatibility
- Port conflicts

## CI/CD Integration

The project includes GitHub Actions workflow (`.github/workflows/test.yml`) that:

1. Runs on multiple OS (Ubuntu, macOS)
2. Executes all test suites
3. Generates coverage reports
4. Validates Docker Compose configuration
5. Runs ShellCheck linting
6. Performs security scanning with Trivy
7. Uploads coverage artifacts

## Coverage Goals

- **Target**: 80% overall code coverage
- **Minimum**: 60% for critical paths
- **Current Status**: Check `coverage.json` or `coverage.html`

## Contributing

When adding new features:

1. Write tests first (TDD approach)
2. Ensure tests pass locally
3. Maintain or improve coverage
4. Update this documentation

## Troubleshooting

### Tests Failing Locally

```bash
# Check script permissions
chmod +x tests/*.sh
chmod +x *.sh

# Run with debug output
bash -x tests/test_run.sh
```

### Coverage Not Generated

```bash
# Ensure all test files are executable
chmod +x tests/*.sh

# Run coverage manually
./tests/run_tests.sh
```

### Docker Compose Validation Errors

```bash
# Validate compose file
docker compose config

# Check Docker version
docker --version
docker compose version
```

## Dependencies

### Required
- Bash 4.0+
- Basic Unix tools (grep, sed, awk)

### Optional
- Docker (for compose validation)
- yamllint (for YAML validation)
- ShellCheck (for shell script linting)
- Trivy (for security scanning)

## License

Same as parent project