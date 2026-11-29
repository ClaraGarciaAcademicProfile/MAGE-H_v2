# MAGE-H (methylation-based AI for glioma evaluation via Hilbert curves v2.0)

![Version](https://img.shields.io/badge/version-2.0-blue)
![R](https://img.shields.io/badge/R-4.3.1+-276DC3?logo=r)
![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python)
![TensorFlow](https://img.shields.io/badge/TensorFlow-2.15%2F2.16-FF6F00?logo=tensorflow)
![PyTorch](https://img.shields.io/badge/PyTorch-2.8.0-EE4C2C?logo=pytorch)
![License](https://img.shields.io/badge/license-MIT-green)
![Status](https://img.shields.io/badge/status-research%20code-yellow)

Pipeline y notebooks para preprocesamiento de datos de metilación del ADN, y entrenamiento de modelos de clasificación de gliomas usando datos de microarrays Illumina (450K y EPIC).

> **Estado:** código de investigación desarrollado durante una tesis de maestría (UNAM, Instituto de Biotecnología, 2026). Lee las [Limitaciones conocidas](#limitaciones-conocidas) antes de confiar en cualquier resultado. No es para uso clínico.
> English version: [README.md](README.md)

## Proceso

- **Preprocesamiento** de archivos IDAT
- **Normalización** con minfi (450K y EPIC)
- **Traducción CpG → coordenadas genómicas**: usando librerías de anotación
- **Curvas de Hilbert genómicas** (1 y 3 canales)
- **Reducción y selección de características** (top 10K CpGs, y posterior selección)
- **Modelos ML**: Random Forest (el notebook de XGBoost aún falta por añadir)
- **Modelos DL**: EfficientNet-B0/B4, ConvNeXt-Tiny, DenseNet201 y una CNN propia (transfer learning y entrenamiento desde cero)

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
git clone https://github.com/ClaraGarciaAcademicProfile/MAGE-H_v2.git
cd MAGE-H_v2
```

### 2. Colocar datos

Coloca tus archivos IDAT en `data/raw/`:
```
data/raw/
├── GSM123456_123456789_R01C01_Grn.idat.gz
├── GSM123456_123456789_R01C01_Red.idat.gz
└── ...
```

### 3. Crear tu configuración
```bash
cp config/config.yaml.example config/config.yaml
cp config/paths.yaml.example config/paths.yaml    # opcional
```
Edita `config/config.yaml` según tu estudio (tipo de array, prefijo de muestras, nivel de Hilbert, etc.).

### 4. Ejecutar con quickstart
```bash
chmod +x quickstart.sh
./quickstart.sh
```

El script:
- Verifica Docker
- Construye/descarga la imagen (ya existe, mageh:v2.0)
- Inicia el contenedor
- Te pregunta si ejecutar el pipeline automáticamente

### 5. Opciones de ejecución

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
MAGE-H_v2/
├── run.sh                  # script principal de ejecución
├── quickstart.sh           # inicio rápido con Docker
├── docker-compose.yml      # configuración Docker
├── Dockerfile              # imagen Docker
├── config/
│   ├── config.yaml        # parámetros del pipeline (copiar de config.yaml.example)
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

### config/config.yaml (valores de ejemplo; adáptalos a tu estudio)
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

| Notebook | Modelo | Entrada | Tarea |
|---|---|---|---|
| `00_CustomCNN_PyTorch_FromScratch_3ch_3cls` | CNN propia (332K parámetros, desde cero) | Hilbert 3 canales | Tejido cerebral, 3 clases |
| `01_EfficientNetB0_PyTorch_FullFinetune_1ch_3cls` | EfficientNet-B0, fine-tuning completo | Hilbert 1 canal | Tejido cerebral, 3 clases |
| `02_EfficientNetB4_PyTorch_FromScratch_1ch_3cls` | EfficientNet-B4, desde cero | Hilbert 1 canal, cromosoma 1 | Tejido cerebral, 3 clases |
| `03_ConvNeXtTiny_PyTorch_FullFinetune_3ch_2cls` | ConvNeXt-Tiny, fine-tuning completo | Hilbert 3 canales | Sangre, glioma vs normal |
| `04_ConvNeXtTiny_PyTorch_ProgUnfreeze_3ch_2cls` | ConvNeXt-Tiny, descongelamiento gradual | Hilbert 3 canales | Sangre, glioma vs normal |
| `05_EfficientNetB0_PyTorch_ProgUnfreeze_1ch_3cls` | EfficientNet-B0, descongelamiento gradual | Hilbert 1 canal | Tejido cerebral, 3 clases |
| `06_EfficientNetB4_PyTorch_ProgUnfreeze_1ch_3cls` | EfficientNet-B4, descongelamiento gradual | Hilbert 1 canal, cromosoma 1 | Tejido cerebral, 3 clases |
| `NN_entrenamiento_gradual` | Registro de muchas corridas de EfficientNet-B0/B4 | Hilbert 1 canal | Tejido cerebral, 3 clases |
| `04_DenseNet201_TensorFlow_3ch_3cls` | DenseNet201 (TensorFlow) | Hilbert 3 canales | Tejido cerebral, 3 clases |
| `RF_v5_feature_selection` | Random forest (información mutua) | Valores beta | Tejido cerebral, 3 clases |

> PENDIENTE: renombrar para que la numeración no se repita (hay dos `04_`) y añadir el notebook de XGBoost + Boruta + SHAP del experimento de sangre.

Los notebooks se desarrollaron en Google Colab. Define la ubicación de los datos con la variable de entorno `MAGEH_DATA_DIR` en lugar de rutas fijas de Drive:
```python
import os
from pathlib import Path
DATA_DIR = Path(os.environ.get("MAGEH_DATA_DIR", "data"))
```

**Este README no afirma cifras de desempeño.** La exactitud en test varía mucho entre variantes de entrenamiento y conjuntos de prueba.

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
## Datos
No se distribuyen datos de pacientes. Datasets públicos usados (PENDIENTE: verificar contra los manifiestos finales):

- **Tejido cerebral, entrenamiento:** GBM: E-MTAB-4969, TCGA-GBM, GSE60274, GSE109381, GSE128654, GSE123678. LGG: TCGA-LGG, GSE109381. Normal: GSE134379, GSE74193, GSE66351.
- **Tejido cerebral, test externo:** GSE103659 (GBM), GSE175877 (LGG), GSE134379 (normal, fracción independiente).
- **Sangre (EPIC):** cohortes de CPTAC, HCMI y GEO (ver tesis, Tabla 3).

`data/split_manifest_TEMPLATE.csv` muestra el formato del manifiesto por muestra (train/validación/test) que debe acompañar cualquier resultado reportado.

## Modelos entrenados
Los pesos de gran tamaño se distribuyen aparte en Zenodo (PENDIENTE: añadir DOI).

## Limitaciones conocidas.
- La exactitud de validación es cercana a 100% en la mayoría de las corridas de CNN, mientras que el test externo varía mucho; la validación no predice el desempeño externo.
- Los experimentos de sangre comparan cfDNA de pacientes con glioma contra ADN genómico de células sanguíneas sanas; el test real es pequeño (22 muestras de glioma) y el test aumentado no es evidencia independiente. Considerar exploratorio.
- Aún no hay pruebas automatizadas de extremo a extremo.
- No es para uso clínico.

## Citación
Cita el software mediante el DOI de Zenodo (PENDIENTE: añadir) y consulta `CITATION.cff`. Preprint: PENDIENTE.

## Licencia
MIT. Ver [LICENSE](LICENSE).

## Agradecimientos
- Dr. Mario Enrique Zurita Ortega, tutor principal, Instituto de Biotecnología, UNAM.
- Dr. Alejandro Ángel Garciarrubio Granados, miembro del comité tutor, Instituto de Biotecnología, UNAM.
- Dr. David Valle García, miembro del comité tutor, CINVESTAV-IPN.
- Instituto de Biotecnología (UNAM) y SECIHTI por el financiamiento de posgrado.
