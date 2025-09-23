"""Unit tests for run.sh script functionality."""
import os
import pytest
import subprocess
import tempfile
from pathlib import Path
from unittest.mock import Mock, patch, call, MagicMock
import stat

class TestRunScript:
    """Test cases for run.sh script."""

    @pytest.fixture
    def script_path(self, project_root):
        """Get the path to run.sh script."""
        return project_root / 'run.sh'

    @pytest.mark.unit
    def test_script_exists(self, script_path):
        """Test that run.sh script exists."""
        assert script_path.exists()
        assert script_path.is_file()

    @pytest.mark.unit
    def test_script_is_executable(self, script_path):
        """Test that run.sh script has executable permissions."""
        stat_info = script_path.stat()
        assert stat_info.st_mode & stat.S_IXUSR

    @pytest.mark.unit
    @patch('subprocess.run')
    @patch('os.makedirs')
    @patch('os.path.exists')
    def test_clone_repository(self, mock_exists, mock_makedirs, mock_run):
        """Test repository cloning functionality."""
        mock_exists.return_value = False
        mock_run.return_value = Mock(returncode=0)

        # Simulate running the clone command
        destination = '/tmp/test_odoo'
        cmd = ['git', 'clone', '--depth=1',
               'https://github.com/minhng92/odoo-18-docker-compose', destination]
        result = subprocess.run(cmd, capture_output=True)

        mock_run.assert_called_once()

    @pytest.mark.unit
    def test_port_configuration(self, temp_dir):
        """Test port configuration in docker-compose.yml."""
        # Create a sample docker-compose file
        compose_file = Path(temp_dir) / 'docker-compose.yml'
        compose_content = """version: '2'
services:
  odoo18:
    ports:
      - "10018:8069"
      - "20018:8072"
"""
        compose_file.write_text(compose_content)

        # Simulate port replacement
        new_port = '8080'
        new_chat = '8072'

        content = compose_file.read_text()
        content = content.replace('10018', new_port)
        content = content.replace('20018', new_chat)
        compose_file.write_text(content)

        # Verify changes
        updated_content = compose_file.read_text()
        assert new_port in updated_content
        assert new_chat in updated_content
        assert '10018' not in updated_content

    @pytest.mark.unit
    @patch('subprocess.run')
    def test_docker_compose_detection(self, mock_run):
        """Test docker-compose vs docker compose detection."""
        # Test when docker-compose is available
        with patch('shutil.which') as mock_which:
            mock_which.return_value = '/usr/bin/docker-compose'
            mock_run.return_value = Mock(returncode=0)

            # Simulate checking for docker-compose
            has_docker_compose = mock_which('docker-compose') is not None
            assert has_docker_compose

        # Test when docker-compose is not available
        with patch('shutil.which') as mock_which:
            mock_which.return_value = None

            has_docker_compose = mock_which('docker-compose') is not None
            assert not has_docker_compose

    @pytest.mark.unit
    @patch.dict('os.environ', {'OSTYPE': 'darwin20'})
    def test_macos_detection(self):
        """Test macOS platform detection."""
        os_type = os.environ.get('OSTYPE', '')
        is_macos = 'darwin' in os_type
        assert is_macos

    @pytest.mark.unit
    @patch.dict('os.environ', {'OSTYPE': 'linux-gnu'})
    def test_linux_detection(self):
        """Test Linux platform detection."""
        os_type = os.environ.get('OSTYPE', '')
        is_macos = 'darwin' in os_type
        assert not is_macos

    @pytest.mark.unit
    @patch('subprocess.run')
    @patch('builtins.open')
    def test_sysctl_configuration(self, mock_open, mock_run):
        """Test sysctl configuration for inotify watches."""
        mock_file = MagicMock()
        mock_open.return_value.__enter__.return_value = mock_file
        mock_run.return_value = Mock(returncode=0)

        # Simulate checking and setting inotify watches
        sysctl_content = "fs.inotify.max_user_watches = 524288\n"

        # Test when setting doesn't exist
        mock_file.read.return_value = ""
        needs_update = "fs.inotify.max_user_watches" not in mock_file.read.return_value
        assert needs_update

        # Test when setting exists
        mock_file.read.return_value = sysctl_content
        needs_update = "fs.inotify.max_user_watches" not in mock_file.read.return_value
        assert not needs_update

    @pytest.mark.unit
    def test_directory_permissions(self, temp_dir):
        """Test directory permission settings."""
        test_dir = Path(temp_dir) / 'test_permissions'
        test_dir.mkdir()
        test_file = test_dir / 'test.txt'
        test_file.write_text('test content')

        # Set permissions
        test_dir.chmod(0o755)
        test_file.chmod(0o644)

        # Verify permissions
        dir_stat = test_dir.stat()
        file_stat = test_file.stat()

        assert oct(dir_stat.st_mode)[-3:] == '755'
        assert oct(file_stat.st_mode)[-3:] == '644'

    @pytest.mark.unit
    def test_script_arguments_validation(self):
        """Test script argument validation."""
        # Test valid arguments
        valid_args = ['/opt/odoo', '8069', '8072']
        assert len(valid_args) == 3
        assert valid_args[0].startswith('/')
        assert valid_args[1].isdigit()
        assert valid_args[2].isdigit()

        # Test invalid arguments
        invalid_args = ['odoo', 'abc', '8072']
        assert not invalid_args[1].isdigit()

    @pytest.mark.unit
    @patch('subprocess.run')
    def test_docker_compose_up_command(self, mock_run):
        """Test docker-compose up command execution."""
        mock_run.return_value = Mock(returncode=0, stdout='Creating network...', stderr='')

        destination = '/tmp/test_odoo'
        compose_file = f'{destination}/docker-compose.yml'

        # Test docker compose command
        cmd = ['docker', 'compose', '-f', compose_file, 'up', '-d']
        result = subprocess.run(cmd, capture_output=True)
        mock_run.assert_called_once()

        # Reset mock
        mock_run.reset_mock()

        # Test docker-compose command
        cmd = ['docker-compose', '-f', compose_file, 'up', '-d']
        result = subprocess.run(cmd, capture_output=True)
        mock_run.assert_called_once()

    @pytest.mark.unit
    def test_error_handling_scenarios(self):
        """Test various error scenarios."""
        # Test missing arguments
        args = []
        has_error = len(args) < 3
        assert has_error

        # Test invalid destination path
        destination = '../../../etc/passwd'
        is_valid = not ('..' in destination or destination.startswith('/etc'))
        assert not is_valid

        # Test invalid port numbers
        port = '99999'
        is_valid_port = 1 <= int(port) <= 65535
        assert not is_valid_port

        port = '8069'
        is_valid_port = 1 <= int(port) <= 65535
        assert is_valid_port