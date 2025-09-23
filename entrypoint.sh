#!/bin/bash
#
# Odoo Container Entrypoint Script
# Purpose: Configure and start Odoo with proper database connection
# Environment Variables:
#   - HOST: Database host (default: db)
#   - PORT: Database port (default: 5432)
#   - USER: Database user (default: odoo)
#   - PASSWORD: Database password (default: odoo18@2024)
#

set -euo pipefail  # Exit on error, undefined variables, and pipe failures

# Constants
readonly REQUIREMENTS_FILE="/etc/odoo/requirements.txt"
readonly LOGROTATE_CONFIG="/etc/odoo/logrotate"
readonly LOGROTATE_DEST="/etc/logrotate.d/odoo"
readonly DEFAULT_DB_HOST="db"
readonly DEFAULT_DB_PORT="5432"
readonly DEFAULT_DB_USER="odoo"
readonly DEFAULT_DB_PASSWORD="odoo18@2024"
readonly DB_TIMEOUT=30

# Functions
log_info() {
    echo "[INFO] $1"
}

log_error() {
    echo "[ERROR] $1" >&2
}

# Set database connection parameters with fallbacks
setup_db_params() {
    # Use environment variables with multiple fallback options
    HOST="${HOST:-${DB_PORT_5432_TCP_ADDR:-$DEFAULT_DB_HOST}}"
    PORT="${PORT:-${DB_PORT_5432_TCP_PORT:-$DEFAULT_DB_PORT}}"
    USER="${USER:-${DB_ENV_POSTGRES_USER:-${POSTGRES_USER:-$DEFAULT_DB_USER}}}"
    PASSWORD="${PASSWORD:-${DB_ENV_POSTGRES_PASSWORD:-${POSTGRES_PASSWORD:-$DEFAULT_DB_PASSWORD}}}"

    log_info "Database configuration: host=$HOST, port=$PORT, user=$USER"
}

# Install Python packages from requirements file
install_python_packages() {
    if [ -f "$REQUIREMENTS_FILE" ]; then
        log_info "Installing Python packages from requirements.txt..."
        pip3 install --no-cache-dir -r "$REQUIREMENTS_FILE" || {
            log_error "Failed to install Python packages"
            return 1
        }
    else
        log_info "No requirements.txt file found, skipping Python package installation"
    fi
}

# Setup logrotate for Odoo logs
setup_logrotate() {
    log_info "Setting up logrotate configuration..."

    # Install logrotate if not present
    if ! command -v logrotate &> /dev/null; then
        log_info "Installing logrotate..."
        apt-get update -qq && apt-get install -y --no-install-recommends logrotate || {
            log_error "Failed to install logrotate"
            return 1
        }
    fi

    # Copy logrotate config if it exists
    if [ -f "$LOGROTATE_CONFIG" ]; then
        cp "$LOGROTATE_CONFIG" "$LOGROTATE_DEST"
        log_info "Logrotate configuration installed"
    else
        log_info "No logrotate configuration file found at $LOGROTATE_CONFIG"
    fi

    # Start cron daemon for logrotate
    if command -v cron &> /dev/null; then
        cron
        log_info "Cron daemon started for logrotate"
    fi
}

# Parse Odoo configuration file for database parameters
parse_odoo_config() {
    local param="$1"
    local value="$2"

    # Check if parameter exists in config file
    if [ -n "${ODOO_RC:-}" ] && [ -f "$ODOO_RC" ]; then
        if grep -q -E "^\s*\b${param}\b\s*=" "$ODOO_RC"; then
            # Extract value from config file
            value=$(grep -E "^\s*\b${param}\b\s*=" "$ODOO_RC" | cut -d "=" -f2 | sed 's/^[[:space:]]*//;s/[[:space:]]*$//;s/["\n\r]//g')
            log_info "Using $param from config file: $value"
        fi
    fi

    echo "$value"
}

# Build database connection arguments
build_db_args() {
    local -a db_args=()

    # Parse configuration file if it exists
    HOST=$(parse_odoo_config "db_host" "$HOST")
    PORT=$(parse_odoo_config "db_port" "$PORT")
    USER=$(parse_odoo_config "db_user" "$USER")
    PASSWORD=$(parse_odoo_config "db_password" "$PASSWORD")

    # Build argument array
    db_args+=("--db_host" "$HOST")
    db_args+=("--db_port" "$PORT")
    db_args+=("--db_user" "$USER")
    db_args+=("--db_password" "$PASSWORD")

    echo "${db_args[@]}"
}

# Wait for PostgreSQL to be ready
wait_for_postgres() {
    local db_args=("$@")

    log_info "Waiting for PostgreSQL to be ready (timeout: ${DB_TIMEOUT}s)..."

    if command -v wait-for-psql.py &> /dev/null; then
        wait-for-psql.py "${db_args[@]}" --timeout="$DB_TIMEOUT" || {
            log_error "PostgreSQL is not ready after ${DB_TIMEOUT} seconds"
            return 1
        }
    else
        # Fallback: basic PostgreSQL check
        local count=0
        while ! pg_isready -h "$HOST" -p "$PORT" -U "$USER" &> /dev/null; do
            count=$((count + 1))
            if [ $count -ge "$DB_TIMEOUT" ]; then
                log_error "PostgreSQL is not ready after ${DB_TIMEOUT} seconds"
                return 1
            fi
            sleep 1
        done
    fi

    log_info "PostgreSQL is ready"
}

# Main execution
main() {
    log_info "Starting Odoo container initialization..."

    # Setup database parameters
    setup_db_params

    # Install Python packages
    install_python_packages

    # Setup logrotate
    setup_logrotate

    # Build database arguments
    local db_args
    db_args=$(build_db_args)

    # Parse command arguments
    case "${1:-}" in
        -- | odoo)
            shift
            if [[ "${1:-}" == "scaffold" ]]; then
                # Scaffold doesn't need database connection
                log_info "Running Odoo scaffold command..."
                exec odoo "$@"
            else
                # Wait for database and run Odoo
                wait_for_postgres $db_args
                log_info "Starting Odoo server..."
                # shellcheck disable=SC2086
                exec odoo "$@" $db_args
            fi
            ;;
        -*)
            # Odoo with command line arguments
            wait_for_postgres $db_args
            log_info "Starting Odoo with arguments..."
            # shellcheck disable=SC2086
            exec odoo "$@" $db_args
            ;;
        *)
            # Run custom command
            log_info "Running custom command: $*"
            exec "$@"
            ;;
    esac
}

# Run main function
main "$@"