#!/bin/bash

case "$1" in
    help|"")
        echo "Comandos disponibles:"
        echo "  ./run.sh setup          - crear estructura de directorios"
        echo "  ./run.sh install        - instalar dependencias"
        echo "  ./run.sh preprocess     - ejecutar preprocesamiento (paso 1-2)"
        echo "  ./run.sh preprocess-450k - normalización 450K (paso 3-5)"
        echo "  ./run.sh preprocess-epic - normalización EPIC (paso 4-5)"
        echo "  ./run.sh translate-450k  - traducir CpGs 450K"
        echo "  ./run.sh translate-epic  - traducir CpGs EPIC"
        echo "  ./run.sh hilbert        - generar curvas de Hilbert"
        echo "  ./run.sh reduce         - reducir características"
        echo "  ./run.sh dmp            - análisis DMP"
        echo "  ./run.sh clean          - limpiar archivos temporales"
        echo "  ./run.sh clean-data     - limpiar datos procesados (no tomar a la ligera, je)"
        ;;
    
    setup)
        echo "Creando estructura de directorios"
        python -c "from src.methylation_pipeline.config_manager import get_config; get_config().ensure_dirs()"
        echo "Estructura de folders creada"
        ;;

    install)
        echo "Instalando dependencias de python"
        pip install -r requirements.txt
        echo "Instalando paquetes de R..."
        if [ -f "renv.lock" ]; then
            echo "renv.lock encontrado, restaurando desde snapshot..."
            Rscript scripts/setup/install_renv_snapshot.R
        else
            echo "renv.lock no encontrado, instalando manualmente..."
            Rscript scripts/setup/install_r_packages.R
        fi
        echo "Instalación completada"
        ;;

    all-epic)
        echo "Pipeline EPIC"
    
        python scripts/preprocessing/01_decompress.py
        python scripts/preprocessing/02_create_samplesheet.py
    
        Rscript scripts/preprocessing/04_minfi_epic.R
    
        until [ -f "data/beta_values/beta_matrix_epic.txt" ]; do
            sleep 1
        done
        sleep 2
    
        python scripts/preprocessing/05_split_matrix.py
    
        until [ -n "$(ls data/beta_values_per_sample/*.txt 2>/dev/null)" ]; do
            sleep 1
        done
        sleep 2
    
        Rscript scripts/translation/07_cpg_to_coords_epic.R
    
        until [ -n "$(ls data/translated/*.txt 2>/dev/null)" ]; do
            sleep 1
        done
        sleep 2
    
        Rscript scripts/feature_engineering/09_hilbert_3channel.R
    
        echo "Pipeline EPIC completado"
        ;;

    all-450k)
        echo "Pipeline 450K"
    
        python scripts/preprocessing/01_decompress.py
        python scripts/preprocessing/02_create_samplesheet.py
    
        Rscript scripts/preprocessing/03_minfi_450k.R
    
        until [ -f "data/beta_values/beta_matrix_450k.txt" ]; do
            sleep 1
        done
        sleep 2
    
        python scripts/preprocessing/05_split_matrix.py
    
        until [ -n "$(ls data/beta_values_per_sample/*.txt 2>/dev/null)" ]; do
            sleep 1
        done
        sleep 2
    
        Rscript scripts/translation/06_cpg_to_coords_450k.R
    
        until [ -n "$(ls data/translated/*.txt 2>/dev/null)" ]; do
            sleep 1
        done
        sleep 2
    
        Rscript scripts/feature_engineering/09_hilbert_3channel.R
    
        echo "Pipeline 450K completado"
        ;;

    preprocess)
        echo "Ejecutando preprocesamiento..."
        python scripts/preprocessing/01_decompress.py
        python scripts/preprocessing/02_create_samplesheet.py
        echo "Preprocesamiento inicial completado"
        echo "Ahora ejecuta: ./run.sh preprocess-450k o ./run.sh preprocess-epic"
        ;;
    
    preprocess-450k)
        echo "Normalizando con minfi (450K)..."
        Rscript scripts/preprocessing/03_minfi_450k.R
        echo "Separando matriz en archivos individuales..."
        python scripts/preprocessing/05_split_matrix.py
        echo "Preprocesamiento 450K completado"
        ;;
    
    preprocess-epic)
        echo "Normalizando con minfi (EPIC)..."
        Rscript scripts/preprocessing/04_minfi_epic.R
        echo "Separando matriz en archivos individuales..."
        python scripts/preprocessing/05_split_matrix.py
        echo "Preprocesamiento EPIC completado"
        ;;
    
    translate-450k)
        echo "Traduciendo CpGs a coordenadas (450K)..."
        Rscript scripts/translation/06_cpg_to_coords_450k.R
        echo "Traducción 450K completada"
        ;;
    
    translate-epic)
        echo "Traduciendo CpGs a coordenadas (EPIC)..."
        Rscript scripts/translation/07_cpg_to_coords_epic.R
        echo "Traducción EPIC completada"
        ;;
    
    hilbert)
        echo "Generando curvas de Hilbert (3 canales)..."
        Rscript scripts/feature_engineering/09_hilbert_3channel.R
        echo "Curvas de Hilbert generadas"
        ;;
    
    reduce)
        echo "Reduciendo características..."
        python scripts/feature_engineering/10_reduce_features.py
        echo "Reducción de features completada"
        ;;
    
    dmp)
        echo "Ejecutando análisis DMP..."
        Rscript scripts/feature_engineering/11_dmp_analysis.R
        echo "Análisis DMP completado"
        ;;
    
    clean)
        echo "Limpiando archivos temporales..."
        find . -type f -name "*.pyc" -delete
        find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null
        find . -type f -name ".DS_Store" -delete
        find . -type f -name "Thumbs.db" -delete
        rm -rf .ipynb_checkpoints 2>/dev/null
        echo "Limpieza completada"
        ;;
    
    clean-data)
        echo "Advertencia: Esto eliminará todos los datos procesados"
        read -p "¿Estás seguro? [y/N] " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            rm -rf data/processed/*
            rm -rf data/beta_values/*
            rm -rf data/beta_values_per_sample/*
            rm -rf data/translated/*
            rm -rf data/hilbert_curves/*
            rm -rf data/reduced_features/*
            echo "Datos eliminados"
        else
            echo "Operación cancelada"
        fi
        ;;
    
    *)
        echo "Comando no reconocido: $1"
        echo "Usa './run.sh help' para ver comandos disponibles"
        exit 1
        ;;
esac