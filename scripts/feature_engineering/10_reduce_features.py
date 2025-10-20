"""
Script 10: Reducción de características
Filtra y procesa archivos individuales de CpGs basándose en una lista de referencia
"""
import sys
from pathlib import Path
import pandas as pd
import numpy as np

sys.path.insert(0, str(Path(__file__).parents[2] / "src"))

from methylation_pipeline.config_manager import get_config


def process_beta_value(value):
    """
    Procesa valores beta según reglas especificadas:
    1. Redondear a 4 cifras significativas
    2. Reemplazar negativos pequeños (-0.5 < x < 0) con 0.0001
    3. Filtrar negativos extremos (x <= -0.5) retornando None
    """
    if pd.isna(value):
        return None
    
    try:
        num = float(value)
    except:
        return None
    
    if num <= -0.5:
        return None
    
    if -0.5 < num < 0:
        return 0.0001
    
    return float(f"{num:.4g}")


def load_cpg_list(cpg_file):
    """Carga lista de CpGs de referencia"""
    print(f"Cargando lista de CpGs desde {cpg_file}...")
    cpg_data = pd.read_csv(cpg_file, sep="\t", header=None)
    cpg_list = cpg_data[0].tolist()
    print(f"  CpGs de referencia: {len(cpg_list)}")
    return cpg_list


def create_cpg_order_dict(cpg_list):
    """Crea diccionario para mapear CpG a su posición"""
    return {cpg: idx for idx, cpg in enumerate(cpg_list)}


def process_file(file_path, cpg_list, cpg_order, output_file):
    """Procesa un archivo individual de CpGs"""
    try:
        txt_data = pd.read_csv(file_path, sep="\t", header=None)
        
        filtered_data = txt_data[txt_data[0].isin(cpg_list)].copy()
        
        if not filtered_data.empty:
            filtered_data[1] = filtered_data[1].apply(process_beta_value)
            
            filtered_data = filtered_data.dropna()
            
            filtered_data['order'] = filtered_data[0].map(cpg_order)
            
            filtered_data.sort_values('order', inplace=True)
            
            filtered_data.drop('order', axis=1, inplace=True)
            
            output_file.parent.mkdir(parents=True, exist_ok=True)
            filtered_data.to_csv(output_file, sep="\t", header=False, index=False)
            
            return len(filtered_data)
        else:
            return 0
            
    except Exception as e:
        print(f"Error al procesar {file_path.name}: {e}")
        return 0


def main():
    """
    Función principal
    """
    print("\nReducción de características por CpGs")
    config = get_config()
    
    top_n = config.get_config('feature_reduction', 'top_n_cpgs')
    method = config.get_config('feature_reduction', 'method')
    array_type = config.get_config('preprocessing', 'array_type')
    
    input_dir = config.get_path('data', 'beta_values_per_sample')
    output_dir = config.get_path('data', 'reduced_features')
    beta_dir = config.get_path('data', 'beta_values')
    
    if method == "dmp":
        cpg_file = beta_dir / f"GBM_specific_probes.txt"
    else:
        cpg_file = beta_dir / f"top_{top_n}_cpgs_{array_type.lower()}.txt"
    
    print(f"\nMétodo: {method}")
    print(f"Archivo de CpGs de referencia: {cpg_file}")
    print(f"Directorio de entrada: {input_dir}")
    print(f"Directorio de salida: {output_dir}\n")
    
    if not cpg_file.exists():
        print(f"Error: No se encontró archivo de CpGs de referencia: {cpg_file}")
        if method == "dmp":
            print("Ejecuta primero 11_dmp_analysis.R para generar los DMPs")
        else:
            print(f"Crea el archivo {cpg_file.name} con la lista de top {top_n} CpGs")
        return
    
    if not input_dir.exists():
        print(f"Error: No se encontró directorio de entrada: {input_dir}")
        print("Ejecuta primero 05_split_matrix.py")
        return
    
    cpg_list = load_cpg_list(cpg_file)
    cpg_order = create_cpg_order_dict(cpg_list)
    
    input_files = list(input_dir.glob("*.txt"))
    
    if len(input_files) == 0:
        print(f"Error: No se encontraron archivos .txt en {input_dir}")
        return
    
    print(f"Archivos a procesar: {len(input_files)}\n")
    
    processed_count = 0
    total_cpgs = 0
    
    for file_path in input_files:
        output_file = output_dir / file_path.name
        
        n_cpgs = process_file(file_path, cpg_list, cpg_order, output_file)
        
        if n_cpgs > 0:
            processed_count += 1
            total_cpgs += n_cpgs
            print(f"  Procesado: {file_path.name} ({n_cpgs} CpGs)")
    
    print(f"\nProceso completado")
    print(f"archivos procesados: {processed_count}/{len(input_files)}")
    print(f"total CpGs filtrados: {total_cpgs}")
    print(f"promedio CpGs por archivo: {total_cpgs/processed_count if processed_count > 0 else 0:.0f}")
    print(f"ubicación: {output_dir}\n")


if __name__ == "__main__":
    main()