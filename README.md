# MAGE-H (methylation-based AI for glioma evaluation via Hilbert curves v2.0)

![Version](https://img.shields.io/badge/version-2.0-blue)
![R](https://img.shields.io/badge/R-4.3.1+-276DC3?logo=r)
![Python](https://img.shields.io/badge/Python-3.12%2B-3776AB?logo=python)
![TensorFlow](https://img.shields.io/badge/TensorFlow-2.15%2F2.16-FF6F00?logo=tensorflow)
![PyTorch](https://img.shields.io/badge/PyTorch-2.8.0-EE4C2C?logo=pytorch)
![CUDA](https://img.shields.io/badge/CUDA-12.6-76B900?logo=nvidia)
![License](https://img.shields.io/badge/license-MIT-green)
![Status](https://img.shields.io/badge/status-active-success)

Pipeline y notebooks para preprocesamiento de datos de metilación del ADN, y entrenamiento de modelos de clasificación de gliomas usando datos de microarrays Illumina (450K y EPIC).

## Proceso

- **Preprocesamiento** de archivos IDAT
- **Normalización** con minfi (450K y EPIC)
- **Traducción CpG → coordenadas genómicas**: usando librerías de anotación
- **Curvas de Hilbert genómicas** (1 y 3 canales)
- **Reducción y selección de características** (top 10K CpGs, y posterior selección)
- **Modelos ML**: Random Forest, XGBoost (pendiente.... )
- **Modelos DL**: EfficientNet, DenseNet, VGG19, ConvNextTiny (transfer learning)
- **Modelos híbridos**: Combinación de características de metilación y CNNs

## Inicio Rápido

### 1. Clonar repositorio

```bash
git clone https://github.com/Epi-Aging-Lab/MAGE-H.git
cd MAGE-H
```

### 2. Instalar dependencias

```bash
./run.sh install
```

Esto instalará:
- Paquetes de Python (desde `requirements.txt`)
- Paquetes de R (usando `renv` desde `renv.lock`)

### 3. Configurar estructura

```bash
./run.sh setup
```

Esto crea automáticamente:
- Estructura de directorios
- Archivos de configuración (si no existen)

### 4. Configurar proyecto (opcional)

```bash
# Solo si necesitas cambiar configuración por defecto, o ir directamente al archivo para modificar
nano config/config.yaml
```

### 5. Colocar datos

Coloca tus archivos IDAT en `data/raw/`:

```
data/raw/
├── GSM123456_123456789_R01C01_Grn.idat.gz (dos archivos por muestra)
├── GSM123456_123456789_R01C01_Red.idat.gz
└── ...
```

### 6. Ejecutar pipeline

```bash
# Preprocesamiento inicial
./run.sh preprocess # (o ejecutar el script directamente "python scripts/preprocessing/01_decompress.py")
# posteriormente, python scripts/preprocessing/02_create_samplesheet.py

# Normalización (elegir según tu array)
./run.sh preprocess-epic    # Para EPIC 
# o ejecutar Rscript scripts/preprocessing/04_minfi_epic.R

./run.sh preprocess-450k    # Para 450K
# o ejecutar Rscript scripts/preprocessing/03_minfi_450k.R

# Traducir CpGs a coordenadas
./run.sh translate-epic     # Para EPIC
# o Rscript scripts/translation/07_cpg_to_coords_epic.R

./run.sh translate-450k     # Para 450K
# o Rscript scripts/translation/06_cpg_to_coords_450k.R

# Generar curvas de Hilbert (para CNNs)
./run.sh hilbert
# o Rscript scripts/feature_engineering/08_hilbert_1channel.R (curvas 1 canal)
# o Rscript scripts/feature_engineering/09_hilbert_3channel.R (curvas 3 canales)

# Reducir características (para ML clásico)
./run.sh dmp        # Primero análisis DMP, Rscript scripts/feature_engineering/11_dmp_analysis.R 
./run.sh reduce     # Luego reducción, python scripts/feature_engineering/10_reduce_features.py

# Entrenar modelos
jupyter notebook    # Abrir notebooks/
```

## Comandos Disponibles

```bash
./run.sh help               # ver todos los comandos
./run.sh setup              # crear estructura de directorios
./run.sh install            # instalar dependencias
./run.sh preprocess         # descomprimir y crear samplesheet
./run.sh preprocess-450k    # normalización 450K completa
./run.sh preprocess-epic    # mormalización EPIC completa
./run.sh translate-450k     # traducir CpGs 450K
./run.sh translate-epic     # traducir CpGs EPIC
./run.sh hilbert            # generar curvas de Hilbert
./run.sh dmp                # análisis DMP
./run.sh reduce             # reducir características
./run.sh clean              # limpiar temporales
./run.sh clean-data         # limpiar datos (PELIGROSO)
```

## Instalación Manual (si no usas run.sh)

### Con conda

```bash
conda env create -f environment.yml
conda activate methylation-env
Rscript scripts/setup/install_r_packages.R
```

### Con pip

```bash
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
Rscript scripts/setup/install_r_packages.R
```

### Crear estructura

```bash
bash scripts/setup/init_structure.sh
# o
python -c "from src.methylation_pipeline.config_manager import get_config; get_config().ensure_dirs()"
```

## Flujo del Pipeline

```
IDAT (.idat.gz, .idat, etc) → descompresión → generación de csv de muestras → normalización 
                                                                                   ↓
                                                                      matriz normalizada de beta values
                                                                                   ↓
Traducción de CpG a coordenadas genómicas y validación de variables  ←  creación de archivos individuales
    ↓
    ├─→ curvas de Hilbert (1 o 3 canales) → entrenamiento de CNNs
    └─→ reducción de features → entrenamiento de modelos de ML clásico
```

## Estructura del Proyecto

```
methylation-glioma-classifier/
├── run.sh                  # script principal de ejecución
├── config/
│   ├── config.yaml        # parámetros del pipeline
│   └── paths.yaml         # rutas (auto-generadas)
├── data/                  # datos (git-ignored)
│   ├── raw/              # IDATs comprimidos
│   ├── processed/        # IDATs procesados
│   ├── beta_values/      # matrices de beta values
│   ├── translated/       # CpGs con coordenadas
│   ├── hilbert_curves/   # imágenes Hilbert
│   └── reduced_features/ # Top N CpGs
├── models/
│   └── trained/          # modelos entrenados
├── notebooks/            # jupyter notebooks
├── scripts/              # scripts del pipeline
└── src/
    └── methylation_pipeline/  # código reutilizable
```

## Configuración

### config/config.yaml

```yaml
preprocessing:
  array_type: "EPIC"          # "450K" o "EPIC"
  normalization_method: "funnorm"
  
samplesheet:
  sample_prefix: "Glioma"     # Cambiar según tu estudio
  default_group: "GBM"
  
feature_reduction:
  top_n_cpgs: 10000
  method: "variance"          # "variance" o "dmp"
  
hilbert:
  level: 9
  image_size: 600             # 600 o 2048
  channels: 3                 # 1 o 3
```

### config/paths.yaml

Rutas relativas al proyecto. No necesitas editarlo.

## Gestión de Dependencias

### Python

```bash
# Actualizar requirements.txt con versiones actuales
pip freeze > requirements.txt

# Usar pipreqs (solo imports usados)
pip install pipreqs
pipreqs . --force
```

### R (renv)

```bash
# Ver estado
Rscript -e "renv::status()"

# Actualizar snapshot
Rscript -e "renv::snapshot()"

# Restaurar desde snapshot
Rscript -e "renv::restore()"
```

## Notebooks Disponibles

- `01_EfficientNetB0_PyTorch_1ch_3cls.ipynb` - EfficientNet, hoja de entrenamiento de curvas de 1 canal, muestras de tejido cerebral, 3 categorías (GBM/LGG/NORMAL)
- `02_VGG19_PyTorch_3ch_3cls.ipynb` - VGG19, hoja de entrenamiento de curvas de 3 canales, muestras de tejido cerebral, 3 categorías (GBM/LGG/NORMAL)
- `03_ConvNeXt_PyTorch_3ch_2cls.ipynb` - ConvNeXt, hoja de entrenamiento de curvas de 3 canales, muestras de biopsias líquidas, 2 categorías (Glioma/Normal)
- `04_DenseNet201_TensorFlow_3ch_3cls.ipynb` - DenseNet201, hoja de entrenamiento de curvas de 3 canales, muestras de tejido cerebral, 3 categorías (GBM/LGG/NORMAL)

## Notas

1. **Archivos IDAT**: Colocar en `data/raw/`
2. **Espacio**: pipeline genera archivos grandes (tener espacio suficiente, en general, 5-10 GB)
3. **GPU**: recomendada para entrenar CNNs

## Solución de Problemas

```bash
# Si falla instalación de R
Rscript -e "renv::restore(rebuild = TRUE)"

# Si no encuentra config.yaml
./run.sh setup

# Limpiar temporales
./run.sh clean

# Ver ayuda completa (posibles scripts a ejecutar, y su orden)
./run.sh help
```

## Contribuir

1. Fork el proyecto
2. Crea una rama (`git checkout -b feature/nueva-funcionalidad`)
3. Commit cambios (`git commit -am 'Agrega funcionalidad'`)
4. Push (`git push origin feature/nueva-funcionalidad`)
5. Crea Pull Request
