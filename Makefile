.PHONY: help test test-unit test-integration test-edge test-coverage clean install lint security-scan

# Default target
help:
	@echo "Odoo Docker Compose - Test Suite"
	@echo "================================="
	@echo ""
	@echo "Available targets:"
	@echo "  make test           - Run all tests with coverage"
	@echo "  make test-unit      - Run unit tests only"
	@echo "  make test-integration - Run integration tests only"
	@echo "  make test-edge      - Run edge case tests only"
	@echo "  make test-coverage  - Run tests and generate coverage reports"
	@echo "  make lint           - Run shellcheck on shell scripts"
	@echo "  make security-scan  - Run security scan with Trivy"
	@echo "  make clean          - Clean up test artifacts"
	@echo "  make install        - Install test dependencies"
	@echo ""

# Install dependencies
install:
	@echo "Installing test dependencies..."
	@command -v yamllint >/dev/null 2>&1 || { \
		echo "Installing yamllint..."; \
		if [ "$$(uname)" = "Darwin" ]; then \
			brew install yamllint; \
		else \
			sudo apt-get update && sudo apt-get install -y yamllint; \
		fi \
	}
	@command -v shellcheck >/dev/null 2>&1 || { \
		echo "Installing shellcheck..."; \
		if [ "$$(uname)" = "Darwin" ]; then \
			brew install shellcheck; \
		else \
			sudo apt-get update && sudo apt-get install -y shellcheck; \
		fi \
	}
	@echo "Dependencies installed."

# Run all tests
test: test-coverage

# Run unit tests
test-unit:
	@echo "Running unit tests..."
	@chmod +x tests/*.sh
	@./tests/test_run.sh
	@./tests/test_entrypoint.sh

# Run integration tests
test-integration:
	@echo "Running integration tests..."
	@chmod +x tests/*.sh
	@./tests/test_integration.sh

# Run edge case tests
test-edge:
	@echo "Running edge case tests..."
	@chmod +x tests/*.sh
	@./tests/test_edge_cases.sh

# Run tests with coverage
test-coverage:
	@echo "Running full test suite with coverage..."
	@chmod +x tests/*.sh
	@./tests/run_tests.sh
	@echo ""
	@echo "Coverage reports generated:"
	@echo "  - coverage.json (JSON format)"
	@echo "  - coverage.html (HTML format)"
	@echo ""
	@if [ -f coverage.json ]; then \
		echo "Coverage Summary:"; \
		grep "percentage" coverage.json | head -1; \
	fi

# Run shellcheck linting
lint:
	@echo "Running ShellCheck on shell scripts..."
	@if command -v shellcheck >/dev/null 2>&1; then \
		shellcheck run.sh entrypoint.sh tests/*.sh || true; \
		echo "Linting complete."; \
	else \
		echo "ShellCheck not installed. Run 'make install' first."; \
		exit 1; \
	fi

# Run security scan
security-scan:
	@echo "Running security scan..."
	@if command -v trivy >/dev/null 2>&1; then \
		trivy fs --severity HIGH,CRITICAL . || true; \
	else \
		echo "Trivy not installed. Installing..."; \
		if [ "$$(uname)" = "Darwin" ]; then \
			brew install trivy; \
		else \
			wget -qO - https://aquasecurity.github.io/trivy-repo/deb/public.key | sudo apt-key add - && \
			echo "deb https://aquasecurity.github.io/trivy-repo/deb generic main" | sudo tee /etc/apt/sources.list.d/trivy.list && \
			sudo apt-get update && \
			sudo apt-get install -y trivy; \
		fi; \
		trivy fs --severity HIGH,CRITICAL . || true; \
	fi

# Validate Docker Compose
validate-compose:
	@echo "Validating Docker Compose configuration..."
	@if command -v docker >/dev/null 2>&1; then \
		docker compose config -q && echo "✓ Docker Compose configuration is valid" || echo "✗ Docker Compose configuration has errors"; \
	else \
		echo "Docker not installed. Cannot validate Docker Compose file."; \
	fi

# Clean up test artifacts
clean:
	@echo "Cleaning up test artifacts..."
	@rm -f coverage.json coverage.html
	@rm -f trivy-results.sarif
	@echo "Cleanup complete."

# Quick test (no coverage)
quick-test:
	@echo "Running quick tests (no coverage)..."
	@chmod +x tests/*.sh
	@for test in tests/test_*.sh; do \
		if [ "$$test" != "tests/run_tests.sh" ]; then \
			echo "Running $$(basename $$test)..."; \
			$$test > /dev/null 2>&1 && echo "  ✓ PASSED" || echo "  ✗ FAILED"; \
		fi \
	done

# CI/CD test target
ci-test: install test-coverage lint validate-compose
	@echo "CI/CD test suite complete."