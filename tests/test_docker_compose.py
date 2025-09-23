"""Unit tests for docker-compose.yml configuration."""

import pytest
import yaml
import os


class TestDockerCompose:
    """Test suite for docker-compose.yml configuration."""

    @pytest.fixture
    def docker_compose_config(self):
        """Load docker-compose.yml configuration."""
        with open('docker-compose.yml', 'r') as f:
            return yaml.safe_load(f)

    @pytest.mark.unit
    def test_file_exists(self):
        """Test that docker-compose.yml exists."""
        assert os.path.exists('docker-compose.yml')
        assert os.path.isfile('docker-compose.yml')

    @pytest.mark.unit
    def test_yaml_valid(self, docker_compose_config):
        """Test that YAML is valid and can be parsed."""
        assert docker_compose_config is not None
        assert isinstance(docker_compose_config, dict)

    @pytest.mark.unit
    def test_version_specified(self, docker_compose_config):
        """Test that docker-compose version is specified."""
        assert 'version' in docker_compose_config
        assert docker_compose_config['version'] == '2'

    @pytest.mark.unit
    def test_services_defined(self, docker_compose_config):
        """Test that services are defined."""
        assert 'services' in docker_compose_config
        assert isinstance(docker_compose_config['services'], dict)

    @pytest.mark.unit
    def test_db_service_configuration(self, docker_compose_config):
        """Test database service configuration."""
        services = docker_compose_config['services']
        assert 'db' in services

        db_config = services['db']
        assert db_config['image'] == 'postgres:17'
        assert db_config['user'] == 'root'
        assert db_config['restart'] == 'always'

    @pytest.mark.unit
    def test_db_environment_variables(self, docker_compose_config):
        """Test database environment variables."""
        db_env = docker_compose_config['services']['db']['environment']

        assert 'POSTGRES_USER=odoo' in db_env
        assert 'POSTGRES_PASSWORD=odoo18@2024' in db_env
        assert 'POSTGRES_DB=postgres' in db_env

    @pytest.mark.unit
    def test_db_volumes(self, docker_compose_config):
        """Test database volume configuration."""
        db_volumes = docker_compose_config['services']['db']['volumes']

        assert './postgresql:/var/lib/postgresql/data' in db_volumes

    @pytest.mark.unit
    def test_odoo_service_configuration(self, docker_compose_config):
        """Test Odoo service configuration."""
        services = docker_compose_config['services']
        assert 'odoo18' in services

        odoo_config = services['odoo18']
        assert odoo_config['image'] == 'odoo:18'
        assert odoo_config['user'] == 'root'
        assert odoo_config['restart'] == 'always'
        assert odoo_config['tty'] is True
        assert odoo_config['command'] == '--'

    @pytest.mark.unit
    def test_odoo_depends_on(self, docker_compose_config):
        """Test Odoo service dependencies."""
        odoo_config = docker_compose_config['services']['odoo18']
        assert 'depends_on' in odoo_config
        assert 'db' in odoo_config['depends_on']

    @pytest.mark.unit
    def test_odoo_ports(self, docker_compose_config):
        """Test Odoo port mapping."""
        odoo_ports = docker_compose_config['services']['odoo18']['ports']

        assert '10018:8069' in odoo_ports  # Main Odoo port
        assert '20018:8072' in odoo_ports  # Live chat port

    @pytest.mark.unit
    def test_odoo_environment_variables(self, docker_compose_config):
        """Test Odoo environment variables."""
        odoo_env = docker_compose_config['services']['odoo18']['environment']

        assert 'HOST=db' in odoo_env
        assert 'USER=odoo' in odoo_env
        assert 'PASSWORD=odoo18@2024' in odoo_env
        assert 'PIP_BREAK_SYSTEM_PACKAGES=1' in odoo_env

    @pytest.mark.unit
    def test_odoo_volumes(self, docker_compose_config):
        """Test Odoo volume configuration."""
        odoo_volumes = docker_compose_config['services']['odoo18']['volumes']

        assert './entrypoint.sh:/entrypoint.sh' in odoo_volumes
        assert './addons:/mnt/extra-addons' in odoo_volumes
        assert './etc:/etc/odoo' in odoo_volumes

    @pytest.mark.unit
    def test_service_restart_policies(self, docker_compose_config):
        """Test that all services have restart policies."""
        services = docker_compose_config['services']

        for service_name, service_config in services.items():
            assert 'restart' in service_config
            assert service_config['restart'] == 'always'

    @pytest.mark.edge
    def test_postgres_version_compatibility(self, docker_compose_config):
        """Test PostgreSQL version is compatible with Odoo 18."""
        db_image = docker_compose_config['services']['db']['image']
        assert 'postgres:17' in db_image
        # Odoo 18 should be compatible with PostgreSQL 17

    @pytest.mark.edge
    def test_port_conflicts(self, docker_compose_config):
        """Test for potential port conflicts."""
        odoo_ports = docker_compose_config['services']['odoo18']['ports']

        # Extract host ports
        host_ports = []
        for port_mapping in odoo_ports:
            host_port = port_mapping.split(':')[0]
            host_ports.append(host_port)

        # Check for duplicates
        assert len(host_ports) == len(set(host_ports)), "Duplicate host ports detected"

    @pytest.mark.edge
    def test_volume_permissions(self, docker_compose_config):
        """Test volume mount paths and permissions."""
        # Both services run as root user
        assert docker_compose_config['services']['db']['user'] == 'root'
        assert docker_compose_config['services']['odoo18']['user'] == 'root'

        # This could be a security concern in production

    @pytest.mark.edge
    def test_password_complexity(self, docker_compose_config):
        """Test password meets complexity requirements."""
        db_env = docker_compose_config['services']['db']['environment']
        odoo_env = docker_compose_config['services']['odoo18']['environment']

        # Extract passwords
        db_password = None
        odoo_password = None

        for env_var in db_env:
            if 'POSTGRES_PASSWORD=' in env_var:
                db_password = env_var.split('=')[1]

        for env_var in odoo_env:
            if 'PASSWORD=' in env_var:
                odoo_password = env_var.split('=')[1]

        # Check passwords match
        assert db_password == odoo_password

        # Check password complexity
        assert len(db_password) >= 8
        assert any(c.isdigit() for c in db_password)
        assert any(c in '@#$%^&*()' for c in db_password)