#!/usr/bin/env bash
# shellcheck disable=SC2086

set -euo pipefail

# Script: run.sh
# Description: Install and run Odoo in Docker with proper configuration
# Usage: ./run.sh <destination> <port> <chat_port>

# Validate arguments
if [ $# -ne 3 ]; then
    echo "Error: Invalid number of arguments" >&2
    echo "Usage: $0 <destination> <port> <chat_port>" >&2
    exit 1
fi

DESTINATION="$1"
PORT="$2"
CHAT="$3"

# Validate port numbers
if ! [[ "$PORT" =~ ^[0-9]+$ ]] || [ "$PORT" -lt 1 ] || [ "$PORT" -gt 65535 ]; then
    echo "Error: Invalid port number: $PORT" >&2
    exit 1
fi

if ! [[ "$CHAT" =~ ^[0-9]+$ ]] || [ "$CHAT" -lt 1 ] || [ "$CHAT" -gt 65535 ]; then
    echo "Error: Invalid chat port number: $CHAT" >&2
    exit 1
fi

# Clone Odoo directory
echo "Cloning Odoo repository to ${DESTINATION}..."
if ! git clone --depth=1 https://github.com/minhng92/odoo-18-docker-compose "${DESTINATION}"; then
    echo "Error: Failed to clone repository" >&2
    exit 1
fi
rm -rf "${DESTINATION}/.git"

# Create PostgreSQL directory
echo "Creating PostgreSQL directory..."
mkdir -p "${DESTINATION}/postgresql"

# Change ownership to current user and set restrictive permissions for security
echo "Setting permissions..."
if command -v sudo >/dev/null 2>&1; then
    sudo chown -R "${USER}:${USER}" "${DESTINATION}"
    sudo chmod -R 700 "${DESTINATION}"  # Only the user has access
else
    chown -R "${USER}:${USER}" "${DESTINATION}" 2>/dev/null || true
    chmod -R 700 "${DESTINATION}"
fi

# Check if running on macOS
if [[ "${OSTYPE}" == "darwin"* ]]; then
    echo "Running on macOS. Skipping inotify configuration."
else
    echo "Configuring inotify for Linux..."
    # System configuration
    if [ -f /etc/sysctl.conf ]; then
        if grep -qF "fs.inotify.max_user_watches" /etc/sysctl.conf; then
            echo "inotify already configured: $(grep -F "fs.inotify.max_user_watches" /etc/sysctl.conf)"
        else
            if command -v sudo >/dev/null 2>&1; then
                echo "fs.inotify.max_user_watches = 524288" | sudo tee -a /etc/sysctl.conf >/dev/null
                sudo sysctl -p >/dev/null 2>&1 || true
            else
                echo "Warning: Cannot configure inotify without sudo" >&2
            fi
        fi
    fi
fi

# Set ports in docker-compose.yml
echo "Updating docker-compose configuration..."
if [ ! -f "${DESTINATION}/docker-compose.yml" ]; then
    echo "Error: docker-compose.yml not found in ${DESTINATION}" >&2
    exit 1
fi

if [[ "${OSTYPE}" == "darwin"* ]]; then
    # macOS sed syntax
    sed -i '' "s/10018/${PORT}/g" "${DESTINATION}/docker-compose.yml"
    sed -i '' "s/20018/${CHAT}/g" "${DESTINATION}/docker-compose.yml"
else
    # Linux sed syntax
    sed -i "s/10018/${PORT}/g" "${DESTINATION}/docker-compose.yml"
    sed -i "s/20018/${CHAT}/g" "${DESTINATION}/docker-compose.yml"
fi

# Set file and directory permissions after installation
echo "Setting file permissions..."
find "${DESTINATION}" -type f -exec chmod 644 {} \;
find "${DESTINATION}" -type d -exec chmod 755 {} \;

if [ -f "${DESTINATION}/entrypoint.sh" ]; then
    chmod +x "${DESTINATION}/entrypoint.sh"
else
    echo "Warning: entrypoint.sh not found" >&2
fi

# Run Odoo
echo "Starting Odoo containers..."
if command -v docker-compose >/dev/null 2>&1; then
    if ! docker-compose -f "${DESTINATION}/docker-compose.yml" up -d; then
        echo "Error: Failed to start containers with docker-compose" >&2
        exit 1
    fi
elif command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    if ! docker compose -f "${DESTINATION}/docker-compose.yml" up -d; then
        echo "Error: Failed to start containers with docker compose" >&2
        exit 1
    fi
else
    echo "Error: Neither docker-compose nor docker compose command found" >&2
    echo "Please install Docker and Docker Compose" >&2
    exit 1
fi

echo
echo "==========================================="
echo "Odoo installation completed successfully!"
echo "==========================================="
echo "URL: http://localhost:${PORT}"
echo "Master Password: minhng.info"
echo "Live chat port: ${CHAT}"
echo "Installation directory: ${DESTINATION}"
echo "=========================================="