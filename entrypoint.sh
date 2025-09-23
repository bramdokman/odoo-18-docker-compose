#!/bin/bash
set -euo pipefail

# Script configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly REQUIREMENTS_FILE="/etc/odoo/requirements.txt"
readonly LOGROTATE_SOURCE="/etc/odoo/logrotate"
readonly LOGROTATE_DEST="/etc/logrotate.d/odoo"

# Error handling
error_exit() {
    echo "[ERROR] ${SCRIPT_NAME}: $1" >&2
    exit 1
}

info_msg() {
    echo "[INFO] ${SCRIPT_NAME}: $1"
}

# Set database connection defaults
# Use environment variables with fallback defaults
setup_database_config() {
    : "${HOST:=${DB_PORT_5432_TCP_ADDR:='db'}}"
    : "${PORT:=${DB_PORT_5432_TCP_PORT:=5432}}"
    : "${USER:=${DB_ENV_POSTGRES_USER:=${POSTGRES_USER:='odoo'}}}"
    : "${PASSWORD:=${DB_ENV_POSTGRES_PASSWORD:=${POSTGRES_PASSWORD:='odoo18@2024'}}}"

    # Export for child processes
    export HOST PORT USER PASSWORD
}

# Install Python dependencies
install_python_packages() {
    if [[ -f "${REQUIREMENTS_FILE}" ]]; then
        info_msg "Installing Python packages from requirements.txt..."
        pip3 install -r "${REQUIREMENTS_FILE}" || error_exit "Failed to install Python packages"
    else
        info_msg "No requirements.txt found at ${REQUIREMENTS_FILE}, skipping Python package installation"
    fi
}

# Setup logrotate configuration
setup_logrotate() {
    info_msg "Setting up logrotate configuration..."

    # Install logrotate if not already installed
    if ! command -v logrotate &> /dev/null; then
        info_msg "Installing logrotate..."
        apt-get update || error_exit "Failed to update package list"
        apt-get install -y logrotate || error_exit "Failed to install logrotate"
    fi

    # Copy logrotate config
    if [[ -f "${LOGROTATE_SOURCE}" ]]; then
        cp "${LOGROTATE_SOURCE}" "${LOGROTATE_DEST}" || error_exit "Failed to copy logrotate configuration"
        info_msg "Logrotate configuration copied successfully"
    else
        info_msg "No logrotate configuration found at ${LOGROTATE_SOURCE}"
    fi

    # Start cron daemon (required for logrotate)
    info_msg "Starting cron daemon for logrotate..."
    cron || error_exit "Failed to start cron daemon"
}

# Check and update Odoo configuration parameters
check_config() {
    local param="$1"
    local value="$2"

    # Check if parameter exists in Odoo config file
    if [[ -n "${ODOO_RC:-}" ]] && [[ -f "${ODOO_RC}" ]]; then
        if grep -q -E "^\s*\b${param}\b\s*=" "${ODOO_RC}"; then
            value="$(grep -E "^\s*\b${param}\b\s*=" "${ODOO_RC}" | cut -d " " -f3 | sed 's/["\n\r]//g')"
            info_msg "Using ${param} from config file: ${value}"
        fi
    fi

    DB_ARGS+=("--${param}")
    DB_ARGS+=("${value}")
}

# Build database connection arguments
build_database_args() {
    DB_ARGS=()
    check_config "db_host" "${HOST}"
    check_config "db_port" "${PORT}"
    check_config "db_user" "${USER}"
    check_config "db_password" "${PASSWORD}"
}

# Wait for PostgreSQL and start Odoo
start_odoo_with_wait() {
    local timeout=30

    info_msg "Waiting for PostgreSQL (timeout: ${timeout}s)..."
    if command -v wait-for-psql.py &> /dev/null; then
        wait-for-psql.py "${DB_ARGS[@]}" --timeout="${timeout}" || \
            error_exit "PostgreSQL is not available after ${timeout} seconds"
    else
        info_msg "wait-for-psql.py not found, skipping PostgreSQL check"
    fi

    info_msg "Starting Odoo..."
    exec odoo "$@" "${DB_ARGS[@]}"
}

# Main function
main() {
    info_msg "Initializing Odoo container..."

    # Setup environment
    setup_database_config
    install_python_packages
    setup_logrotate
    build_database_args

    # Handle different command patterns
    case "${1:-}" in
        -- | odoo)
            shift
            if [[ "${1:-}" == "scaffold" ]]; then
                info_msg "Running Odoo scaffold command..."
                exec odoo "$@"
            else
                start_odoo_with_wait "$@"
            fi
            ;;
        -*)
            # Command starts with a flag
            start_odoo_with_wait "$@"
            ;;
        *)
            # Pass through to any other command
            if [[ $# -gt 0 ]]; then
                info_msg "Executing custom command: $*"
                exec "$@"
            else
                # No arguments provided, start Odoo with defaults
                start_odoo_with_wait
            fi
            ;;
    esac
}

# Run main function with all arguments
main "$@"