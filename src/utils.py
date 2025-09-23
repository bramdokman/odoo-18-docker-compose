"""Utility functions for Odoo Docker Compose setup."""
import os
import subprocess
import yaml
from pathlib import Path
from typing import Dict, List, Optional, Tuple


def validate_port(port: str) -> bool:
    """
    Validate if a port number is valid.

    Args:
        port: Port number as string

    Returns:
        True if port is valid, False otherwise
    """
    if not port or not port.isdigit():
        return False

    port_num = int(port)
    return 1 <= port_num <= 65535


def check_docker_installed() -> bool:
    """
    Check if Docker is installed and available.

    Returns:
        True if Docker is installed, False otherwise
    """
    try:
        result = subprocess.run(
            ['docker', '--version'],
            capture_output=True,
            text=True,
            check=False
        )
        return result.returncode == 0
    except FileNotFoundError:
        return False


def check_docker_compose_installed() -> Tuple[bool, str]:
    """
    Check if docker-compose is installed and which variant.

    Returns:
        Tuple of (is_installed, command_to_use)
    """
    # Try docker-compose first
    try:
        result = subprocess.run(
            ['docker-compose', '--version'],
            capture_output=True,
            text=True,
            check=False
        )
        if result.returncode == 0:
            return True, 'docker-compose'
    except FileNotFoundError:
        pass

    # Try docker compose
    try:
        result = subprocess.run(
            ['docker', 'compose', 'version'],
            capture_output=True,
            text=True,
            check=False
        )
        if result.returncode == 0:
            return True, 'docker compose'
    except FileNotFoundError:
        pass

    return False, ''


def validate_docker_compose_file(file_path: str) -> Tuple[bool, Optional[str]]:
    """
    Validate docker-compose.yml file.

    Args:
        file_path: Path to docker-compose.yml

    Returns:
        Tuple of (is_valid, error_message)
    """
    if not os.path.exists(file_path):
        return False, f"File not found: {file_path}"

    try:
        with open(file_path, 'r') as f:
            config = yaml.safe_load(f)

        # Basic validation
        if not isinstance(config, dict):
            return False, "Invalid YAML structure"

        if 'services' not in config:
            return False, "No services defined"

        if not isinstance(config['services'], dict):
            return False, "Services must be a dictionary"

        return True, None

    except yaml.YAMLError as e:
        return False, f"YAML parsing error: {e}"
    except Exception as e:
        return False, f"Error reading file: {e}"


def get_free_ports(start_port: int = 8000, count: int = 2) -> List[int]:
    """
    Find free ports on the system.

    Args:
        start_port: Port to start searching from
        count: Number of free ports to find

    Returns:
        List of free port numbers
    """
    import socket

    free_ports = []
    current_port = start_port

    while len(free_ports) < count and current_port < 65535:
        sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        result = sock.connect_ex(('localhost', current_port))
        sock.close()

        if result != 0:  # Port is free
            free_ports.append(current_port)

        current_port += 1

    return free_ports


def sanitize_path(path: str) -> Optional[str]:
    """
    Sanitize a file path to prevent security issues.

    Args:
        path: Path to sanitize

    Returns:
        Sanitized path or None if path is dangerous
    """
    if not path:
        return None

    # Check for dangerous patterns
    dangerous_patterns = ['..', '~', '|', ';', '&&', '`', '$', '\\n', '\\r']
    for pattern in dangerous_patterns:
        if pattern in path:
            return None

    # Convert to absolute path
    try:
        abs_path = os.path.abspath(path)

        # Ensure path doesn't escape to system directories
        if abs_path.startswith('/etc') or abs_path.startswith('/sys'):
            return None

        return abs_path
    except Exception:
        return None


def get_os_type() -> str:
    """
    Detect the operating system type.

    Returns:
        'macos', 'linux', or 'unknown'
    """
    import platform

    system = platform.system().lower()

    if system == 'darwin':
        return 'macos'
    elif system == 'linux':
        return 'linux'
    else:
        return 'unknown'


def create_directory_structure(base_path: str) -> bool:
    """
    Create the required directory structure for Odoo Docker setup.

    Args:
        base_path: Base directory path

    Returns:
        True if successful, False otherwise
    """
    try:
        base = Path(base_path)

        # Create required directories
        directories = [
            base / 'postgresql',
            base / 'addons',
            base / 'etc',
            base / 'logs'
        ]

        for directory in directories:
            directory.mkdir(parents=True, exist_ok=True)

        return True
    except Exception:
        return False


def check_system_requirements() -> Dict[str, bool]:
    """
    Check if system meets requirements.

    Returns:
        Dictionary with requirement checks
    """
    requirements = {}

    # Check Docker
    requirements['docker'] = check_docker_installed()

    # Check docker-compose
    compose_installed, _ = check_docker_compose_installed()
    requirements['docker_compose'] = compose_installed

    # Check disk space (at least 5GB)
    import shutil
    try:
        usage = shutil.disk_usage('/')
        requirements['disk_space'] = (usage.free / (1024**3)) >= 5
    except Exception:
        requirements['disk_space'] = False

    # Check memory (at least 2GB)
    try:
        import psutil
        memory = psutil.virtual_memory()
        requirements['memory'] = (memory.available / (1024**3)) >= 2
    except ImportError:
        # If psutil not available, assume requirement is met
        requirements['memory'] = True

    return requirements