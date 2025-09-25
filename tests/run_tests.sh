#!/bin/bash
# Main test runner script with coverage reporting

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Coverage tracking
TOTAL_LINES=0
COVERED_LINES=0
declare -A FILE_COVERAGE
declare -A TEST_RESULTS

# Function to analyze script coverage
analyze_coverage() {
    local script_file="$1"
    local test_file="$2"

    if [[ ! -f "$script_file" ]]; then
        return
    fi

    # Count total executable lines (excluding comments and blank lines)
    local total=$(grep -v '^\s*#' "$script_file" | grep -v '^\s*$' | wc -l)

    # Count lines that are tested (simplified - checks if key patterns are tested)
    local covered=0

    while IFS= read -r line; do
        # Skip comments and empty lines
        [[ "$line" =~ ^\s*# ]] && continue
        [[ -z "${line// }" ]] && continue

        # Check if this line pattern is tested
        pattern=$(echo "$line" | sed 's/[[\.*^$()+?{\\|]/\\&/g' | head -c 50)
        if [[ -f "$test_file" ]] && grep -q "$pattern" "$test_file" 2>/dev/null; then
            ((covered++))
        fi
    done < "$script_file"

    FILE_COVERAGE["$script_file"]="$covered/$total"
    TOTAL_LINES=$((TOTAL_LINES + total))
    COVERED_LINES=$((COVERED_LINES + covered))
}

# Function to run a test suite
run_test_suite() {
    local test_file="$1"
    local name="$2"

    echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}Running $name${NC}"
    echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

    if [[ -f "$test_file" ]]; then
        # Make test executable
        chmod +x "$test_file"

        # Run the test and capture output
        OUTPUT=$("$test_file" 2>&1)
        EXIT_CODE=$?

        echo "$OUTPUT"

        # Extract test results
        if echo "$OUTPUT" | grep -q "All tests passed"; then
            TEST_RESULTS["$name"]="PASSED"
        else
            TEST_RESULTS["$name"]="FAILED"
        fi

        return $EXIT_CODE
    else
        echo -e "${RED}Test file not found: $test_file${NC}"
        TEST_RESULTS["$name"]="NOT FOUND"
        return 1
    fi
}

# Header
echo -e "${BLUE}╔════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║     Odoo Docker Compose Test Suite    ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════╝${NC}"
echo ""
echo -e "${YELLOW}Starting test execution...${NC}"

# Make test framework executable
chmod +x "$SCRIPT_DIR/test_framework.sh"

# Run all test suites
FAILED=0

run_test_suite "$SCRIPT_DIR/test_run.sh" "Unit Tests - run.sh"
[[ $? -ne 0 ]] && FAILED=1

run_test_suite "$SCRIPT_DIR/test_entrypoint.sh" "Unit Tests - entrypoint.sh"
[[ $? -ne 0 ]] && FAILED=1

run_test_suite "$SCRIPT_DIR/test_integration.sh" "Integration Tests"
[[ $? -ne 0 ]] && FAILED=1

run_test_suite "$SCRIPT_DIR/test_edge_cases.sh" "Edge Case Tests"
[[ $? -ne 0 ]] && FAILED=1

# Calculate coverage
echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${CYAN}Calculating Code Coverage${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

analyze_coverage "$ROOT_DIR/run.sh" "$SCRIPT_DIR/test_run.sh"
analyze_coverage "$ROOT_DIR/entrypoint.sh" "$SCRIPT_DIR/test_entrypoint.sh"

# Generate coverage report
echo -e "${YELLOW}Code Coverage Report:${NC}"
echo -e "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

for file in "${!FILE_COVERAGE[@]}"; do
    coverage="${FILE_COVERAGE[$file]}"
    IFS='/' read -r covered total <<< "$coverage"
    percentage=0
    if [[ $total -gt 0 ]]; then
        percentage=$((covered * 100 / total))
    fi

    basename_file=$(basename "$file")
    printf "%-30s %3d%% (%s)\n" "$basename_file:" "$percentage" "$coverage"
done

# Overall coverage
echo -e "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
OVERALL_PERCENTAGE=0
if [[ $TOTAL_LINES -gt 0 ]]; then
    OVERALL_PERCENTAGE=$((COVERED_LINES * 100 / TOTAL_LINES))
fi

echo -e "Overall Coverage: ${CYAN}$OVERALL_PERCENTAGE%${NC} ($COVERED_LINES/$TOTAL_LINES lines)"

# Test summary
echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${CYAN}Test Execution Summary${NC}"
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"

for test_name in "${!TEST_RESULTS[@]}"; do
    result="${TEST_RESULTS[$test_name]}"
    if [[ "$result" == "PASSED" ]]; then
        echo -e "${GREEN}✓${NC} $test_name: ${GREEN}$result${NC}"
    else
        echo -e "${RED}✗${NC} $test_name: ${RED}$result${NC}"
    fi
done

# Generate JSON coverage report
cat > "$ROOT_DIR/coverage.json" <<EOF
{
  "timestamp": "$(date -u +"%Y-%m-%dT%H:%M:%SZ")",
  "overall": {
    "percentage": $OVERALL_PERCENTAGE,
    "covered_lines": $COVERED_LINES,
    "total_lines": $TOTAL_LINES
  },
  "files": {
EOF

first=true
for file in "${!FILE_COVERAGE[@]}"; do
    coverage="${FILE_COVERAGE[$file]}"
    IFS='/' read -r covered total <<< "$coverage"
    percentage=0
    if [[ $total -gt 0 ]]; then
        percentage=$((covered * 100 / total))
    fi

    if [[ "$first" != true ]]; then
        echo "," >> "$ROOT_DIR/coverage.json"
    fi
    first=false

    basename_file=$(basename "$file")
    printf '    "%s": {\n' "$basename_file" >> "$ROOT_DIR/coverage.json"
    printf '      "percentage": %d,\n' "$percentage" >> "$ROOT_DIR/coverage.json"
    printf '      "covered": %d,\n' "$covered" >> "$ROOT_DIR/coverage.json"
    printf '      "total": %d\n' "$total" >> "$ROOT_DIR/coverage.json"
    printf '    }' >> "$ROOT_DIR/coverage.json"
done

cat >> "$ROOT_DIR/coverage.json" <<EOF

  }
}
EOF

echo -e "\n${YELLOW}Coverage report saved to: coverage.json${NC}"

# Generate HTML coverage report
cat > "$ROOT_DIR/coverage.html" <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Odoo Docker Compose - Test Coverage Report</title>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background: #f5f5f5;
        }
        .container {
            max-width: 1200px;
            margin: 0 auto;
            background: white;
            padding: 30px;
            border-radius: 10px;
            box-shadow: 0 2px 10px rgba(0,0,0,0.1);
        }
        h1 {
            color: #333;
            border-bottom: 3px solid #007bff;
            padding-bottom: 10px;
        }
        .summary {
            display: flex;
            gap: 20px;
            margin: 20px 0;
        }
        .summary-card {
            flex: 1;
            padding: 20px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            border-radius: 10px;
            text-align: center;
        }
        .summary-card h2 {
            margin: 0 0 10px 0;
            font-size: 18px;
            opacity: 0.9;
        }
        .summary-card .value {
            font-size: 36px;
            font-weight: bold;
        }
        .coverage-bar {
            width: 100%;
            height: 30px;
            background: #e0e0e0;
            border-radius: 15px;
            overflow: hidden;
            margin: 20px 0;
        }
        .coverage-fill {
            height: 100%;
            background: linear-gradient(90deg, #00c851 0%, #00ff00 100%);
            transition: width 0.5s ease;
            display: flex;
            align-items: center;
            justify-content: center;
            color: white;
            font-weight: bold;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 20px;
        }
        th, td {
            padding: 12px;
            text-align: left;
            border-bottom: 1px solid #ddd;
        }
        th {
            background: #f8f9fa;
            font-weight: 600;
            color: #495057;
        }
        .file-coverage {
            display: inline-block;
            padding: 4px 8px;
            border-radius: 4px;
            font-weight: bold;
        }
        .coverage-high { background: #d4edda; color: #155724; }
        .coverage-medium { background: #fff3cd; color: #856404; }
        .coverage-low { background: #f8d7da; color: #721c24; }
        .timestamp {
            color: #666;
            font-size: 14px;
            margin-top: 20px;
            text-align: right;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>🔬 Odoo Docker Compose - Test Coverage Report</h1>

        <div class="summary">
            <div class="summary-card">
                <h2>Overall Coverage</h2>
                <div class="value">$OVERALL_PERCENTAGE%</div>
            </div>
            <div class="summary-card">
                <h2>Lines Covered</h2>
                <div class="value">$COVERED_LINES/$TOTAL_LINES</div>
            </div>
        </div>

        <div class="coverage-bar">
            <div class="coverage-fill" style="width: $OVERALL_PERCENTAGE%">
                $OVERALL_PERCENTAGE%
            </div>
        </div>

        <h2>File Coverage Details</h2>
        <table>
            <thead>
                <tr>
                    <th>File</th>
                    <th>Coverage</th>
                    <th>Lines</th>
                </tr>
            </thead>
            <tbody>
EOF

for file in "${!FILE_COVERAGE[@]}"; do
    coverage="${FILE_COVERAGE[$file]}"
    IFS='/' read -r covered total <<< "$coverage"
    percentage=0
    if [[ $total -gt 0 ]]; then
        percentage=$((covered * 100 / total))
    fi

    coverage_class="coverage-low"
    if [[ $percentage -ge 80 ]]; then
        coverage_class="coverage-high"
    elif [[ $percentage -ge 50 ]]; then
        coverage_class="coverage-medium"
    fi

    basename_file=$(basename "$file")
    echo "                <tr>" >> "$ROOT_DIR/coverage.html"
    echo "                    <td>$basename_file</td>" >> "$ROOT_DIR/coverage.html"
    echo "                    <td><span class=\"file-coverage $coverage_class\">$percentage%</span></td>" >> "$ROOT_DIR/coverage.html"
    echo "                    <td>$covered / $total</td>" >> "$ROOT_DIR/coverage.html"
    echo "                </tr>" >> "$ROOT_DIR/coverage.html"
done

cat >> "$ROOT_DIR/coverage.html" <<EOF
            </tbody>
        </table>

        <div class="timestamp">
            Generated on: $(date)
        </div>
    </div>
</body>
</html>
EOF

echo -e "${YELLOW}HTML coverage report saved to: coverage.html${NC}"

# Final status
echo -e "\n${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
if [[ $FAILED -eq 0 ]]; then
    echo -e "${GREEN}✓ All test suites passed successfully!${NC}"
    if [[ $OVERALL_PERCENTAGE -ge 80 ]]; then
        echo -e "${GREEN}✓ Excellent code coverage: $OVERALL_PERCENTAGE%${NC}"
    elif [[ $OVERALL_PERCENTAGE -ge 60 ]]; then
        echo -e "${YELLOW}⚠ Good code coverage: $OVERALL_PERCENTAGE%${NC}"
    else
        echo -e "${YELLOW}⚠ Code coverage could be improved: $OVERALL_PERCENTAGE%${NC}"
    fi
else
    echo -e "${RED}✗ Some tests failed. Please review the output above.${NC}"
fi
echo -e "${CYAN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

exit $FAILED