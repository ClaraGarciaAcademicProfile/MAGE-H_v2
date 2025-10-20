# Script 03: Normalización de datos 450K con minfi
# Procesa archivos idat y genera matriz de beta values

library(knitr)
library(limma)
library(minfi)
library(IlluminaHumanMethylation450kanno.ilmn12.hg19)
library(IlluminaHumanMethylation450kmanifest)
library(RColorBrewer)
library(missMethyl)
library(minfiData)
library(Gviz)
library(DMRcate)
library(stringr)
library(yaml)

cat("\nNormalización de data de 450K\n")

# cargar configuración del yaml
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

cat("\nPath de la data:", dataDirectory, "\n")
cat("Path del samplesheet:", samplesheetPath, "\n")
cat(paste(list.files(dataDirectory, recursive = TRUE), collapse="\n"), "\n")

# verificar que el archivo samplesheet existe
if (!file.exists(samplesheetPath)) {
  stop("samplesheet.csv no encontrado en el directorio especificado.")
} else {
  cat("samplesheet.csv encontrado.\n")
}

# leer el archivo samplesheet
targets <- read.metharray.sheet(dirname(samplesheetPath), pattern = basename(samplesheetPath))
if (nrow(targets) == 0) {
  stop("No se encontró contenido en el archivo samplesheet.csv")
}
print(targets)

# crear columna 'Basename' para las rutas de los archivos .idat
targets$Basename <- file.path(dataDirectory, paste(targets$Slide, targets$Array, sep = "_"))
print(targets)

# excluir muestras con Basename incorrecto o vacío
invalid_basename <- targets$Basename == "" | is.na(targets$Basename)
if (any(invalid_basename)) {
  cat("Muestras con basename inválido serán excluidas:\n")
  print(targets[invalid_basename, ])
  targets <- targets[!invalid_basename, ]
}

# verificar que los archivos idat existen y excluir muestras si no existen
missing_files <- sapply(targets$Basename, function(x) {
  !file.exists(paste0(x, "_Grn.idat")) | !file.exists(paste0(x, "_Red.idat"))
})
if (any(missing_files)) {
  cat("Muestras con archivos idat faltantes serán excluidas:\n")
  print(targets[missing_files, ])
  targets <- targets[!missing_files, ]
}

# obtener la anotación 450k
ann450k <- getAnnotation(IlluminaHumanMethylation450kanno.ilmn12.hg19)
head(ann450k)

# leer los datos crudos de los archivos idat
rgSet <- read.metharray.exp(targets = targets)
rgSet

# asignar nombres descriptivos a las muestras
targets$ID <- paste(targets$Sample_Group, targets$Slide, sep = ".")
sampleNames(rgSet) <- targets$ID
rgSet

# calcular los valores de detección p
detP <- detectionP(rgSet)
head(detP)

# guardar los valores de detección p en un archivo
write.table(detP, file.path(outputDir, "detP.txt"), sep = "\t", quote = FALSE)

# generar un reporte de control de calidad (QC)
qcReport(rgSet, sampNames = targets$ID, sampGroups = targets$Sample_Group, 
         pdf = file.path(outputDir, "qcReport_before.pdf"))

# eliminar muestras de mala calidad basadas en valores de detección p
keep <- colMeans(detP) < 0.05
rgSet <- rgSet[, keep]
targets <- targets[keep, ]
detP <- detP[, keep]
dim(detP)

# normalizar los datos; esto resulta en un objeto GenomicRatioSet
mSetSq <- preprocessFunnorm(rgSet)
mSetRaw <- preprocessRaw(rgSet)

# asegurarse de que las sondas estén en el mismo orden en los objetos mSetSq y detP
detP <- detP[match(featureNames(mSetSq), rownames(detP)), ]

# eliminar sondas fallidas
keep <- rowSums(detP < 0.01) == ncol(mSetSq)
table(keep)
mSetSqFlt <- mSetSq[keep, ]
mSetSqFlt

# eliminar sondas en cromosomas sexuales
keep <- !(featureNames(mSetSqFlt) %in% ann450k$Name[ann450k$chr %in% c("chrX", "chrY")])
table(keep)
mSetSqFlt <- mSetSqFlt[keep, ]

# eliminar sondas con SNPs en el sitio CpG
mSetSqFlt <- dropLociWithSnps(mSetSqFlt)
mSetSqFlt

# excluir sondas reactivas cruzadas
xreactive_file <- file.path(dataDirectory, "48639-non-specific-probes-Illumina450k.csv")
if (file.exists(xreactive_file)) {
  xReactiveProbes <- read.csv(file = xreactive_file, stringsAsFactors = FALSE)
  keep <- !(featureNames(mSetSqFlt) %in% xReactiveProbes$TargetID)
  table(keep)
  mSetSqFlt <- mSetSqFlt[keep, ]
} else {
  cat("Warning: no se encontró archivo de sondas reactivas cruzadas en", xreactive_file, "\n")
}

# calcular valores M
mVals <- getM(mSetSqFlt)
head(mVals[, 1:5])

# calcular valores beta
bVals <- getBeta(mSetSqFlt)
head(bVals[, 1:5])

# guardar matriz de beta values (txt)
write.table(bVals, file.path(outputDir, "bVals.txt"), sep = "\t", quote = FALSE)
cat("\nProceso completado\n")