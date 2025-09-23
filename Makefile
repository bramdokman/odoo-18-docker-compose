.PHONY: help install test test-unit test-integration test-edge coverage clean lint security-scan docker-test all

help:
	@echo "Available commands:"
	@echo "  make install         - Install test dependencies"
	@echo "  make test           - Run all tests"
	@echo "  make test-unit      - Run unit tests only"
	@echo "  make test-integration - Run integration tests only"
	@echo "  make test-edge      - Run edge case tests only"
	@echo "  make coverage       - Run tests with coverage report"
	@echo "  make clean          - Clean up test artifacts"
	@echo "  make lint           - Run code linting"
	@echo "  make security-scan  - Run security scan"
	@echo "  make docker-test    - Test Docker setup"
	@echo "  make all            - Run all tests and checks"

install:
	pip install -r requirements-test.txt

test:
	pytest tests/ -v

test-unit:
	pytest tests/unit -v -m unit

test-integration:
	pytest tests/integration -v -m integration

test-edge:
	pytest tests/unit/test_edge_cases.py -v

coverage:
	pytest tests/ -v --cov=. --cov-report=html --cov-report=term-missing --cov-report=xml
	@echo "Coverage report generated in htmlcov/index.html"

clean:
	rm -rf htmlcov/
	rm -rf .coverage
	rm -rf coverage.xml
	rm -rf .pytest_cache/
	rm -rf **/__pycache__/
	rm -rf **/*.pyc
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true

lint:
	@echo "Checking shell scripts..."
	@shellcheck run.sh || true
	@shellcheck entrypoint.sh || true
	@echo "Checking Python code..."
	@python -m py_compile tests/**/*.py 2>/dev/null || true

security-scan:
	@echo "Running security scan on Docker configuration..."
	@which trivy > /dev/null 2>&1 && trivy config . || echo "Trivy not installed, skipping security scan"

docker-test:
	@echo "Validating docker-compose.yml..."
	docker-compose -f docker-compose.yml config > /dev/null
	@echo "Docker compose file is valid"

all: clean install lint test coverage security-scan docker-test
	@echo "All tests and checks completed!"