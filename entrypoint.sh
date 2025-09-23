#!/usr/bin/env bash
# shellcheck disable=SC2086

set -euo pipefail

# Script: entrypoint.sh
# Description: Odoo container entrypoint with database configuration

# set the postgres database host, port, user and password according to the environment
# and pass them as arguments to the odoo process if not present in the config file
: "${HOST:=${DB_PORT_5432_TCP_ADDR:='db'}}"
: "${PORT:=${DB_PORT_5432_TCP_PORT:=5432}}"
: "${USER:=${DB_ENV_POSTGRES_USER:=${POSTGRES_USER:='odoo'}}}"
: "${PASSWORD:=${DB_ENV_POSTGRES_PASSWORD:=${POSTGRES_PASSWORD:='odoo18@2024'}}}"

# install python packages
if [ -f /etc/odoo/requirements.txt ]; then
    echo "Installing Python packages..."
    pip3 install -r /etc/odoo/requirements.txt || {
        echo "Warning: Failed to install some Python packages" >&2
    }
else
    echo "Warning: requirements.txt not found" >&2
fi

# sed -i 's|raise werkzeug.exceptions.BadRequest(msg)|self.jsonrequest = {}|g' /usr/lib/python3/dist-packages/odoo/http.py

# Install logrotate if not already installed
if command -v dpkg >/dev/null 2>&1; then
    if ! dpkg -l | grep -q logrotate; then
        echo "Installing logrotate..."
        apt-get update && apt-get install -y logrotate || {
            echo "Warning: Failed to install logrotate" >&2
        }
    fi
fi

# Copy logrotate config
if [ -f /etc/odoo/logrotate ]; then
    cp /etc/odoo/logrotate /etc/logrotate.d/odoo || {
        echo "Warning: Failed to copy logrotate config" >&2
    }
else
    echo "Warning: logrotate config not found" >&2
fi

# Start cron daemon (required for logrotate)
if command -v cron >/dev/null 2>&1; then
    cron || echo "Warning: Failed to start cron daemon" >&2
fi

DB_ARGS=()
check_config() {
    local param="$1"
    local value="$2"

    if [ -n "${ODOO_RC:-}" ] && [ -f "${ODOO_RC}" ]; then
        if grep -q -E "^\s*\b${param}\b\s*=" "${ODOO_RC}"; then
            value=$(grep -E "^\s*\b${param}\b\s*=" "${ODOO_RC}" | cut -d " " -f3 | sed 's/["\n\r]//g')
        fi
    fi

    DB_ARGS+=("--${param}")
    DB_ARGS+=("${value}")
}

check_config "db_host" "${HOST}"
check_config "db_port" "${PORT}"
check_config "db_user" "${USER}"
check_config "db_password" "${PASSWORD}"

# Handle different command patterns
case "${1:-}" in
    -- | odoo)
        shift
        if [[ "${1:-}" == "scaffold" ]]; then
            exec odoo "$@"
        else
            if command -v wait-for-psql.py >/dev/null 2>&1; then
                wait-for-psql.py "${DB_ARGS[@]}" --timeout=30 || {
                    echo "Error: Failed to connect to database" >&2
                    exit 1
                }
            fi
            exec odoo "$@" "${DB_ARGS[@]}"
        fi
        ;;
    -*)
        if command -v wait-for-psql.py >/dev/null 2>&1; then
            wait-for-psql.py "${DB_ARGS[@]}" --timeout=30 || {
                echo "Error: Failed to connect to database" >&2
                exit 1
            }
        fi
        exec odoo "$@" "${DB_ARGS[@]}"
        ;;
    *)
        exec "$@"
        ;;
esac