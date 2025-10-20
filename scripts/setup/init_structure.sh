#!/bin/bash

# script para inicializar la estructura de directorios del proyecto

echo "Inicializando estructura de directorios..."
echo ""

# crear directorios principales
mkdir -p config
mkdir -p data/{raw,processed,beta_values,beta_values_per_sample,translated,hilbert_curves/{1channel,3channel},reduced_features}
mkdir -p models/{trained,configs}
mkdir -p scripts/{preprocessing,translation,feature_engineering,evaluation,setup}
mkdir -p src/methylation_pipeline
mkdir -p notebooks
mkdir -p tests
mkdir -p docs
mkdir -p logs

# crear archivos .gitkeep para mantener estructura en git
touch data/raw/.gitkeep
touch data/processed/.gitkeep
touch data/beta_values/.gitkeep
touch data/beta_values_per_sample/.gitkeep
touch data/translated/.gitkeep
touch data/hilbert_curves/1channel/.gitkeep
touch data/hilbert_curves/3channel/.gitkeep
touch data/reduced_features/.gitkeep
touch models/trained/.gitkeep
touch models/configs/.gitkeep
touch logs/.gitkeep

# crear archivos de configuración si no existen
if [ ! -f config/config.yaml ]; then
    if [ -f config/config.yaml.example ]; then
        echo "Copiando config.yaml.example a config.yaml..."
        cp config/config.yaml.example config/config.yaml
    fi
fi

if [ ! -f config/paths.yaml ]; then
    if [ -f config/paths.yaml.example ]; then
        echo "Copiando paths.yaml.example a paths.yaml..."
        cp config/paths.yaml.example config/paths.yaml
    fi
fi

# crear __init__.py si no existe
if [ ! -f src/methylation_pipeline/__init__.py ]; then
    touch src/methylation_pipeline/__init__.py
fi

echo ""
echo "Estructura de directorios creada"
echo ""
echo "Próximos pasos:"
echo "1. Configurar config/config.yaml según necesidades"
echo "2. Colocar los archivos idat en data/raw/"
echo "3. Ejecutar el pipeline comenzando con scripts/preprocessing/01_decompress.py"
echo ""