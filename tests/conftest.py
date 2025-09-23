"""Pytest configuration and fixtures."""
import os
import pytest
import tempfile
import shutil
from pathlib import Path
from unittest.mock import Mock, patch

@pytest.fixture
def project_root():
    """Return the project root directory."""
    return Path(__file__).parent.parent

@pytest.fixture
def temp_dir():
    """Create a temporary directory for tests."""
    temp_dir = tempfile.mkdtemp()
    yield temp_dir
    shutil.rmtree(temp_dir)

@pytest.fixture
def mock_subprocess():
    """Mock subprocess calls."""
    with patch('subprocess.run') as mock_run:
        mock_run.return_value = Mock(returncode=0, stdout='', stderr='')
        yield mock_run

@pytest.fixture
def mock_docker():
    """Mock docker client."""
    with patch('docker.from_env') as mock_docker:
        client = Mock()
        mock_docker.return_value = client
        yield client

@pytest.fixture
def sample_docker_compose():
    """Sample docker-compose.yml content."""
    return """version: '2'
services:
  db:
    image: postgres:17
    user: root
    environment:
      - POSTGRES_USER=odoo
      - POSTGRES_PASSWORD=odoo18@2024
      - POSTGRES_DB=postgres
    restart: always
    volumes:
        - ./postgresql:/var/lib/postgresql/data

  odoo18:
    image: odoo:18
    user: root
    depends_on:
      - db
    ports:
      - "10018:8069"
      - "20018:8072"
    tty: true
    command: --
    environment:
      - HOST=db
      - USER=odoo
      - PASSWORD=odoo18@2024
    volumes:
      - ./entrypoint.sh:/entrypoint.sh
      - ./addons:/mnt/extra-addons
      - ./etc:/etc/odoo
    restart: always
"""

@pytest.fixture
def mock_os_type():
    """Mock OS type detection."""
    def _mock_os(os_type='linux'):
        with patch.dict('os.environ', {'OSTYPE': os_type}):
            yield os_type
    return _mock_os

@pytest.fixture
def mock_git_clone():
    """Mock git clone operation."""
    with patch('subprocess.run') as mock_run:
        mock_run.return_value = Mock(returncode=0)
        yield mock_run