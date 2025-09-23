# Shell Script Quality and Linting

This project uses ShellCheck for shell script linting and follows best practices for shell scripting.

## Features Added

### 1. Enhanced Error Handling
- Added `set -euo pipefail` to all scripts for strict error handling
- Implemented proper error checking for all commands
- Added informative error messages with proper stderr redirection

### 2. Improved Portability
- Changed shebang from `#!/bin/bash` to `#!/usr/bin/env bash` for better portability
- Added OS detection for macOS vs Linux compatibility
- Proper handling of missing commands (sudo, docker-compose)

### 3. ShellCheck Compliance
- Fixed all variable quoting issues
- Resolved command substitution problems
- Improved function declarations
- Added proper parameter validation

### 4. Script Improvements

#### run.sh
- Added argument validation
- Port number validation (1-65535)
- Better error messages
- Fallback for systems without sudo
- Proper Docker/Docker Compose detection
- Enhanced user feedback

#### entrypoint.sh
- Added file existence checks
- Improved error handling for missing dependencies
- Better database connection error reporting
- Safe handling of optional features (logrotate, cron)

## Testing Scripts

### Local Testing
Run the included validation script:
```bash
./check-scripts.sh
```

### Manual ShellCheck
If ShellCheck is installed:
```bash
shellcheck *.sh
```

### Installing ShellCheck

#### Ubuntu/Debian
```bash
sudo apt-get update
sudo apt-get install shellcheck
```

#### macOS
```bash
brew install shellcheck
```

#### Other Systems
Visit: https://github.com/koalaman/shellcheck#installing

## GitHub Actions Integration

A GitHub Actions workflow has been added at `.github/workflows/shellcheck.yml` that will:
- Automatically run ShellCheck on all shell scripts
- Trigger on push and pull requests
- Check files with bash shebang regardless of extension
- Provide detailed linting reports

## Configuration

The `.shellcheckrc` file configures ShellCheck with:
- All optional checks enabled
- Minimum severity: warning
- Shell: bash

## Best Practices Implemented

1. **Strict Mode**: All scripts use `set -euo pipefail`
   - `-e`: Exit on error
   - `-u`: Treat unset variables as errors
   - `-o pipefail`: Pipes fail on first error

2. **Variable Quoting**: All variables are properly quoted to prevent word splitting

3. **Command Checking**: Using `command -v` for portable command detection

4. **Error Messages**: All errors output to stderr with descriptive messages

5. **Exit Codes**: Proper exit codes for different error conditions

6. **Validation**: Input validation for all user-provided parameters

## Script Descriptions

### run.sh
Main installation and setup script for Odoo Docker deployment.
- Validates inputs
- Clones repository
- Sets up permissions
- Configures system settings
- Starts Docker containers

### entrypoint.sh
Container entrypoint script for Odoo.
- Configures database connections
- Installs Python dependencies
- Sets up log rotation
- Handles various startup modes

### check-scripts.sh
Local validation and linting helper.
- Finds all shell scripts
- Performs syntax checking
- Runs ShellCheck if available
- Provides colored output for terminals

## Compatibility

Scripts are compatible with:
- Linux (Ubuntu, Debian, CentOS, etc.)
- macOS
- Docker environments
- Systems with or without sudo

## Security Improvements

- Proper permission settings (700 for installation directory)
- No silent error suppression
- Validation of all inputs
- Safe handling of passwords and sensitive data