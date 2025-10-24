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

cat("\nNormalización de data de EPIC\n")

config_path <- file.path("config", "config.yaml")
if (!file.exists(config_path)) {
  config_path <- file.path("config", "config.yaml.example")
  cat("Warning: config.yaml no encontrado, usando config.yaml.example\n")
}
config <- yaml::read_yaml(config_path)

base_dir <- getwd()
dataDirectory <- file.path(base_dir, "data", "processed")
samplesheetPath <- file.path(base_dir, "data", "samplesheet.csv")
outputDir <- file.path(base_dir, "data", "beta_values")

idat_files <- list.files(dataDirectory, pattern = "_Grn.idat$|_Red.idat$", recursive = TRUE, full.names = TRUE)
cat("Número de archivos idat encontrados:", length(idat_files), "\n")

targets <- read.csv(samplesheetPath, stringsAsFactors = FALSE)

targets$Basename <- file.path(dataDirectory, targets$Basename)

cat("Verificando consistencia de archivos idat\n")
idat_pairs <- paste0(targets$Basename, "_Grn.idat")
missing_files <- !file.exists(idat_pairs)
if (any(missing_files)) {
  cat("Archivos idat faltantes:\n")
  print(targets$Basename[missing_files])
  targets <- targets[!missing_files, ]
}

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

if (length(unique(idat_types)) > 1) {
  cat("Se detectaron múltiples tipos de arrays. Filtrando para mantener solo EPICv2 (1600101)\n")
  targets <- targets[idat_types == "1600101", ]
}

cat("Leyendo tipo de archivos idat\n")
rgSet <- read.metharray.exp(targets = targets, force = TRUE)
cat("Tipo de array detectado:", annotation(rgSet)["array"], "\n")

annoEPIC <- getAnnotation(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)

targets$ID <- paste(targets$Sample_Group, targets$Slide, sep = ".")
sampleNames(rgSet) <- targets$ID

detP <- detectionP(rgSet)
head(detP)

keep <- colMeans(detP) < 0.05
rgSet <- rgSet[, keep]
targets <- targets[keep, ]
detP <- detP[, keep]
dim(detP)

cat("Normalizando con preprocessIllumina (forzando 1 thread)\n")
mSetSq <- preprocessIllumina(rgSet)

mSetSq <- mapToGenome(mSetSq) # preprocessIllumina devuelve un MethylSet, se debe pasar a GenomicMethylSet, a diferencia de preprocessQuantile

cat("Clase del objeto normalizado:", class(mSetSq), "\n")

detP <- detP[match(featureNames(mSetSq), rownames(detP)), ]

keep <- rowSums(detP < 0.01) == ncol(mSetSq)
table(keep)
mSetSqFlt <- mSetSq[keep, ]

keep <- !(featureNames(mSetSqFlt) %in% annoEPIC$Name[annoEPIC$chr %in% c("chrX", "chrY")])
table(keep)
mSetSqFlt <- mSetSqFlt[keep, ]

mSetSqFlt <- dropLociWithSnps(mSetSqFlt)

mSetSqFlt <- maxprobes::dropXreactiveLoci(mSetSqFlt)

mVals <- getM(mSetSqFlt)
bVals <- getBeta(mSetSqFlt)

write.table(bVals, file.path(outputDir, "beta_matrix_epic.txt"), sep = "\t", quote = FALSE)

pdf(file.path(outputDir, "QC_plots_after_filtering.pdf"))
densityPlot(bVals, sampGroups = targets$Sample_Group, main = "Beta values")
densityPlot(mVals, sampGroups = targets$Sample_Group, main = "M-values")
dev.off()

save(mSetSqFlt, file = file.path(outputDir, "filtered_methylation_data.RData"))

processed_data <- list(
  bVals = bVals,
  mVals = mVals,
  targets = targets,
  annoEPIC = annoEPIC,
  mSetSqFlt = mSetSqFlt
)

study_name <- unique(targets$Project)[1]
output_rds <- file.path(outputDir, paste0(study_name, "_processed_data.rds"))

saveRDS(processed_data, file = output_rds)

cat("Datos procesados guardados en:", output_rds, "\n")
cat(" (Opcional) ejecutar el script de análisis DMP después\n")