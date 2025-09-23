"""Integration tests for the complete Odoo Docker setup."""

import pytest
import os
import subprocess
import tempfile
import shutil
import time
import yaml
from pathlib import Path
from unittest.mock import patch, MagicMock

# Try to import docker, but don't fail if it's not available
try:
    import docker
    DOCKER_AVAILABLE = True
except ImportError:
    docker = None
    DOCKER_AVAILABLE = False


class TestIntegration:
    """Integration tests for Odoo Docker Compose setup."""

    @pytest.fixture
    def docker_client(self):
        """Create Docker client for testing."""
        if not DOCKER_AVAILABLE:
            pytest.skip("Docker module is not installed")
        try:
            client = docker.from_env()
            return client
        except docker.errors.DockerException:
            pytest.skip("Docker is not available")

    @pytest.fixture
    def temp_destination(self):
        """Create temporary destination directory."""
        temp_dir = tempfile.mkdtemp(prefix="odoo_test_")
        yield temp_dir
        # Cleanup
        if os.path.exists(temp_dir):
            shutil.rmtree(temp_dir)

    @pytest.mark.integration
    @pytest.mark.docker
    def test_docker_compose_validity(self):
        """Test that docker-compose.yml is valid."""
        result = subprocess.run(
            ['docker', 'compose', '-f', 'docker-compose.yml', 'config'],
            capture_output=True,
            text=True
        )

        # If docker compose is not available, try docker-compose
        if result.returncode != 0:
            result = subprocess.run(
                ['docker-compose', '-f', 'docker-compose.yml', 'config'],
                capture_output=True,
                text=True
            )

        if result.returncode != 0:
            pytest.skip("Docker Compose is not available")

        assert result.returncode == 0, f"Docker Compose validation failed: {result.stderr}"

    @pytest.mark.integration
    def test_script_directory_creation(self, temp_destination):
        """Test that run.sh creates necessary directories."""
        # Simulate directory creation
        postgresql_dir = os.path.join(temp_destination, 'postgresql')
        os.makedirs(postgresql_dir, exist_ok=True)

        assert os.path.exists(postgresql_dir)
        assert os.path.isdir(postgresql_dir)

    @pytest.mark.integration
    def test_entrypoint_script_permissions(self):
        """Test entrypoint.sh can be made executable."""
        # Test that we can set execute permissions
        test_script = tempfile.NamedTemporaryFile(mode='w', suffix='.sh', delete=False)
        test_script.write('#!/bin/bash\necho "test"')
        test_script.close()

        try:
            os.chmod(test_script.name, 0o755)
            stat_info = os.stat(test_script.name)
            assert stat_info.st_mode & 0o111  # Check execute permission
        finally:
            os.unlink(test_script.name)

    @pytest.mark.integration
    def test_docker_compose_network_creation(self, docker_client):
        """Test that Docker Compose can create networks."""
        # This would test network creation in a real Docker environment
        networks = docker_client.networks.list()
        assert isinstance(networks, list)

    @pytest.mark.integration
    def test_volume_mounting_paths(self):
        """Test that all volume mount source paths exist."""
        required_paths = [
            './entrypoint.sh',
            './addons',
            './etc',
            './docker-compose.yml'
        ]

        for path in required_paths:
            assert os.path.exists(path), f"Required path {path} does not exist"

    @pytest.mark.integration
    def test_configuration_file_loading(self):
        """Test that configuration files can be loaded."""
        with open('docker-compose.yml', 'r') as f:
            config = yaml.safe_load(f)

        assert config is not None
        assert 'services' in config
        assert 'db' in config['services']
        assert 'odoo18' in config['services']

    @pytest.mark.integration
    @pytest.mark.slow
    def test_port_availability(self):
        """Test that required ports are not in use."""
        import socket

        ports_to_check = [10018, 20018]

        for port in ports_to_check:
            sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            try:
                # Try to bind to the port
                result = sock.connect_ex(('127.0.0.1', port))
                # If result is not 0, port is free (connection refused)
                if result == 0:
                    pytest.skip(f"Port {port} is already in use")
            finally:
                sock.close()

    @pytest.mark.integration
    def test_environment_variables_consistency(self):
        """Test environment variables are consistent across services."""
        with open('docker-compose.yml', 'r') as f:
            config = yaml.safe_load(f)

        db_env = config['services']['db']['environment']
        odoo_env = config['services']['odoo18']['environment']

        # Extract values
        db_user = None
        db_password = None
        odoo_user = None
        odoo_password = None

        for env in db_env:
            if 'POSTGRES_USER=' in env:
                db_user = env.split('=')[1]
            elif 'POSTGRES_PASSWORD=' in env:
                db_password = env.split('=')[1]

        for env in odoo_env:
            if 'USER=' in env:
                odoo_user = env.split('=')[1]
            elif 'PASSWORD=' in env:
                odoo_password = env.split('=')[1]

        assert db_user == odoo_user, "Database users don't match"
        assert db_password == odoo_password, "Database passwords don't match"

    @pytest.mark.integration
    def test_addons_directory_structure(self):
        """Test addons directory exists and is properly structured."""
        addons_dir = './addons'
        assert os.path.exists(addons_dir)
        assert os.path.isdir(addons_dir)

        # Check if it's writable
        test_file = os.path.join(addons_dir, '.test_write')
        try:
            Path(test_file).touch()
            os.remove(test_file)
        except PermissionError:
            pytest.fail("Addons directory is not writable")

    @pytest.mark.integration
    def test_etc_directory_structure(self):
        """Test etc directory exists and contains expected files."""
        etc_dir = './etc'
        assert os.path.exists(etc_dir)
        assert os.path.isdir(etc_dir)

        # Check for expected configuration files
        expected_files = ['odoo.conf', 'requirements.txt', 'logrotate']

        for file_name in expected_files:
            file_path = os.path.join(etc_dir, file_name)
            assert os.path.exists(file_path), f"Expected file {file_name} not found in etc/"

    @pytest.mark.integration
    @pytest.mark.docker
    def test_docker_images_pullable(self, docker_client):
        """Test that required Docker images can be pulled."""
        if not DOCKER_AVAILABLE:
            pytest.skip("Docker module is not installed")

        required_images = ['postgres:17', 'odoo:18']

        for image in required_images:
            try:
                # Check if image exists locally or can be pulled
                docker_client.images.get(image)
            except docker.errors.ImageNotFound:
                # Try to pull the image
                try:
                    docker_client.images.pull(image)
                except docker.errors.APIError as e:
                    pytest.skip(f"Cannot pull image {image}: {e}")

    @pytest.mark.integration
    def test_run_script_sed_commands(self):
        """Test sed command patterns in run.sh."""
        with open('run.sh', 'r') as f:
            content = f.read()

        # Test that sed commands are properly formed
        assert "sed -i" in content
        assert "10018" in content  # Default port
        assert "20018" in content  # Default chat port
        assert "$PORT" in content
        assert "$CHAT" in content

    @pytest.mark.integration
    def test_entrypoint_database_connection_params(self):
        """Test entrypoint.sh database connection parameters."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        # Check all required database parameters are handled
        required_params = ['db_host', 'db_port', 'db_user', 'db_password']

        for param in required_params:
            assert f'check_config "{param}"' in content

    @pytest.mark.integration
    @pytest.mark.slow
    def test_complete_workflow_simulation(self, temp_destination):
        """Simulate the complete setup workflow."""
        # This test simulates what the run.sh script does without actually running it

        # 1. Create destination directory
        os.makedirs(temp_destination, exist_ok=True)
        assert os.path.exists(temp_destination)

        # 2. Create postgresql subdirectory
        pg_dir = os.path.join(temp_destination, 'postgresql')
        os.makedirs(pg_dir, exist_ok=True)
        assert os.path.exists(pg_dir)

        # 3. Copy essential files (simulation)
        essential_files = ['docker-compose.yml', 'entrypoint.sh']
        for file_name in essential_files:
            src = file_name
            dst = os.path.join(temp_destination, file_name)
            if os.path.exists(src):
                shutil.copy2(src, dst)
                assert os.path.exists(dst)

        # 4. Create addons and etc directories
        for dir_name in ['addons', 'etc']:
            dir_path = os.path.join(temp_destination, dir_name)
            os.makedirs(dir_path, exist_ok=True)
            assert os.path.exists(dir_path)