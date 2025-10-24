"""
Script 05: Separar matriz beta en archivos individuales
Lee la matriz beta y crea un archivo por muestra
"""
import sys
from pathlib import Path
import re

sys.path.insert(0, str(Path(__file__).parents[2] / "src"))

from methylation_pipeline.config_manager import get_config


def clean_filename(name):
    """Limpia nombre de archivo removiendo caracteres inválidos"""
    name = name.replace('"', '').replace(' ', '_')
    name = re.sub(r'[\\/:*?"<>|!]', '', name)
    return name


def clean_cpg(value):
    """limpia el ID de CpG removiendo comillas"""
    return value.replace('"', '').strip()


def is_valid_cpg(value):
    """verifica que el valor sea un CpG válido"""
    return bool(re.match(r'^cg\d+$', value))


def is_valid_beta(value):
    """verifica que el beta value esté en rango [0, 1]"""
    try:
        num = float(value)
        return 0 <= num <= 1
    except ValueError:
        return False


def split_beta_matrix(input_file, output_dir):
    """
    divide la matriz beta en archivos individuales por muestra
    args:
        input_file: ruta del archivo de matriz de beta values 
        output_dir: directorio donde guardar archivos individuales
    """
    output_dir.mkdir(parents=True, exist_ok=True)
    
    output_files = []
    output_streams = []
    headers = []
    
    print("Leyendo matriz de beta values")
    
    with open(input_file, 'r') as f:
        for line_num, line in enumerate(f, 1):
            columns = [col.replace('"', '').strip() for col in line.strip().split('\t')]
            
            if line_num == 1:
                columns.insert(0, "CpG")
                headers = [clean_filename(h) for h in columns[1:]]
                
                for header in headers:
                    filename = f"{header}.txt"
                    filepath = output_dir / filename
                    output_files.append(filepath)
                    stream = open(filepath, 'w')
                    output_streams.append(stream)
                
                print(f"Creando {len(headers)} archivos individuales")
                continue
            
            if len(columns) < 2:
                continue
            
            cpg_id = clean_cpg(columns[0])
            
            if not is_valid_cpg(cpg_id):
                continue
            
            beta_values = columns[1:]
            
            for i in range(len(beta_values)):
                if i >= len(output_streams):
                    break
                
                value = beta_values[i]
                
                if not is_valid_beta(value):
                    continue
                
                beta_value = float(value)
                rounded_value = f"{beta_value:.3f}"
                output_streams[i].write(f"{cpg_id}\t{rounded_value}\n")
            
            if line_num % 50000 == 0:
                print(f"  Yendo por lotes, {line_num} sondas...")
    
    for stream in output_streams:
        stream.close()
    
    return len(output_files)

def main():
    print("\nSeparación de matriz beta en archivos individuales")
    config = get_config()
    array_type = config.get_config('preprocessing', 'array_type')
    beta_dir = config.get_path('data', 'beta_values')
    output_dir = config.get_path('data', 'beta_values_per_sample')
    
    if array_type == "450K":
        input_file = beta_dir / "beta_matrix_450k.txt"
    elif array_type == "EPIC":
        input_file = beta_dir / "beta_matrix_epic.txt"
    else:
        print(f"Error: array_type no reconocido: {array_type}")
        print("Debe ser '450K' o 'EPIC' en config.yaml")
        return
    
    print(f"\nTipo de array: {array_type}")
    print(f"Archivo de entrada: {input_file}")
    print(f"Directorio de salida: {output_dir}\n")
    
    if not input_file.exists():
        print(f"Error: no se encontró {input_file}")
        print(f"Ejecuta primero 03_minfi_450k.R o 04_minfi_epic.R")
        return
    
    print("Procesando matriz beta values")
    n_files = split_beta_matrix(input_file, output_dir)
    
    print(f"Archivos creados: {n_files}")
    print(f"Ubicación: {output_dir}\n")


if __name__ == "__main__":
    main()