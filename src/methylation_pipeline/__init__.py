"""
Pipeline para análisis de metilación del DNA y clasificación de gliomas
"""

__version__ = "2.0"

from .config_manager import ConfigManager, get_config

__all__ = ["ConfigManager", "get_config"]