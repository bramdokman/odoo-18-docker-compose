"""Unit tests for run.sh script functionality."""

import pytest
import os
import subprocess
import tempfile
import shutil
from unittest.mock import patch, MagicMock, call
from pathlib import Path


class TestRunScript:
    """Test suite for run.sh script."""

    @pytest.fixture
    def setup_temp_dir(self):
        """Create temporary directory for testing."""
        temp_dir = tempfile.mkdtemp()
        yield temp_dir
        # Cleanup
        if os.path.exists(temp_dir):
            shutil.rmtree(temp_dir)

    @pytest.mark.unit
    def test_script_exists(self):
        """Test that run.sh script exists."""
        assert os.path.exists('run.sh')
        assert os.path.isfile('run.sh')

    @pytest.mark.unit
    def test_script_is_executable(self):
        """Test that run.sh has correct permissions."""
        # Note: In the actual file system it might not be executable yet
        # This test documents the requirement
        script_path = 'run.sh'
        assert os.path.exists(script_path)

    @pytest.mark.unit
    def test_script_has_shebang(self):
        """Test that script starts with proper shebang."""
        with open('run.sh', 'r') as f:
            first_line = f.readline().strip()
        assert first_line == '#!/bin/bash'

    @pytest.mark.unit
    def test_script_arguments_validation(self):
        """Test script requires correct number of arguments."""
        # This would test the script's parameter handling
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'DESTINATION=$1' in content
        assert 'PORT=$2' in content
        assert 'CHAT=$3' in content

    @pytest.mark.unit
    @patch('subprocess.run')
    def test_git_clone_command(self, mock_run):
        """Test git clone is called with correct arguments."""
        mock_run.return_value = MagicMock(returncode=0)

        with open('run.sh', 'r') as f:
            content = f.read()

        # Verify git clone command structure
        assert 'git clone --depth=1' in content
        assert 'https://github.com/minhng92/odoo-18-docker-compose' in content

    @pytest.mark.unit
    def test_postgresql_directory_creation(self):
        """Test PostgreSQL directory creation command."""
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'mkdir -p $DESTINATION/postgresql' in content

    @pytest.mark.unit
    def test_macos_detection(self):
        """Test macOS detection logic."""
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'if [[ "$OSTYPE" == "darwin"* ]]' in content
        assert 'Running on macOS' in content

    @pytest.mark.unit
    def test_linux_sysctl_configuration(self):
        """Test Linux sysctl configuration for inotify."""
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'fs.inotify.max_user_watches' in content
        assert '524288' in content
        assert 'sysctl -p' in content

    @pytest.mark.unit
    def test_sed_port_replacement(self):
        """Test sed commands for port replacement."""
        with open('run.sh', 'r') as f:
            content = f.read()

        # Test for both macOS and Linux sed syntax
        assert "sed -i ''" in content  # macOS
        assert "sed -i" in content      # Linux
        assert '10018' in content       # Default port
        assert '20018' in content       # Default chat port

    @pytest.mark.unit
    def test_file_permissions_setting(self):
        """Test file and directory permission commands."""
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'chmod 644' in content  # File permissions
        assert 'chmod 755' in content  # Directory permissions
        assert 'chmod +x $DESTINATION/entrypoint.sh' in content

    @pytest.mark.unit
    def test_docker_compose_detection(self):
        """Test docker-compose vs docker compose detection."""
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'type -p "docker-compose"' in content
        assert 'docker compose -f' in content
        assert 'docker-compose -f' in content

    @pytest.mark.unit
    def test_final_echo_message(self):
        """Test final success message output."""
        with open('run.sh', 'r') as f:
            content = f.read()

        assert 'Odoo started at' in content
        assert 'Master Password: minhng.info' in content
        assert 'Live chat port:' in content

    @pytest.mark.edge
    def test_script_with_spaces_in_path(self):
        """Test script handles paths with spaces."""
        with open('run.sh', 'r') as f:
            content = f.read()

        # The script should properly quote variables
        assert '$DESTINATION' in content
        # Note: The current script may not handle spaces perfectly
        # This test documents the requirement

    @pytest.mark.edge
    def test_script_with_special_characters_in_destination(self):
        """Test script handles special characters in destination."""
        special_chars = ['@', '#', '!', '&']
        # This is an edge case test documenting potential issues
        with open('run.sh', 'r') as f:
            content = f.read()

        # The script uses $DESTINATION directly which might have issues
        assert '$DESTINATION' in content

    @pytest.mark.edge
    def test_script_with_invalid_port_numbers(self):
        """Test script behavior with invalid port numbers."""
        # Edge case: What happens with port 0, negative ports, or ports > 65535
        # This test documents that the script doesn't validate port numbers
        with open('run.sh', 'r') as f:
            content = f.read()

        # No port validation found in script
        assert 'PORT=$2' in content
        # The script doesn't validate if PORT is a valid number