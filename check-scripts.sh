#!/usr/bin/env bash
# shellcheck disable=SC2086

set -euo pipefail

# Script: check-scripts.sh
# Description: Local script validation and linting helper
# Usage: ./check-scripts.sh

echo "============================================"
echo "Shell Script Validation and Linting"
echo "============================================"
echo

# Colors for output (if terminal supports it)
if [ -t 1 ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[1;33m'
    NC='\033[0m' # No Color
else
    RED=''
    GREEN=''
    YELLOW=''
    NC=''
fi

# Find all shell scripts
SCRIPTS=()
while IFS= read -r -d '' file; do
    SCRIPTS+=("$file")
done < <(find . -type f -name "*.sh" -not -path "./.git/*" -not -path "./node_modules/*" -print0)

# Add files with bash shebang but no .sh extension
while IFS= read -r file; do
    if [[ ! "${file}" =~ \.sh$ ]]; then
        SCRIPTS+=("$file")
    fi
done < <(grep -r -l '^#!/.*bash' . --exclude-dir=.git --exclude-dir=node_modules --exclude="*.sh" 2>/dev/null || true)

if [ ${#SCRIPTS[@]} -eq 0 ]; then
    echo "No shell scripts found."
    exit 0
fi

echo "Found ${#SCRIPTS[@]} shell script(s) to check:"
printf '%s\n' "${SCRIPTS[@]}"
echo

# Check if ShellCheck is installed
HAS_SHELLCHECK=false
if command -v shellcheck >/dev/null 2>&1; then
    HAS_SHELLCHECK=true
    echo -e "${GREEN}✓ ShellCheck is installed${NC}"
    shellcheck --version | head -n 2
else
    echo -e "${YELLOW}⚠ ShellCheck is not installed${NC}"
    echo "  Install with: apt-get install shellcheck (Ubuntu/Debian)"
    echo "              : brew install shellcheck (macOS)"
    echo "              : https://github.com/koalaman/shellcheck#installing"
fi
echo

# Perform syntax checking
echo "Running syntax check..."
echo "------------------------"
SYNTAX_ERRORS=0
for script in "${SCRIPTS[@]}"; do
    if bash -n "$script" 2>/dev/null; then
        echo -e "${GREEN}✓${NC} $script - Syntax OK"
    else
        echo -e "${RED}✗${NC} $script - Syntax Error"
        bash -n "$script" 2>&1 | sed 's/^/  /'
        ((SYNTAX_ERRORS++))
    fi
done
echo

# Run ShellCheck if available
if [ "$HAS_SHELLCHECK" = true ]; then
    echo "Running ShellCheck analysis..."
    echo "------------------------------"
    SHELLCHECK_ERRORS=0
    for script in "${SCRIPTS[@]}"; do
        if shellcheck "$script"; then
            echo -e "${GREEN}✓${NC} $script - No issues found"
        else
            ((SHELLCHECK_ERRORS++)) || true
        fi
    done
    echo

    if [ $SHELLCHECK_ERRORS -eq 0 ]; then
        echo -e "${GREEN}All scripts passed ShellCheck!${NC}"
    else
        echo -e "${YELLOW}Found issues in $SHELLCHECK_ERRORS script(s)${NC}"
        echo "Run 'shellcheck <script>' for detailed information"
    fi
fi

# Summary
echo
echo "============================================"
echo "Summary"
echo "============================================"
if [ $SYNTAX_ERRORS -eq 0 ]; then
    echo -e "${GREEN}✓ All scripts have valid syntax${NC}"
else
    echo -e "${RED}✗ $SYNTAX_ERRORS script(s) have syntax errors${NC}"
    exit 1
fi

if [ "$HAS_SHELLCHECK" = false ]; then
    echo -e "${YELLOW}⚠ Install ShellCheck for comprehensive linting${NC}"
fi

echo
echo "Validation complete!"