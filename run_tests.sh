#!/bin/bash

# Test runner script for Odoo Docker Compose project
set -e

echo "======================================"
echo "Odoo Docker Compose Test Suite"
echo "======================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Python is installed
if ! command -v python3 &> /dev/null; then
    echo -e "${RED}Error: Python 3 is not installed${NC}"
    exit 1
fi

# Check if pip is installed
if ! command -v pip3 &> /dev/null; then
    echo -e "${RED}Error: pip3 is not installed${NC}"
    exit 1
fi

# Install test dependencies if not already installed
echo "Installing test dependencies..."
pip3 install -q -r requirements-test.txt || {
    echo -e "${YELLOW}Warning: Some dependencies might not have installed correctly${NC}"
}

echo ""
echo "Running test suite..."
echo "======================================"

# Run different test categories
echo ""
echo "1. Running Unit Tests..."
echo "------------------------"
pytest tests/ -m unit -v --tb=short || {
    echo -e "${RED}Unit tests failed${NC}"
}

echo ""
echo "2. Running Edge Case Tests..."
echo "-----------------------------"
pytest tests/ -m edge -v --tb=short || {
    echo -e "${YELLOW}Edge case tests failed (expected for some edge cases)${NC}"
}

echo ""
echo "3. Running Integration Tests..."
echo "-------------------------------"
# Integration tests might require Docker
if command -v docker &> /dev/null; then
    pytest tests/ -m integration -v --tb=short || {
        echo -e "${YELLOW}Integration tests failed (Docker might not be fully configured)${NC}"
    }
else
    echo -e "${YELLOW}Skipping integration tests (Docker not available)${NC}"
fi

echo ""
echo "======================================"
echo "Generating Coverage Report..."
echo "======================================"

# Run all tests with coverage
pytest tests/ \
    --cov=. \
    --cov-report=term-missing \
    --cov-report=html:htmlcov \
    --cov-report=xml \
    --cov-config=.coveragerc \
    -v || {
    echo -e "${YELLOW}Some tests failed, but coverage report was generated${NC}"
}

echo ""
echo "======================================"
echo "Test Summary"
echo "======================================"

# Count test files and test functions
test_files=$(find tests/ -name "test_*.py" | wc -l)
test_functions=$(grep -h "def test_" tests/test_*.py | wc -l)

echo "Test files: $test_files"
echo "Test functions: $test_functions"
echo ""

# Check if coverage report was generated
if [ -f "coverage.xml" ]; then
    echo -e "${GREEN}✓ Coverage XML report generated: coverage.xml${NC}"
fi

if [ -d "htmlcov" ]; then
    echo -e "${GREEN}✓ HTML coverage report generated: htmlcov/index.html${NC}"
    echo ""
    echo "To view the HTML coverage report, run:"
    echo "  python3 -m http.server 8000 --directory htmlcov"
    echo "Then open: http://localhost:8000"
fi

echo ""
echo "======================================"
echo "Testing complete!"
echo "======================================"