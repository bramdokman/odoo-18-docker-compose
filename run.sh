#!/bin/bash
#
# Odoo 18 Docker Compose Setup Script
# Purpose: Clone, configure, and run Odoo 18 with Docker Compose
# Usage: ./run.sh <destination> <port> <chat-port>
#

set -euo pipefail  # Exit on error, undefined variables, and pipe failures

# Constants
readonly SCRIPT_NAME=$(basename "$0")
readonly ODOO_REPO="https://github.com/minhng92/odoo-18-docker-compose"
readonly DEFAULT_PORT=10018
readonly DEFAULT_CHAT_PORT=20018
readonly INOTIFY_WATCHES=524288

# Color codes for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly NC='\033[0m' # No Color

# Functions
print_error() {
    echo -e "${RED}[ERROR]${NC} $1" >&2
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_info() {
    echo -e "${YELLOW}[INFO]${NC} $1"
}

usage() {
    cat << EOF
Usage: $SCRIPT_NAME <destination> <port> <chat-port>

Arguments:
    destination    Directory to install Odoo
    port          Web interface port (default: $DEFAULT_PORT)
    chat-port     Live chat port (default: $DEFAULT_CHAT_PORT)

Example:
    $SCRIPT_NAME /opt/odoo 8069 8072
EOF
    exit 1
}

validate_port() {
    local port=$1
    if ! [[ "$port" =~ ^[0-9]+$ ]] || [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
        print_error "Invalid port number: $port (must be 1-65535)"
        return 1
    fi
    return 0
}

check_dependencies() {
    local deps=("git" "docker")
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            print_error "$dep is not installed. Please install it first."
            exit 1
        fi
    done
}

detect_docker_compose() {
    if command -v docker-compose &> /dev/null; then
        echo "docker-compose"
    elif docker compose version &> /dev/null; then
        echo "docker compose"
    else
        print_error "Docker Compose is not installed"
        exit 1
    fi
}

clone_repository() {
    local destination=$1
    print_info "Cloning Odoo repository to $destination..."

    if [ -d "$destination" ]; then
        print_error "Destination directory already exists: $destination"
        read -p "Do you want to remove it and continue? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
        rm -rf "$destination"
    fi

    git clone --depth=1 "$ODOO_REPO" "$destination" || {
        print_error "Failed to clone repository"
        exit 1
    }
    rm -rf "$destination/.git"
}

setup_directories() {
    local destination=$1
    print_info "Setting up directories..."

    # Create PostgreSQL directory
    mkdir -p "$destination/postgresql"

    # Set ownership and permissions
    if [ "$EUID" -eq 0 ]; then
        chown -R "$SUDO_USER:$SUDO_USER" "$destination" 2>/dev/null || chown -R "$USER:$USER" "$destination"
    else
        # Try to set ownership without sudo if possible
        chown -R "$USER:$USER" "$destination" 2>/dev/null || {
            print_info "Cannot change ownership without sudo privileges"
        }
    fi

    # Set secure permissions
    chmod -R 700 "$destination"
}

configure_system() {
    # Skip on macOS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        print_info "Running on macOS. Skipping inotify configuration."
        return
    fi

    print_info "Configuring system settings..."

    # Check and update inotify watches
    local sysctl_conf="/etc/sysctl.conf"
    if [ -w "$sysctl_conf" ] || [ "$EUID" -eq 0 ]; then
        if ! grep -qF "fs.inotify.max_user_watches" "$sysctl_conf"; then
            echo "fs.inotify.max_user_watches = $INOTIFY_WATCHES" | tee -a "$sysctl_conf" > /dev/null
            sysctl -p > /dev/null 2>&1 || print_info "Could not reload sysctl settings"
        else
            print_info "inotify watches already configured"
        fi
    else
        print_info "Skipping sysctl configuration (requires root privileges)"
    fi
}

update_docker_compose() {
    local destination=$1
    local port=$2
    local chat_port=$3
    local compose_file="$destination/docker-compose.yml"

    print_info "Updating Docker Compose configuration..."

    if [ ! -f "$compose_file" ]; then
        print_error "docker-compose.yml not found at $compose_file"
        exit 1
    fi

    # Backup original file
    cp "$compose_file" "$compose_file.bak"

    # Update ports based on OS
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS sed syntax
        sed -i '' "s/${DEFAULT_PORT}/${port}/g" "$compose_file"
        sed -i '' "s/${DEFAULT_CHAT_PORT}/${chat_port}/g" "$compose_file"
    else
        # Linux sed syntax
        sed -i "s/${DEFAULT_PORT}/${port}/g" "$compose_file"
        sed -i "s/${DEFAULT_CHAT_PORT}/${chat_port}/g" "$compose_file"
    fi
}

set_permissions() {
    local destination=$1
    print_info "Setting file permissions..."

    # Set file and directory permissions
    find "$destination" -type f -exec chmod 644 {} \;
    find "$destination" -type d -exec chmod 755 {} \;

    # Make entrypoint executable
    chmod +x "$destination/entrypoint.sh"
}

start_odoo() {
    local destination=$1
    local docker_compose_cmd=$2
    local compose_file="$destination/docker-compose.yml"

    print_info "Starting Odoo containers..."

    # shellcheck disable=SC2086
    $docker_compose_cmd -f "$compose_file" up -d || {
        print_error "Failed to start Odoo containers"
        exit 1
    }
}

# Main execution
main() {
    # Parse arguments
    local destination=${1:-}
    local port=${2:-$DEFAULT_PORT}
    local chat_port=${3:-$DEFAULT_CHAT_PORT}

    # Validate arguments
    if [ -z "$destination" ]; then
        print_error "Destination directory is required"
        usage
    fi

    # Validate ports
    validate_port "$port" || exit 1
    validate_port "$chat_port" || exit 1

    # Check if ports are the same
    if [ "$port" -eq "$chat_port" ]; then
        print_error "Web port and chat port cannot be the same"
        exit 1
    fi

    # Check dependencies
    check_dependencies

    # Detect Docker Compose command
    local docker_compose_cmd
    docker_compose_cmd=$(detect_docker_compose)

    # Execute setup steps
    clone_repository "$destination"
    setup_directories "$destination"
    configure_system
    update_docker_compose "$destination" "$port" "$chat_port"
    set_permissions "$destination"
    start_odoo "$destination" "$docker_compose_cmd"

    # Print success message
    print_success "Odoo installation completed!"
    echo
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "  Odoo Web Interface: http://localhost:$port"
    echo "  Live Chat Port:     $chat_port"
    echo "  Master Password:    minhng.info"
    echo "  Installation Path:  $destination"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo
    print_info "To stop Odoo: $docker_compose_cmd -f $destination/docker-compose.yml down"
}

# Run main function
main "$@"