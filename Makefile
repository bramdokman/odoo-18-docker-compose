.PHONY: test test-unit test-integration test-edge test-all coverage clean install-test-deps

# Install test dependencies
install-test-deps:
	pip3 install -r requirements-test.txt

# Run all tests with coverage
test: test-all

# Run unit tests only
test-unit:
	pytest tests/ -m unit --cov

# Run integration tests only
test-integration:
	pytest tests/ -m integration --cov

# Run edge case tests only
test-edge:
	pytest tests/ -m edge --cov

# Run all tests with coverage report
test-all:
	pytest tests/ --cov

# Generate coverage report
coverage:
	pytest tests/ --cov --cov-report=html --cov-report=term-missing
	@echo "Coverage report generated in htmlcov/index.html"

# Clean test artifacts
clean:
	rm -rf htmlcov/
	rm -f coverage.xml
	rm -f .coverage
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true

# Run tests in Docker
test-docker:
	docker run --rm -v $(PWD):/app -w /app python:3.11 sh -c "pip install -r requirements-test.txt && pytest tests/"

# Check code before committing
check: test-all
	@echo "All tests passed!"