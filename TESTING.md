# Testing Documentation

## Overview

This project includes a comprehensive test suite to ensure code quality and reliability. The test suite includes unit tests, integration tests, and edge case tests with full coverage reporting.

## Test Structure

```
tests/
├── __init__.py
├── test_run_script.py      # Unit tests for run.sh
├── test_entrypoint.py       # Unit tests for entrypoint.sh
├── test_docker_compose.py   # Unit tests for docker-compose.yml
├── test_integration.py      # Integration tests
└── test_edge_cases.py       # Edge case tests
```

## Test Categories

### Unit Tests
- Fast, isolated tests for individual components
- Test script logic, configuration parsing, and basic functionality
- Run with: `pytest tests/ -m unit`

### Integration Tests
- Test interactions between components
- Verify Docker Compose configuration validity
- Test file system operations and permissions
- Run with: `pytest tests/ -m integration`

### Edge Case Tests
- Test error conditions and unusual scenarios
- Validate handling of invalid inputs
- Check for security and stability issues
- Run with: `pytest tests/ -m edge`

## Running Tests

### Quick Start

```bash
# Install test dependencies
pip3 install -r requirements-test.txt

# Run all tests
pytest tests/

# Run with coverage
pytest tests/ --cov

# Run specific test category
pytest tests/ -m unit
pytest tests/ -m integration
pytest tests/ -m edge
```

### Using the Test Runner Script

```bash
# Make the script executable
chmod +x run_tests.sh

# Run all tests with coverage
./run_tests.sh
```

### Using Make Commands

```bash
# Install test dependencies
make install-test-deps

# Run all tests
make test

# Run specific test types
make test-unit
make test-integration
make test-edge

# Generate coverage report
make coverage

# Clean test artifacts
make clean
```

## Coverage Reporting

### Coverage Metrics

The test suite aims for:
- **Line Coverage**: > 80%
- **Branch Coverage**: > 70%
- **Function Coverage**: > 90%

### Coverage Reports

1. **Terminal Report**: Shows coverage summary in the console
2. **HTML Report**: Interactive HTML report in `htmlcov/index.html`
3. **XML Report**: Machine-readable report in `coverage.xml`

### Viewing HTML Coverage Report

```bash
# Generate HTML report
pytest tests/ --cov --cov-report=html

# Serve the report locally
python3 -m http.server 8000 --directory htmlcov

# Open in browser
# http://localhost:8000
```

## Continuous Integration

The project includes GitHub Actions workflow (`.github/workflows/test.yml`) that:

1. Runs tests on multiple Python versions (3.8, 3.9, 3.10, 3.11)
2. Validates Docker Compose configuration
3. Runs ShellCheck on shell scripts
4. Generates and uploads coverage reports
5. Uploads coverage to Codecov (if configured)

## Test Requirements

### System Requirements
- Python 3.8 or higher
- pip3
- Docker (optional, for integration tests)
- Docker Compose (optional, for integration tests)

### Python Dependencies
See `requirements-test.txt`:
- pytest >= 7.4.0
- pytest-cov >= 4.1.0
- pytest-docker >= 2.0.1
- pytest-mock >= 3.11.1
- coverage >= 7.3.0
- pytest-timeout >= 2.1.0
- pyyaml >= 6.0.1
- docker >= 6.1.3
- testinfra >= 9.0.0

## Writing New Tests

### Test Naming Convention
- Test files: `test_*.py`
- Test classes: `Test*`
- Test functions: `test_*`

### Test Markers
```python
@pytest.mark.unit        # Fast unit tests
@pytest.mark.integration # Integration tests
@pytest.mark.edge        # Edge case tests
@pytest.mark.docker      # Tests requiring Docker
@pytest.mark.slow        # Slow running tests
```

### Example Test Structure
```python
import pytest

class TestExample:
    @pytest.fixture
    def setup_data(self):
        """Setup test data."""
        return {"key": "value"}

    @pytest.mark.unit
    def test_example_unit(self, setup_data):
        """Test example functionality."""
        assert setup_data["key"] == "value"

    @pytest.mark.integration
    def test_example_integration(self):
        """Test integration between components."""
        # Integration test logic
        pass

    @pytest.mark.edge
    def test_example_edge_case(self):
        """Test edge case scenario."""
        # Edge case test logic
        pass
```

## Known Issues and Limitations

1. **Docker Tests**: Some integration tests require Docker to be installed and running
2. **Permission Tests**: Some tests may fail if run without proper permissions
3. **Network Tests**: Tests involving network operations may fail in restricted environments
4. **Platform Specific**: Some tests are platform-specific (Linux/macOS)

## Troubleshooting

### Common Issues

1. **Import Errors**
   ```bash
   # Reinstall test dependencies
   pip3 install -r requirements-test.txt --force-reinstall
   ```

2. **Docker Not Available**
   ```bash
   # Skip Docker tests
   pytest tests/ -m "not docker"
   ```

3. **Permission Denied**
   ```bash
   # Run with appropriate permissions or skip permission tests
   pytest tests/ --ignore=tests/test_integration.py
   ```

4. **Coverage Report Not Generated**
   ```bash
   # Ensure coverage is installed
   pip3 install coverage pytest-cov

   # Run with explicit coverage config
   pytest tests/ --cov=. --cov-config=.coveragerc
   ```

## Contributing

When adding new features or fixing bugs:

1. Write tests first (TDD approach)
2. Ensure all tests pass
3. Maintain or improve coverage
4. Update test documentation if needed
5. Run the full test suite before submitting PR

```bash
# Before committing
make check
```

## Support

For issues related to testing, please:
1. Check this documentation
2. Review existing test files for examples
3. Open an issue on GitHub with test output and environment details