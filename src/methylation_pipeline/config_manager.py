"""
Gestor de configuración con rutas relativas
"""
import os
import yaml
from pathlib import Path
from typing import Dict, Any, Optional


class ConfigManager:
    """
    Gestiona la configuración del proyecto con rutas relativas inteligentes.
    """
    
    def __init__(self, config_dir: Optional[str] = None):
        """
        Inicializa el gestor de configuración.
        
        Args:
            config_dir: Directorio de configuración (opcional)
        """
        self.project_root = self._find_project_root()
        
        if config_dir is None:
            self.config_dir = self.project_root / "config"
        else:
            self.config_dir = Path(config_dir)
        
        self.paths = self._load_yaml("paths.yaml")
        self.config = self._load_yaml("config.yaml")
        
        self._resolve_paths()
    
    def _find_project_root(self) -> Path:
        """
        Encuentra el directorio raíz del proyecto buscando archivos marcadores.
        
        Returns:
            Path: Ruta absoluta al directorio raíz
        """
        current = Path(__file__).resolve()
        
        markers = ["setup.py", "requirements.txt", ".git", "README.md"]
        
        for parent in [current] + list(current.parents):
            if any((parent / marker).exists() for marker in markers):
                return parent
        
        return Path.cwd()
    
    def _load_yaml(self, filename: str) -> Dict[str, Any]:
        """
        Carga un archivo YAML de configuración.
        
        Args:
            filename: Nombre del archivo YAML
            
        Returns:
            Dict con la configuración
        """
        yaml_path = self.config_dir / filename
        
        if not yaml_path.exists():
            example_path = self.config_dir / f"{filename}.example"
            if example_path.exists():
                print(f"Warning: {filename} no encontrado. Usando {filename}.example")
                print(f"copia {filename}.example a {filename} y configúralo.")
                yaml_path = example_path
            else:
                raise FileNotFoundError(
                    f"No se encontró {yaml_path} ni {example_path}. "
                    f"crea el archivo de configuración."
                )
        
        with open(yaml_path, 'r', encoding='utf-8') as f:
            return yaml.safe_load(f) or {}
    
    def _resolve_paths(self):
        """
        Convierte rutas relativas en absolutas basadas en la raíz
        """
        self.absolute_paths = {}
        
        for section, paths in self.paths.items():
            if isinstance(paths, dict):
                self.absolute_paths[section] = {}
                for key, path in paths.items():
                    if path is not None:
                        self.absolute_paths[section][key] = self.project_root / path
                    else:
                        self.absolute_paths[section][key] = None
            elif paths is not None:
                self.absolute_paths[section] = self.project_root / paths
            else:
                self.absolute_paths[section] = None
    
    def get_path(self, section: str, key: Optional[str] = None) -> Path:
        """
        Obtiene una ruta absoluta de la configuración.
        
        Args:
            section: Sección de la configuración (ej: 'data')
            key: Clave específica (ej: 'raw')
            
        Returns:
            Path: Ruta absoluta
        """
        if key is None:
            path = self.absolute_paths.get(section)
        else:
            path = self.absolute_paths.get(section, {}).get(key)
        
        if path is None:
            raise ValueError(f"Ruta no encontrada: {section}/{key}")
        
        return path
    
    def get_config(self, section: str, key: Optional[str] = None) -> Any:
        """
        Obtiene un valor de configuración.
        
        Args:
            section: Sección de la configuración
            key: Clave específica (opcional)
            
        Returns:
            Valor de configuración
        """
        if key is None:
            return self.config.get(section)
        else:
            return self.config.get(section, {}).get(key)
    
    def ensure_dirs(self):
        """
        Crea todos los directorios definidos en paths.yaml si no existen.
        """
        for section, paths in self.absolute_paths.items():
            if isinstance(paths, dict):
                for path in paths.values():
                    if path is not None:
                        path.mkdir(parents=True, exist_ok=True)
            elif paths is not None:
                paths.mkdir(parents=True, exist_ok=True)
        
        print(f"Estructura de directorios creada en: {self.project_root}")
    
    def print_config(self):
        """
        Imprime la configuración actual para debugging.
        """
        print("\nConfiguracion del Proyecto")
        print("-" * 60)
        print(f"\nDirectorio raiz: {self.project_root}")
        print("\nRutas absolutas:")
        
        for section, paths in self.absolute_paths.items():
            print(f"\n[{section}]")
            if isinstance(paths, dict):
                for key, path in paths.items():
                    print(f"  {key}: {path}")
            else:
                print(f"  {paths}")
        
        print("\n" + "-" * 60 + "\n")


def get_config() -> ConfigManager:
    """
    Obtiene una instancia del ConfigManager.
    
    Returns:
        ConfigManager: Instancia del gestor de configuración
    """
    return ConfigManager()


if __name__ == "__main__":
    config = get_config()
    config.print_config()
    config.ensure_dirs()