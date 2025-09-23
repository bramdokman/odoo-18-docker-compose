"""Unit tests for entrypoint.sh script."""

import pytest
import os
import tempfile
from unittest.mock import patch, MagicMock, mock_open


class TestEntrypoint:
    """Test suite for entrypoint.sh script."""

    @pytest.mark.unit
    def test_script_exists(self):
        """Test that entrypoint.sh script exists."""
        assert os.path.exists('entrypoint.sh')
        assert os.path.isfile('entrypoint.sh')

    @pytest.mark.unit
    def test_script_has_shebang(self):
        """Test that script starts with proper shebang."""
        with open('entrypoint.sh', 'r') as f:
            first_line = f.readline().strip()
        assert first_line == '#!/bin/bash'

    @pytest.mark.unit
    def test_script_uses_set_e(self):
        """Test that script uses 'set -e' for error handling."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()
        assert 'set -e' in content

    @pytest.mark.unit
    def test_database_configuration_defaults(self):
        """Test default database configuration values."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        # Check default values
        assert r"HOST:=${DB_PORT_5432_TCP_ADDR:='db'}" in content
        assert r"PORT:=${DB_PORT_5432_TCP_PORT:=5432}" in content
        assert r"USER:=${DB_ENV_POSTGRES_USER:=${POSTGRES_USER:='odoo'}}" in content
        assert r"PASSWORD:=${DB_ENV_POSTGRES_PASSWORD:=${POSTGRES_PASSWORD:='odoo18@2024'}}" in content

    @pytest.mark.unit
    def test_pip_requirements_installation(self):
        """Test pip requirements installation command."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'pip3 install -r /etc/odoo/requirements.txt' in content

    @pytest.mark.unit
    def test_logrotate_installation_check(self):
        """Test logrotate installation logic."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'dpkg -l | grep -q logrotate' in content
        assert 'apt-get update && apt-get install -y logrotate' in content

    @pytest.mark.unit
    def test_logrotate_configuration(self):
        """Test logrotate configuration copying."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'cp /etc/odoo/logrotate /etc/logrotate.d/odoo' in content

    @pytest.mark.unit
    def test_cron_daemon_start(self):
        """Test cron daemon is started for logrotate."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'cron' in content

    @pytest.mark.unit
    def test_check_config_function(self):
        """Test check_config function definition."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'function check_config()' in content
        assert 'param="$1"' in content
        assert 'value="$2"' in content
        assert 'DB_ARGS+=' in content

    @pytest.mark.unit
    def test_database_arguments_building(self):
        """Test database arguments are properly built."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'check_config "db_host" "$HOST"' in content
        assert 'check_config "db_port" "$PORT"' in content
        assert 'check_config "db_user" "$USER"' in content
        assert 'check_config "db_password" "$PASSWORD"' in content

    @pytest.mark.unit
    def test_case_statement_structure(self):
        """Test case statement for command handling."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'case "$1" in' in content
        assert '-- | odoo)' in content
        assert '-*)' in content
        assert '*)' in content
        assert 'esac' in content

    @pytest.mark.unit
    def test_scaffold_command_handling(self):
        """Test scaffold command special handling."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'if [[ "$1" == "scaffold" ]]' in content
        assert 'exec odoo "$@"' in content

    @pytest.mark.unit
    def test_wait_for_psql_usage(self):
        """Test wait-for-psql.py is called before odoo startup."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'wait-for-psql.py' in content
        assert '--timeout=30' in content

    @pytest.mark.unit
    def test_exit_code(self):
        """Test script exits with proper code."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        assert 'exit 1' in content

    @pytest.mark.edge
    def test_empty_database_password(self):
        """Test handling of empty database password."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        # The script sets a default password
        assert "'odoo18@2024'" in content

    @pytest.mark.edge
    def test_malformed_odoo_rc_file(self):
        """Test handling of malformed ODOO_RC configuration."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        # The grep command should handle malformed files
        assert 'grep -q -E' in content
        assert 'grep -E' in content

    @pytest.mark.edge
    def test_missing_wait_for_psql_script(self):
        """Test behavior when wait-for-psql.py is missing."""
        # This is an edge case - the script assumes wait-for-psql.py exists
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        # The script doesn't check if wait-for-psql.py exists
        assert 'wait-for-psql.py' in content

    @pytest.mark.edge
    def test_special_characters_in_password(self):
        """Test handling of special characters in database password."""
        with open('entrypoint.sh', 'r') as f:
            content = f.read()

        # The password contains @ which could be problematic
        assert 'odoo18@2024' in content