#!/bin/bash
set -euo pipefail

# Script configuration
readonly SCRIPT_NAME="$(basename "$0")"
readonly ODOO_REPO="https://github.com/minhng92/odoo-18-docker-compose"

# Error handling
error_exit() {
    echo "[ERROR] $1" >&2
    exit 1
}

info_msg() {
    echo "[INFO] $1"
}

# Validate arguments
validate_arguments() {
    if [[ $# -ne 3 ]]; then
        error_exit "Usage: ${SCRIPT_NAME} <destination_path> <port> <chat_port>"
    fi

    local destination="$1"
    local port="$2"
    local chat_port="$3"

    # Validate port numbers
    if ! [[ "$port" =~ ^[0-9]+$ ]] || (( port < 1 || port > 65535 )); then
        error_exit "Invalid port number: ${port}"
    fi

    if ! [[ "$chat_port" =~ ^[0-9]+$ ]] || (( chat_port < 1 || chat_port > 65535 )); then
        error_exit "Invalid chat port number: ${chat_port}"
    fi

    # Check if destination already exists
    if [[ -d "$destination" ]]; then
        error_exit "Destination directory already exists: ${destination}"
    fi
}

# Clone and prepare Odoo directory
setup_odoo_directory() {
    local destination="$1"

    info_msg "Cloning Odoo repository to ${destination}..."
    git clone --depth=1 "${ODOO_REPO}" "${destination}" || error_exit "Failed to clone repository"

    rm -rf "${destination}/.git" || error_exit "Failed to remove .git directory"

    info_msg "Creating PostgreSQL directory..."
    mkdir -p "${destination}/postgresql" || error_exit "Failed to create PostgreSQL directory"
}

# Set proper permissions
set_permissions() {
    local destination="$1"

    info_msg "Setting ownership and permissions..."
    sudo chown -R "${USER}:${USER}" "${destination}" || error_exit "Failed to change ownership"
    sudo chmod -R 700 "${destination}" || error_exit "Failed to set directory permissions"

    # Set file and directory permissions after installation
    find "${destination}" -type f -exec chmod 644 {} \; || error_exit "Failed to set file permissions"
    find "${destination}" -type d -exec chmod 755 {} \; || error_exit "Failed to set directory permissions"

    chmod +x "${destination}/entrypoint.sh" || error_exit "Failed to make entrypoint.sh executable"
}

# Configure system settings (Linux only)
configure_system() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        info_msg "Running on macOS. Skipping inotify configuration."
        return 0
    fi

    info_msg "Configuring system settings..."
    if grep -qF "fs.inotify.max_user_watches" /etc/sysctl.conf; then
        info_msg "inotify setting already configured: $(grep -F "fs.inotify.max_user_watches" /etc/sysctl.conf)"
    else
        echo "fs.inotify.max_user_watches = 524288" | sudo tee -a /etc/sysctl.conf > /dev/null || \
            error_exit "Failed to update sysctl.conf"
    fi
    sudo sysctl -p > /dev/null || error_exit "Failed to apply sysctl settings"
}

# Update docker-compose configuration with ports
update_compose_config() {
    local destination="$1"
    local port="$2"
    local chat_port="$3"
    local compose_file="${destination}/docker-compose.yml"

    info_msg "Updating docker-compose configuration..."
    if [[ ! -f "$compose_file" ]]; then
        error_exit "docker-compose.yml not found at ${compose_file}"
    fi

    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS sed syntax
        sed -i '' "s/10018/${port}/g" "${compose_file}" || error_exit "Failed to update port in docker-compose.yml"
        sed -i '' "s/20018/${chat_port}/g" "${compose_file}" || error_exit "Failed to update chat port in docker-compose.yml"
    else
        # Linux sed syntax
        sed -i "s/10018/${port}/g" "${compose_file}" || error_exit "Failed to update port in docker-compose.yml"
        sed -i "s/20018/${chat_port}/g" "${compose_file}" || error_exit "Failed to update chat port in docker-compose.yml"
    fi
}

# Start Odoo containers
start_odoo() {
    local destination="$1"
    local compose_file="${destination}/docker-compose.yml"

    info_msg "Starting Odoo containers..."
    if command -v docker-compose &> /dev/null; then
        docker-compose -f "${compose_file}" up -d || error_exit "Failed to start containers with docker-compose"
    elif docker compose version &> /dev/null 2>&1; then
        docker compose -f "${compose_file}" up -d || error_exit "Failed to start containers with docker compose"
    else
        error_exit "Neither 'docker-compose' nor 'docker compose' command found. Please install Docker Compose."
    fi
}

# Main function
main() {
    validate_arguments "$@"

    local destination="$1"
    local port="$2"
    local chat_port="$3"

    setup_odoo_directory "${destination}"
    configure_system
    update_compose_config "${destination}" "${port}" "${chat_port}"
    set_permissions "${destination}"
    start_odoo "${destination}"

    info_msg "Odoo started successfully!"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "Web URL: http://localhost:${port}"
    echo "Master Password: minhng.info"
    echo "Live chat port: ${chat_port}"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# Run main function with all arguments
main "$@"