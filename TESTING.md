# Testing Documentation for Odoo 18 Docker Compose

## Overview

This project includes comprehensive testing to ensure reliability, security, and maintainability of the Odoo 18 Docker Compose setup.

## Test Structure

```
tests/
├── __init__.py
├── conftest.py             # Pytest configuration and fixtures
├── unit/                   # Unit tests
│   ├── __init__.py
│   ├── test_run_script.py    # Tests for run.sh
│   ├── test_entrypoint.py    # Tests for entrypoint.sh
│   ├── test_docker_compose.py # Tests for docker-compose.yml
│   └── test_edge_cases.py    # Edge cases and error scenarios
└── integration/            # Integration tests
    ├── __init__.py
    └── test_docker_integration.py # Docker container tests
```

## Test Coverage

Our test suite covers:

### Unit Tests (Target: >80% coverage)
- **Script Functionality**: Validation of bash scripts (run.sh, entrypoint.sh)
- **Configuration**: Docker Compose YAML validation
- **Security**: Input validation, path traversal prevention
- **Error Handling**: Edge cases, invalid inputs, missing dependencies
- **Platform Compatibility**: macOS and Linux specific behavior

### Integration Tests (Target: >70% coverage)
- **Docker Setup**: Container creation and configuration
- **Networking**: Inter-container communication
- **Volume Mounting**: Data persistence
- **Service Availability**: Odoo and PostgreSQL accessibility
- **Resource Management**: Memory and CPU limits

### Edge Cases & Error Scenarios
- Invalid port numbers
- Malformed configurations
- Missing dependencies
- Permission issues
- Network failures
- Concurrent execution
- Security vulnerabilities

## Running Tests

### Prerequisites

Install test dependencies:
```bash
pip install -r requirements-test.txt
```

### Quick Start

Run all tests:
```bash
make test
```

Run with coverage:
```bash
make coverage
```

### Detailed Commands

#### Unit Tests Only
```bash
pytest tests/unit -v
# or
make test-unit
```

#### Integration Tests Only
```bash
pytest tests/integration -v
# or
make test-integration
```

#### Edge Cases
```bash
pytest tests/unit/test_edge_cases.py -v
# or
make test-edge
```

#### With Coverage Report
```bash
pytest --cov=. --cov-report=html --cov-report=term-missing
# or
make coverage
```

View coverage report:
```bash
open htmlcov/index.html  # macOS
xdg-open htmlcov/index.html  # Linux
```

#### Specific Test Markers
```bash
# Run only unit tests
pytest -m unit

# Run only integration tests
pytest -m integration

# Run only slow tests
pytest -m slow
```

## Continuous Integration

Tests are automatically run on:
- Every push to master/main/develop branches
- Every pull request

GitHub Actions workflow includes:
- Multiple Python versions (3.9, 3.10, 3.11)
- Unit and integration tests
- Coverage reporting to Codecov
- Docker validation
- Security scanning with Trivy
- ShellCheck for bash scripts

## Coverage Goals

| Component | Target Coverage | Priority |
|-----------|----------------|----------|
| Shell Scripts | 80% | High |
| Docker Config | 90% | High |
| Error Handling | 85% | High |
| Edge Cases | 75% | Medium |
| Integration | 70% | Medium |

## Test Development Guidelines

### Writing New Tests

1. **Follow naming conventions**:
   - Test files: `test_*.py`
   - Test classes: `Test*`
   - Test methods: `test_*`

2. **Use appropriate markers**:
   ```python
   @pytest.mark.unit  # For unit tests
   @pytest.mark.integration  # For integration tests
   @pytest.mark.slow  # For slow tests
   ```

3. **Use fixtures for common setup**:
   ```python
   def test_example(project_root, temp_dir, mock_docker):
       # Use predefined fixtures from conftest.py
       pass
   ```

4. **Test both success and failure cases**:
   ```python
   def test_port_validation():
       # Test valid ports
       assert validate_port("8080") == True
       # Test invalid ports
       assert validate_port("99999") == False
   ```

### Mock Guidelines

Use mocks for external dependencies:
- Docker API calls
- Network requests
- File system operations (when appropriate)
- Subprocess calls

Example:
```python
@patch('subprocess.run')
def test_git_clone(mock_run):
    mock_run.return_value = Mock(returncode=0)
    # Test implementation
```

## Security Testing

Security tests cover:
- Command injection prevention
- Path traversal protection
- Credential exposure prevention
- Input validation
- Docker security configurations

Run security scan:
```bash
make security-scan
```

## Performance Testing

While not included in the basic test suite, consider:
- Container startup time
- Resource consumption
- Database connection pooling
- Concurrent user handling

## Troubleshooting

### Common Issues

1. **Docker not available**:
   - Integration tests will be skipped
   - Install Docker to run full test suite

2. **Permission denied**:
   - Some tests require write access to temp directories
   - Run with appropriate permissions

3. **Port conflicts**:
   - Ensure ports 10018, 20018 are available
   - Stop conflicting services

4. **Slow tests**:
   - Use `-m "not slow"` to skip slow tests
   - Run slow tests separately with `-m slow`

### Debug Options

Verbose output:
```bash
pytest -vv
```

Show print statements:
```bash
pytest -s
```

Debug failures:
```bash
pytest --pdb  # Drop into debugger on failure
```

## Contributing

When contributing tests:
1. Ensure new features have corresponding tests
2. Maintain or improve coverage
3. Run full test suite before submitting PR
4. Update this documentation if adding new test categories

## Contact

For questions or issues with testing, please open an issue in the repository.