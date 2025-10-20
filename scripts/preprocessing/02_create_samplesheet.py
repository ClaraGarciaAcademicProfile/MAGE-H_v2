"""
Script 02: Crear samplesheet desde archivos IDAT
Genera un archivo CSV con información de las muestras
"""
import sys
from pathlib import Path
import pandas as pd

sys.path.insert(0, str(Path(__file__).parents[2] / "src"))

from methylation_pipeline.config_manager import get_config


def create_samplesheet(idat_directory: Path, output_path: Path, config_manager):
    """
    Crea un samplesheet desde archivos IDAT
    
    Args:
        idat_directory: Directorio con archivos IDAT
        output_path: Ruta del archivo CSV de salida
        config_manager: Instancia de ConfigManager
    """
    samples = {}
    count = 1
    
    sample_prefix = config_manager.get_config('samplesheet', 'sample_prefix')
    default_group = config_manager.get_config('samplesheet', 'default_group')

    for file in idat_directory.iterdir():
        if not file.name.endswith(".idat"):
            continue
        
        filename_base = file.name.replace('_Grn.idat', '').replace('_Red.idat', '')
        parts = filename_base.split('_')
        
        if len(parts) >= 2:
            slide = '_'.join(parts[:-1])
            array = parts[-1]
            unique_id = f"{slide}_{array}"
            
            if unique_id not in samples:
                samples[unique_id] = {
                    'Sample_Name': f"{sample_prefix}_{default_group}_{slide}",
                    'Sample_Plate': '',
                    'Sample_Group': default_group,
                    'Pool_ID': '',
                    'Project': sample_prefix,
                    'Sample_Well': '',
                    'Sample_Source': '',
                    'Slide': slide,
                    'Array': array,
                    'Basename': unique_id
                }
                count += 1

    df = pd.DataFrame.from_dict(samples, orient='index')
    output_path.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(output_path, index=False)
    
    return len(samples)


def main():
    """
    Función principal
    """
    print("\nCreación de samplesheet")
    print("-" * 60)
    
    config = get_config()
    
    idat_dir = config.get_path('data', 'processed')
    output_file = config.get_path('data', 'beta_values').parent / 'samplesheet.csv'
    
    print(f"\nDirectorio IDAT: {idat_dir}")
    print(f"archivo de salida: {output_file}\n")
    
    if not idat_dir.exists():
        print(f"Error: el directorio {idat_dir} no existe (ejecuta primero el script 01_decompress.py)")
        return
    
    idat_files = list(idat_dir.glob("*.idat"))
    if not idat_files:
        print(f"Error: no se encontraron archivos IDAT en {idat_dir}")
        return
    
    print(f"Encontrados {len(idat_files)} archivos IDAT")
    print("Generando samplesheet...")
    
    n_samples = create_samplesheet(idat_dir, output_file, config)
    
    print(f"\nSe creó samplesheet")
    print(f"Muestras procesadas: {n_samples}")
    print(f"Ubicación: {output_file}\n")


if __name__ == "__main__":
    main()