# Script 04: Normalización de datos EPIC con minfi
# Procesa archivos idat y genera matriz de beta values

Sys.setenv(OMP_NUM_THREADS = 1)
Sys.setenv(OPENBLAS_NUM_THREADS = 1)
Sys.setenv(MKL_NUM_THREADS = 1)
Sys.setenv(GOTO_NUM_THREADS = 1)
Sys.setenv(OMP_THREAD_LIMIT = 1)

library(RhpcBLASctl)
blas_set_num_threads(1)
omp_set_num_threads(1)

library(knitr)
library(limma)
library(minfi)
library(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)
library(IlluminaHumanMethylationEPICmanifest)
library(RColorBrewer)
library(missMethyl)
library(Gviz)
library(DMRcate)
library(stringr)
library(maxprobes)
library(illuminaio)
library(yaml)

library(BiocParallel)
register(SerialParam())

cat("\nNormalización de data de EPIC\n")

# cargar configuración
config_path <- file.path("config", "config.yaml")
if (!file.exists(config_path)) {
  config_path <- file.path("config", "config.yaml.example")
  cat("Warning: config.yaml no encontrado, usando config.yaml.example\n")
}
config <- yaml::read_yaml(config_path)

# definir rutas
base_dir <- getwd()
dataDirectory <- file.path(base_dir, "data", "processed")
samplesheetPath <- file.path(base_dir, "data", "samplesheet.csv")
outputDir <- file.path(base_dir, "data", "beta_values")

# verificación de archivos idat
idat_files <- list.files(dataDirectory, pattern = "_Grn.idat$|_Red.idat$", recursive = TRUE, full.names = TRUE)
cat("Número de archivos idat encontrados:", length(idat_files), "\n")

# leer el SampleSheet
targets <- read.csv(samplesheetPath, stringsAsFactors = FALSE)

# actualizar Basename con la ruta completa
targets$Basename <- file.path(dataDirectory, targets$Basename)

# verificación adicional de archivos idat
cat("Verificando consistencia de archivos idat\n")
idat_pairs <- paste0(targets$Basename, "_Grn.idat")
missing_files <- !file.exists(idat_pairs)
if (any(missing_files)) {
  cat("Archivos idat faltantes:\n")
  print(targets$Basename[missing_files])
  targets <- targets[!missing_files, ]
}

# detectar y manejar múltiples tipos de arrays
detect_array_types <- function(basenames) {
  types <- sapply(basenames, function(x) {
    grn_file <- paste0(x, "_Grn.idat")
    if (file.exists(grn_file)) {
      idat <- illuminaio::readIDAT(grn_file)
      return(idat$MidBlock[1])
    }
    return(NA)
  })
  return(types)
}

idat_types <- detect_array_types(targets$Basename)
cat("Tipos de array detectados:\n")
print(table(idat_types))

# filtrar para mantener solo EPICv2 (1600101)
if (length(unique(idat_types)) > 1) {
  cat("Se detectaron múltiples tipos de arrays. Filtrando para mantener solo EPICv2 (1600101)\n")
  targets <- targets[idat_types == "1600101", ]
}

# leer los datos crudos
cat("Leyendo tipo de archivos idat\n")
rgSet <- read.metharray.exp(targets = targets, force = TRUE)
cat("Tipo de array detectado:", annotation(rgSet)["array"], "\n")

# obtener la anotación EPIC
annoEPIC <- getAnnotation(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)

# asignar nombres descriptivos a las muestras
targets$ID <- paste(targets$Sample_Group, targets$Slide, sep = ".")
sampleNames(rgSet) <- targets$ID

# calcular los valores de detección p
detP <- detectionP(rgSet)
head(detP)

# eliminar muestras de mala calidad basadas en valores de detección p
keep <- colMeans(detP) < 0.05
rgSet <- rgSet[, keep]
targets <- targets[keep, ]
detP <- detP[, keep]
dim(detP)

# normalizar los datos con preprocessFunnorm
cat("Normalizando con preprocessFunnorm\n")
mSetSq <- preprocessFunnorm(rgSet)

# verificar que es GenomicRatioSet
cat("Clase del objeto normalizado:", class(mSetSq), "\n")

# asegurarse de que las sondas estén en el mismo orden
detP <- detP[match(featureNames(mSetSq), rownames(detP)), ]

# eliminar sondas fallidas
keep <- rowSums(detP < 0.01) == ncol(mSetSq)
table(keep)
mSetSqFlt <- mSetSq[keep, ]

# eliminar sondas en cromosomas sexuales
keep <- !(featureNames(mSetSqFlt) %in% annoEPIC$Name[annoEPIC$chr %in% c("chrX", "chrY")])
table(keep)
mSetSqFlt <- mSetSqFlt[keep, ]

# eliminar sondas con SNPs
mSetSqFlt <- dropLociWithSnps(mSetSqFlt)

# filtrado de sondas reactivas cruzadas
mSetSqFlt <- maxprobes::dropXreactiveLoci(mSetSqFlt)

# calcular valores M y Beta
mVals <- getM(mSetSqFlt)
bVals <- getBeta(mSetSqFlt)

# guardar resultados
write.table(bVals, file.path(outputDir, "beta_matrix_epic.txt"), sep = "\t", quote = FALSE)

# gráficos de control de calidad
pdf(file.path(outputDir, "QC_plots_after_filtering.pdf"))
densityPlot(bVals, sampGroups = targets$Sample_Group, main = "Beta values")
densityPlot(mVals, sampGroups = targets$Sample_Group, main = "M-values")
dev.off()

# guardar objeto final
save(mSetSqFlt, file = file.path(outputDir, "filtered_methylation_data.RData"))

# guardar metadatos y datos procesados en formato RDS para el análisis DMP posterior
processed_data <- list(
  bVals = bVals,
  mVals = mVals,
  targets = targets,
  annoEPIC = annoEPIC,
  mSetSqFlt = mSetSqFlt
)

# nombre del archivo de salida incluyendo el proyecto
study_name <- unique(targets$Project)[1]
output_rds <- file.path(outputDir, paste0(study_name, "_processed_data.rds"))

# guardar todos los datos necesarios
saveRDS(processed_data, file = output_rds)

cat("Datos procesados guardados en:", output_rds, "\n")
cat(" (Opcional) ejecutar el script de análisis DMP después\n")
