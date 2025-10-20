"""
Script 01: Descompresión de archivos IDAT
Descomprime archivos .gz y .tar.gz y organiza archivos IDAT
"""
import os
import sys
import shutil
import gzip
import tarfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parents[2] / "src"))

from methylation_pipeline.config_manager import get_config


def decompress_file(file_path: Path, dest_path: Path) -> bool:
    """
    descomprime un archivo .gz o .tar.gz
    
    Args:
        file_path: Ruta del archivo a descomprimir
        dest_path: Ruta destino
        
    Returns:
        bool: True si se descomprimió exitosamente
    """
    try:
        if file_path.suffix == '.gz' and file_path.stem[-4:] != '.tar':
            with gzip.open(file_path, 'rb') as f_in:
                with open(dest_path, 'wb') as f_out:
                    shutil.copyfileobj(f_in, f_out)
            file_path.unlink()
            return True
            
        elif file_path.suffix in ['.tar', '.gz'] and '.tar' in file_path.name:
            with tarfile.open(file_path, 'r:*') as tar:
                tar.extractall(dest_path.parent)
            file_path.unlink()
            return True
            
    except Exception as e:
        print(f"error al descomprimir {file_path}: {e}")
        return False
    
    return False


def find_and_move_idat_files(root_path: Path, dest_path: Path) -> int:
    """
    Encuentra y mueve todos los archivos IDAT a la carpeta destino
    
    Args:
        root_path: Directorio raíz para buscar
        dest_path: Directorio destino
        
    Returns:
        int: Número de archivos IDAT procesados
    """
    count = 0
    
    for file_path in root_path.rglob('*'):
        if not file_path.is_file():
            continue
            
        if file_path.name.endswith('.idat.gz'):
            idat_path = file_path.with_suffix('')
            decompress_file(file_path, idat_path)
            
            final_path = dest_path / idat_path.name
            shutil.move(str(idat_path), str(final_path))
            count += 1
            print(f"procesado: {idat_path.name}")
            
        elif file_path.suffix == '.idat':
            final_path = dest_path / file_path.name
            shutil.move(str(file_path), str(final_path))
            count += 1
            print(f"movido: {file_path.name}")
            
        elif file_path.suffix in ['.gz', '.tar']:
            decompress_file(file_path, file_path.parent)
    
    return count


def main():
    print("\nDescompresión de archivos IDAT")
    
    config = get_config()
    
    raw_path = config.get_path('data', 'raw')
    processed_path = config.get_path('data', 'processed')
    
    processed_path.mkdir(parents=True, exist_ok=True)
    
    print(f"\nPath de entrada: {raw_path}")
    print(f"Path de salida: {processed_path}\n")
    
    if not raw_path.exists():
        print(f"Error: el directorio {raw_path} no existe (coloca ahí los idat).")
        return
    
    files = list(raw_path.rglob('*'))
    if not files:
        print(f"No se encontraron archivos en {raw_path}")
        return
    
    print(f"Encontrados {len([f for f in files if f.is_file()])} archivos")
    print("\nProcesando...")
    
    idat_count = find_and_move_idat_files(raw_path, processed_path)
    
    print(f"archivos IDAT procesados: {idat_count}")
    print(f"ubicación: {processed_path}\n")


if __name__ == "__main__":
    main()