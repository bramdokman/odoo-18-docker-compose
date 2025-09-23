"""Unit tests for docker-compose.yml configuration."""
import pytest
import yaml
from pathlib import Path

class TestDockerCompose:
    """Test cases for docker-compose.yml configuration."""

    @pytest.fixture
    def compose_file(self, project_root):
        """Load docker-compose.yml file."""
        compose_path = project_root / 'docker-compose.yml'
        with open(compose_path, 'r') as f:
            return yaml.safe_load(f)

    @pytest.mark.unit
    def test_compose_file_exists(self, project_root):
        """Test that docker-compose.yml exists."""
        compose_path = project_root / 'docker-compose.yml'
        assert compose_path.exists()
        assert compose_path.is_file()

    @pytest.mark.unit
    def test_compose_version(self, compose_file):
        """Test docker-compose version."""
        assert 'version' in compose_file
        assert compose_file['version'] == '2'

    @pytest.mark.unit
    def test_services_defined(self, compose_file):
        """Test that required services are defined."""
        assert 'services' in compose_file
        assert 'db' in compose_file['services']
        assert 'odoo18' in compose_file['services']

    @pytest.mark.unit
    def test_db_service_configuration(self, compose_file):
        """Test database service configuration."""
        db_service = compose_file['services']['db']

        # Test image
        assert 'image' in db_service
        assert db_service['image'] == 'postgres:17'

        # Test user
        assert 'user' in db_service
        assert db_service['user'] == 'root'

        # Test environment variables
        assert 'environment' in db_service
        env_vars = db_service['environment']
        assert 'POSTGRES_USER=odoo' in env_vars
        assert 'POSTGRES_PASSWORD=odoo18@2024' in env_vars
        assert 'POSTGRES_DB=postgres' in env_vars

        # Test restart policy
        assert 'restart' in db_service
        assert db_service['restart'] == 'always'

        # Test volumes
        assert 'volumes' in db_service
        assert './postgresql:/var/lib/postgresql/data' in db_service['volumes']

    @pytest.mark.unit
    def test_odoo_service_configuration(self, compose_file):
        """Test Odoo service configuration."""
        odoo_service = compose_file['services']['odoo18']

        # Test image
        assert 'image' in odoo_service
        assert odoo_service['image'] == 'odoo:18'

        # Test user
        assert 'user' in odoo_service
        assert odoo_service['user'] == 'root'

        # Test dependencies
        assert 'depends_on' in odoo_service
        assert 'db' in odoo_service['depends_on']

        # Test ports
        assert 'ports' in odoo_service
        ports = odoo_service['ports']
        assert '10018:8069' in ports
        assert '20018:8072' in ports

        # Test tty
        assert 'tty' in odoo_service
        assert odoo_service['tty'] is True

        # Test command
        assert 'command' in odoo_service
        assert odoo_service['command'] == '--'

        # Test restart policy
        assert 'restart' in odoo_service
        assert odoo_service['restart'] == 'always'

    @pytest.mark.unit
    def test_odoo_environment_variables(self, compose_file):
        """Test Odoo environment variables."""
        odoo_service = compose_file['services']['odoo18']
        assert 'environment' in odoo_service

        env_vars = odoo_service['environment']
        expected_vars = {
            'HOST=db',
            'USER=odoo',
            'PASSWORD=odoo18@2024',
            'PIP_BREAK_SYSTEM_PACKAGES=1'
        }

        for expected in expected_vars:
            assert expected in env_vars

    @pytest.mark.unit
    def test_odoo_volumes(self, compose_file):
        """Test Odoo volume mounts."""
        odoo_service = compose_file['services']['odoo18']
        assert 'volumes' in odoo_service

        volumes = odoo_service['volumes']
        expected_volumes = [
            './entrypoint.sh:/entrypoint.sh',
            './addons:/mnt/extra-addons',
            './etc:/etc/odoo'
        ]

        for expected in expected_volumes:
            assert expected in volumes

    @pytest.mark.unit
    def test_port_mapping_format(self, compose_file):
        """Test port mapping format and values."""
        odoo_service = compose_file['services']['odoo18']
        ports = odoo_service['ports']

        for port_mapping in ports:
            # Check format host:container
            assert ':' in port_mapping
            host_port, container_port = port_mapping.split(':')

            # Check port numbers are valid
            assert host_port.isdigit()
            assert container_port.isdigit()
            assert 1 <= int(host_port) <= 65535
            assert 1 <= int(container_port) <= 65535

    @pytest.mark.unit
    def test_service_dependencies(self, compose_file):
        """Test service dependency chain."""
        # odoo18 should depend on db
        odoo_service = compose_file['services']['odoo18']
        assert 'depends_on' in odoo_service
        assert 'db' in odoo_service['depends_on']

        # db should not have dependencies
        db_service = compose_file['services']['db']
        assert 'depends_on' not in db_service or not db_service.get('depends_on')

    @pytest.mark.unit
    def test_restart_policies(self, compose_file):
        """Test restart policies for all services."""
        for service_name, service_config in compose_file['services'].items():
            assert 'restart' in service_config
            assert service_config['restart'] in ['always', 'unless-stopped', 'on-failure', 'no']

    @pytest.mark.unit
    def test_volume_persistence(self, compose_file):
        """Test that persistent volumes are configured."""
        db_service = compose_file['services']['db']
        assert 'volumes' in db_service

        # Check PostgreSQL data persistence
        volumes = db_service['volumes']
        postgres_volume_found = False
        for volume in volumes:
            if '/var/lib/postgresql/data' in volume:
                postgres_volume_found = True
                break
        assert postgres_volume_found

    @pytest.mark.unit
    def test_security_configurations(self, compose_file):
        """Test security-related configurations."""
        # Check that passwords are set (even though hardcoded for this test env)
        db_service = compose_file['services']['db']
        env_vars = db_service['environment']

        password_set = False
        for var in env_vars:
            if 'POSTGRES_PASSWORD=' in var:
                password_set = True
                # Ensure password is not empty
                password = var.split('=')[1]
                assert len(password) > 0
                break
        assert password_set

        # Check Odoo password configuration
        odoo_service = compose_file['services']['odoo18']
        odoo_env = odoo_service['environment']
        password_set = False
        for var in odoo_env:
            if 'PASSWORD=' in var:
                password_set = True
                password = var.split('=')[1]
                assert len(password) > 0
                break
        assert password_set

    @pytest.mark.unit
    def test_network_configuration(self, compose_file):
        """Test network configuration between services."""
        # Services should be able to communicate
        odoo_service = compose_file['services']['odoo18']
        odoo_env = odoo_service['environment']

        # Check that Odoo connects to db service
        host_configured = False
        for var in odoo_env:
            if 'HOST=db' in var:
                host_configured = True
                break
        assert host_configured

    @pytest.mark.unit
    def test_compose_file_validity(self, compose_file):
        """Test that compose file has valid YAML structure."""
        # Basic structural checks
        assert isinstance(compose_file, dict)
        assert isinstance(compose_file.get('services'), dict)

        # Each service should be a dictionary
        for service_name, service_config in compose_file['services'].items():
            assert isinstance(service_config, dict)
            assert 'image' in service_config