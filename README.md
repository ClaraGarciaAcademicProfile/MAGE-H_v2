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

## Requisitos del Sistema

**Recomendados:**
- 16GB RAM
- 4 CPU cores (al normalizar, es recomendable)
- 20GB espacio en disco

**Mínimos:**
- 8GB RAM
- 2 CPU cores
- 10GB espacio en disco

**Nota:** Si tu máquina no cumple los requisitos recomendados, ajusta los límites en `docker-compose.yml`.

## Inicio rápido con docker

### Prerrequisitos

- Docker instalado y corriendo (docker desktop)

### 1. Clonar repositorio
```bash
git clone https://github.com/Epi-Aging-Lab/MAGE-H.git
cd MAGE-H
```

### 2. Colocar datos

Coloca tus archivos IDAT en `data/raw/`:
```
data/raw/
├── GSM123456_123456789_R01C01_Grn.idat.gz
├── GSM123456_123456789_R01C01_Red.idat.gz
└── ...
```

### 3. Ejecutar con quickstart
```bash
chmod +x quickstart.sh
./quickstart.sh
```

El script:
- Verifica Docker
- Construye/descarga la imagen (ya existe, mageh:v2.0)
- Inicia el contenedor
- Te pregunta si ejecutar el pipeline automáticamente

### 4. Opciones de ejecución

**Opción A: Pipeline completo automático**
```bash
docker exec -it mageh_pipeline bash -c "./run.sh all-epic"    # Para EPIC
docker exec -it mageh_pipeline bash -c "./run.sh all-450k"    # Para 450K
```

**Opción B: Acceso interactivo**
```bash
docker exec -it mageh_pipeline bash
# Dentro del contenedor:
./run.sh help           # Ver comandos
./run.sh preprocess     # Ejecutar paso por paso
```

**Opción C: Pasos individuales desde fuera**
```bash
docker exec -it mageh_pipeline bash -c "./run.sh preprocess"
docker exec -it mageh_pipeline bash -c "./run.sh hilbert"
```

### Detener contenedor
```bash
docker-compose down
```

## Configuración Avanzada de Docker

### Ajustar recursos del contenedor

Editar `docker-compose.yml` según recursos disponibles:
```yaml
deploy:
  resources:
    limits:
      memory: 16G      # Ajustar: 6G (8GB RAM), 12-14G (16GB RAM), 24G+ (32GB+ RAM)
      cpus: "4"        # Ajustar según cores disponibles
    reservations:
      memory: 4G
```

Después de modificar:
```bash
docker-compose down
docker-compose up -d
```
## Instalación Local (Sin docker)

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

## Comandos Disponibles
```bash
./run.sh help               # ver todos los comandos
./run.sh setup              # crear estructura de directorios
./run.sh install            # instalar dependencias
./run.sh all-epic           # pipeline completo EPIC
./run.sh all-450k           # pipeline completo 450K
./run.sh preprocess         # descomprimir y crear samplesheet
./run.sh preprocess-450k    # normalización 450K completa
./run.sh preprocess-epic    # normalización EPIC completa
./run.sh translate-450k     # traducir CpGs 450K
./run.sh translate-epic     # traducir CpGs EPIC
./run.sh hilbert            # generar curvas de Hilbert
./run.sh dmp                # análisis DMP
./run.sh reduce             # reducir características
./run.sh clean              # limpiar temporales
./run.sh clean-data         # limpiar datos (PELIGROSO)
```

## Flujo del Pipeline
```
[Archivo o producto del pipeline]
* Acción del pipeline

[ IDAT (.idat.gz, .idat, etc) ] → * descompresión → [ generación de csv de muestras]  → * normalización 
                                                                                              ↓
                                                                             [ matriz normalizada de beta values ]
                                                                                              ↓
* Traducción de CpG a coordenadas genómicas de cada archivo individual   ←     * división a archivos individuales
    ↓
    ├─→ [ curvas de Hilbert (1 o 3 canales) ] → * entrenamiento de CNNs
    └─→ *reducción de features → [ csv ] →  * entrenamiento de modelos de ML clásico
```

## Estructura del Proyecto
```
methylation-glioma-classifier/
├── run.sh                  # script principal de ejecución
├── quickstart.sh           # inicio rápido con Docker
├── docker-compose.yml      # configuración Docker
├── Dockerfile              # imagen Docker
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

### Docker
```bash
# Ver logs del contenedor
docker logs mageh_pipeline

# Reiniciar contenedor
docker-compose down
docker-compose up -d

```

### Local
```bash
# Si no encuentra config.yaml
./run.sh setup

# Limpiar temporales
./run.sh clean

# Ver ayuda completa
./run.sh help
```

## Contribuir

1. Fork el proyecto
2. Crea una rama (`git checkout -b feature/nueva-funcionalidad`)
3. Commit cambios (`git commit -am 'Agrega funcionalidad'`)
4. Push (`git push origin feature/nueva-funcionalidad`)
5. Crea Pull Request