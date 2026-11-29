# MAGE-H v2.0
**M**ethylation-based **A**I for **G**lioma **E**valuation via **H**ilbert curves

![Version](https://img.shields.io/badge/version-2.0-blue)
![R](https://img.shields.io/badge/R-4.3.1-276DC3?logo=r)
![Python](https://img.shields.io/badge/Python-3.10%2B-3776AB?logo=python)
![PyTorch](https://img.shields.io/badge/PyTorch-2.8.0-EE4C2C?logo=pytorch)
![TensorFlow](https://img.shields.io/badge/TensorFlow-2.16.1-FF6F00?logo=tensorflow)
![License](https://img.shields.io/badge/license-MIT-green)
![Status](https://img.shields.io/badge/status-research%20code-yellow)

Pipeline and notebooks to preprocess DNA methylation data (Illumina 450K and EPIC arrays), encode samples as Hilbert-curve images, and train and compare classification models for gliomas.

> **Status:** research code developed during a master's thesis (UNAM, Instituto de Biotecnología, 2026). Read [Known limitations](#known-limitations) before relying on any result. Not for clinical use.
> Versión en español: [README.es.md](README.es.md)

## What the pipeline does

- **Preprocessing** of IDAT files
- **Normalization** with minfi (450K and EPIC)
- **CpG → genomic coordinates** translation using annotation libraries
- **Genomic Hilbert curves** (1 and 3 channels)
- **Feature reduction and selection** (top 10K CpGs, then further selection)
- **Classical ML:** random forest (XGBoost notebook still to be added)
- **Deep learning (transfer learning and from scratch):** EfficientNet-B0/B4, ConvNeXt-Tiny, DenseNet201, a custom CNN

## System requirements

**Recommended:** 16 GB RAM · 4 CPU cores (for normalization) · 20 GB disk
**Minimum:** 8 GB RAM · 2 CPU cores · 10 GB disk

If your machine does not meet the recommended specs, adjust the limits in `docker-compose.yml`. A GPU is recommended for CNN training.

## Quick start with Docker

### Prerequisites
- Docker installed and running (Docker Desktop)

### 1. Clone the repository
```bash
git clone https://github.com/ClaraGarciaAcademicProfile/MAGE-H_v2.git
cd MAGE-H_v2
```

### 2. Place your data
Put your IDAT files in `data/raw/` (subfolders are fine; each sample needs a `_Grn.idat` and a `_Red.idat`):
```
data/raw/
├── GSM123456_123456789_R01C01_Grn.idat.gz
├── GSM123456_123456789_R01C01_Red.idat.gz
└── ...
```

### 3. Create your configuration
```bash
cp config/config.yaml.example config/config.yaml
cp config/paths.yaml.example config/paths.yaml    # optional; paths are relative to the project root
```
Edit `config/config.yaml` for your study (array type, sample prefix, Hilbert level, etc.). See [Configuration](#configuration).

### 4. Run with the quick-start script
```bash
chmod +x quickstart.sh
./quickstart.sh
```
The script checks Docker, builds or pulls the image, starts the container, and asks whether to run the pipeline automatically.

### 5. Execution options

**Option A: full pipeline, automatic**
```bash
docker exec -it mageh_pipeline bash -c "./run.sh all-epic"    # EPIC arrays
docker exec -it mageh_pipeline bash -c "./run.sh all-450k"    # 450K arrays
```

**Option B: interactive access**
```bash
docker exec -it mageh_pipeline bash
# inside the container:
./run.sh help           # list commands
./run.sh preprocess     # run step by step
```

**Option C: single steps from outside the container**
```bash
docker exec -it mageh_pipeline bash -c "./run.sh preprocess"
docker exec -it mageh_pipeline bash -c "./run.sh hilbert"
```

### Stop the container
```bash
docker-compose down
```

## Advanced Docker configuration

### Adjust container resources
Edit `docker-compose.yml` according to your machine:
```yaml
deploy:
  resources:
    limits:
      memory: 16G      # 6G (8 GB RAM), 12-14G (16 GB RAM), 24G+ (32 GB+ RAM)
      cpus: "4"        # adjust to available cores
    reservations:
      memory: 4G
```
Then restart:
```bash
docker-compose down
docker-compose up -d
```

### Build the image locally
`docker-compose.yml` includes `build: .`, so you can build from the `Dockerfile` in this repository:
```bash
docker-compose build
docker-compose up -d
```

## Local installation (without Docker)

### With pip
```bash
python -m venv venv
source venv/bin/activate        # Windows: venv\Scripts\activate
pip install -r requirements.txt
Rscript scripts/setup/install_r_packages.R
```
Python 3.10 or later and R 4.3.1 are expected.

### Create the directory structure
```bash
bash scripts/setup/init_structure.sh
# or
python -c "from src.methylation_pipeline.config_manager import get_config; get_config().ensure_dirs()"
```

## Available commands
```bash
./run.sh help               # list all commands
./run.sh setup              # create directory structure
./run.sh install            # install dependencies
./run.sh all-epic           # full pipeline, EPIC
./run.sh all-450k           # full pipeline, 450K
./run.sh preprocess         # decompress and create sample sheet
./run.sh preprocess-450k    # full 450K normalization
./run.sh preprocess-epic    # full EPIC normalization
./run.sh translate-450k     # translate 450K CpGs to coordinates
./run.sh translate-epic     # translate EPIC CpGs to coordinates
./run.sh hilbert            # generate Hilbert curves
./run.sh dmp                # differential methylation analysis
./run.sh reduce             # reduce features
./run.sh clean              # remove temporary files
./run.sh clean-data         # remove data (DANGEROUS)
```

## Pipeline flow
```
[file or product]
* pipeline action

[ IDAT (.idat.gz, .idat, ...) ] → * decompression → [ sample sheet CSV ] → * normalization
                                                                                  ↓
                                                                 [ normalized beta-value matrix ]
                                                                                  ↓
* CpG → genomic coordinates for each sample   ←   * split into per-sample files
    ↓
    ├─→ [ Hilbert curves (1 or 3 channels) ] → * CNN training
    └─→ * feature reduction → [ CSV ] → * classical ML training
```

Script-level view:
```
01_decompress.py → 02_create_samplesheet.py
→ 03_minfi_450k.R | 04_minfi_epic.R       (normalization, QC, probe filtering)
→ 05_split_matrix.py                      (one file per sample)
→ 06/07_cpg_to_coords_*.R                 (CpG → genomic coordinates)
  ├─→ 08_hilbert_1channel.R | 09_hilbert_3channel.R   → images → CNN notebooks
  └─→ 10_reduce_features.py | 11_dmp_analysis.R        → top-N CpGs → classical ML notebooks
```
Default Hilbert settings: level 9, 600×600 px, 1 channel (grayscale PNG) or 3 channels (RGB JPEG). Level 7 is used for single-chromosome images in the thesis experiments.

## Project structure
```
MAGE-H_v2/
├── run.sh                  # main execution script
├── quickstart.sh           # quick start with Docker
├── docker-compose.yml      # Docker configuration
├── Dockerfile              # Docker image
├── requirements.txt        # Python dependencies
├── CITATION.cff            # citation metadata
├── config/
│   ├── config.yaml         # pipeline parameters (copy from config.yaml.example)
│   └── paths.yaml          # paths (relative to project root)
├── data/                   # data (git-ignored)
│   ├── raw/                # compressed IDATs
│   ├── processed/          # processed IDATs
│   ├── beta_values/        # beta-value matrices
│   ├── translated/         # CpGs with coordinates
│   ├── hilbert_curves/     # Hilbert images
│   └── reduced_features/   # top-N CpGs
├── models/
│   └── trained/            # trained models
├── notebooks/              # Jupyter notebooks
├── scripts/                # pipeline scripts
└── src/
    └── methylation_pipeline/   # reusable code
```

## Configuration

### `config/config.yaml` (example values; adapt to your study)
```yaml
preprocessing:
  array_type: "EPIC"                  # "450K" or "EPIC"
  normalization_method: "quantile"    # quantile, noob, funnorm
  filter_failed_probes: true
  detection_p_value: 0.01
  min_bead_count: 3

samplesheet:
  sample_prefix: "Glioma"             # change for your study
  default_group: "GBM"
  project: "TCGA"

feature_reduction:
  top_n_cpgs: 10000
  method: "variance"                  # variance, dmp, mutual_info

hilbert:
  level: 9
  image_size: 600                     # 600 or 2048
  channels: 3                         # 1 or 3

models:
  batch_size: 32
  epochs: 100
  learning_rate: 0.001
```

### `config/paths.yaml`
Paths are relative to the project root; you normally do not need to edit them. Optional external locations (`external.idat_source`, `external.backup`) can point to large storage.

## Notebooks

| Notebook | Model | Input | Task |
|---|---|---|---|
| `00_CustomCNN_PyTorch_FromScratch_3ch_3cls` | Custom CNN (332K parameters, from scratch) | 3-ch Hilbert | Brain tissue, 3 classes |
| `01_EfficientNetB0_PyTorch_FullFinetune_1ch_3cls` | EfficientNet-B0, full fine-tuning | 1-ch Hilbert | Brain tissue, 3 classes |
| `02_EfficientNetB4_PyTorch_FromScratch_1ch_3cls` | EfficientNet-B4, from scratch | 1-ch Hilbert, chr 1 | Brain tissue, 3 classes |
| `03_ConvNeXtTiny_PyTorch_FullFinetune_3ch_2cls` | ConvNeXt-Tiny, full fine-tuning | 3-ch Hilbert | Blood, glioma vs normal |
| `04_ConvNeXtTiny_PyTorch_ProgUnfreeze_3ch_2cls` | ConvNeXt-Tiny, progressive unfreezing | 3-ch Hilbert | Blood, glioma vs normal |
| `05_EfficientNetB0_PyTorch_ProgUnfreeze_1ch_3cls` | EfficientNet-B0, progressive unfreezing | 1-ch Hilbert | Brain tissue, 3 classes |
| `06_EfficientNetB4_PyTorch_ProgUnfreeze_1ch_3cls` | EfficientNet-B4, progressive unfreezing | 1-ch Hilbert, chr 1 | Brain tissue, 3 classes |
| `NN_entrenamiento_gradual` | Log of many EfficientNet-B0/B4 progressive-unfreezing runs | 1-ch Hilbert | Brain tissue, 3 classes |
| `04_DenseNet201_TensorFlow_3ch_3cls` | DenseNet201 (TensorFlow) | 3-ch Hilbert | Brain tissue, 3 classes |
| `RF_v5_feature_selection` | Random forest (mutual information) | β-values | Brain tissue, 3 classes |

> TODO: rename so numbering is unique (two notebooks start with `04_`) and add the XGBoost + Boruta + SHAP notebook used for the blood multiclass experiment.

Notebooks were developed on Google Colab. Set the data location with the `MAGEH_DATA_DIR` environment variable instead of hard-coded Drive paths:
```python
import os
from pathlib import Path
DATA_DIR = Path(os.environ.get("MAGEH_DATA_DIR", "data"))
```

**No performance figures are claimed in this README.** Test accuracy varies widely between training variants and test sets.

## Notes
1. **IDAT files:** place them in `data/raw/`.
2. **Disk space:** the pipeline generates large files; allow 5–10 GB in general.
3. **GPU:** recommended for training CNNs.

## Troubleshooting

### Docker
```bash
docker logs mageh_pipeline        # view container logs
docker-compose down               # restart the container
docker-compose up -d
```

### Local
```bash
./run.sh setup     # if config.yaml is not found
./run.sh clean     # remove temporary files
./run.sh help      # full help
```

## Data availability
No patient data are distributed here. Public datasets used (TODO: verify against final manifests):

- **Brain tissue, training:** GBM: E-MTAB-4969, TCGA-GBM, GSE60274, GSE109381, GSE128654, GSE123678. LGG: TCGA-LGG, GSE109381. Normal: GSE134379, GSE74193, GSE66351.
- **Brain tissue, external test:** GSE103659 (GBM), GSE175877 (LGG), GSE134379 (normal, independent fraction).
- **Blood (EPIC):** CPTAC, HCMI and GEO cohorts (see thesis, Table 3).

`data/split_manifest_TEMPLATE.csv` shows the format for the sample-level train/validation/test manifest that should accompany any reported result.

## Trained models
`models/trained/` held weights from earlier experiments. Large weight files are distributed separately on Zenodo (TODO: add DOI).

## Known limitations
- Validation accuracy is near 100% in most CNN runs while external test accuracy varies widely, so validation does not predict external performance.
- Blood experiments compare cfDNA from glioma patients with genomic DNA from healthy blood cells; the real test set is small (22 glioma samples), and an additional augmented test set is not independent evidence. Treat as exploratory.
- Automated end-to-end tests are not yet implemented.
- Not for clinical use.

## Citation
Cite the software through the DOI on Zenodo (TODO: add DOI badge) and see `CITATION.cff`. Preprint: TODO.

## Contributing
1. Fork the project
2. Create a branch (`git checkout -b feature/new-feature`)
3. Commit your changes (`git commit -am 'Add feature'`)
4. Push (`git push origin feature/new-feature`)
5. Open a Pull Request

## License
MIT. See [LICENSE](LICENSE).

## Acknowledgements
- Dr. Mario Enrique Zurita Ortega, thesis supervisor, Instituto de Biotecnología, UNAM.
- Dr. Alejandro Garciarrubio Granados, member of the tutorial committee, Instituto de Biotecnología, UNAM.
- Dr. David Valle García, member of the tutorial committee, CINVESTAV-IPN.
- The Instituto de Biotecnología (UNAM) and SECIHTI for graduate funding.
