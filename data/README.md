# Directorio de Datos

Este directorio (data) contiene todos los datos generados por el pipeline de análisis de metilación.

## Estructura de Directorios

```
data/
├── raw/                        # archivos IDAT comprimidos (entrada)
├── processed/                  # archivos IDAT descomprimidos
├── beta_values/               # matrices de valores beta normalizados
├── beta_values_per_sample/    # archivos individuales por muestra
├── translated/                # CpGs traducidos a coordenadas genómicas
├── hilbert_curves/            # imágenes de curvas de Hilbert
│   ├── 1channel/             # imágenes en escala de grises
│   └── 3channel/             # imágenes RGB
└── reduced_features/          # datos con features reducidos
```

## Descripción de Carpetas

### raw/
Coloca aquí tus archivos IDAT originales (comprimidos o no). El script `01_decompress.py` procesará estos archivos.

Formatos aceptados:
- `.idat`
- `.idat.gz`
- `.tar.gz`
- `.tar`

### processed/
Contiene archivos IDAT descomprimidos y organizados. No edites estos archivos manualmente.

### beta_values/
Contiene las matrices de valores beta normalizados y archivos relacionados:
- `beta_matrix_[450k|epic].txt` - Matriz principal de valores beta
- `mVals_[450k|epic].txt` - Valores M para análisis estadístico
- `detP_[450k|epic].txt` - p-values de detección
- `qcReport_[450k|epic].pdf` - reporte de control de calidad
- `GBM_specific_probes.txt` - lista de CpGs específicos de GBM (si aplica)

### beta_values_per_sample/
Un archivo por muestra con formato:
```
cpg	beta_value
cg00000029	0.123
cg00000108	0.456
```

### translated/
Archivos con coordenadas genómicas para cada muestra:
```
chr	start	end	id	type
chr1	15865	15865	cg00000029	0.123
```

### hilbert_curves/
Imágenes generadas de curvas de Hilbert genómicas:
- `1channel/` - Imágenes PNG en escala de grises (para CNNs)
- `3channel/` - Imágenes JPEG RGB con gradiente de color (para CNNs)

### reduced_features/
Archivos con features reducidos (top N CpGs) para modelos de machine learning.

## Notas Importantes

- Los archivos en estas carpetas pueden ser muy grandes (varios GB)
- Estos directorios están en `.gitignore` para evitar subirlos a GitHub
- Haz respaldos regulares de tus datos procesados
- Los archivos IDAT originales deben mantenerse en `raw/`

## Gestión de Espacio

Para liberar espacio en disco:

1. Elimina archivos intermedios después de completar el pipeline:
```bash
rm -rf data/beta_values_per_sample/*
rm -rf data/translated/*
```

2. Comprime datos antiguos:
```bash
tar -czf backup_data.tar.gz data/beta_values/
```

3. Mueve datos procesados a almacenamiento externo si es necesario