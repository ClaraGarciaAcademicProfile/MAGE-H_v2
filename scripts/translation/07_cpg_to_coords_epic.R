# Script 07: Traducción de CpGs a coordenadas genómicas para EPIC
# Convierte archivos individuales de CpGs a coordenadas usando anotación de Illumina

library(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)
library(yaml)

cat("\nTraducción CpG a coordenadas (EPIC)\n")

# cargar configuración
config_path <- file.path("config", "config.yaml")
if (!file.exists(config_path)) {
  config_path <- file.path("config", "config.yaml.example")
}
config <- yaml::read_yaml(config_path)

# definir rutas
base_dir <- getwd()
input_dir <- file.path(base_dir, "data", "beta_values_per_sample")
output_dir <- file.path(base_dir, "data", "translated")

cat("\nDirectorio de entrada:", input_dir, "\n")
cat("Directorio de salida:", output_dir, "\n\n")

# crear directorio de salida
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

# obtener anotación de EPIC
cat("Cargando anotación de EPIC\n")
anno <- getAnnotation(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)

# crear diccionario de traducción
translation_dict <- data.frame(
  cpg = rownames(anno),
  chr = anno$chr,
  start = anno$pos,
  end = anno$pos,
  stringsAsFactors = FALSE
)

# filtrar solo cromosomas autosómicos
valid_chr <- paste0("chr", c(1:22))
translation_dict <- translation_dict[translation_dict$chr %in% valid_chr, ]

cat("CpGs en diccionario:", nrow(translation_dict), "\n\n")

# procesar archivos
input_files <- list.files(input_dir, pattern = "\\.txt$", full.names = TRUE)

if (length(input_files) == 0) {
  stop("Error: No se encontraron archivos .txt en ", input_dir)
}

cat("Archivos a procesar:", length(input_files), "\n\n")

process_file <- function(input_file, translation_dict, output_dir) {
  file_name <- basename(input_file)
  cat("Procesando:", file_name, "\n")

  data <- read.table(input_file, header = FALSE, stringsAsFactors = FALSE)
  colnames(data) <- c("cpg", "beta_value")

  if (nrow(data) == 0) {
    cat("  Warning: Archivo vacío, saltando\n")
    return(NULL)
  }

  idx <- match(data$cpg, translation_dict$cpg)
  valid_idx <- !is.na(idx)

  if (sum(valid_idx) == 0) {
    cat("  Warning: No se encontraron coordenadas, saltando\n")
    return(NULL)
  }

  matched_rows <- translation_dict[idx[valid_idx], ]
  output_data <- data.frame(
    chr = matched_rows$chr,
    start = matched_rows$start,
    end = matched_rows$end,
    id = matched_rows$cpg,
    type = data$beta_value[valid_idx],
    stringsAsFactors = FALSE
  )

  # ordenar por cromosoma y posición
  chr_num <- as.numeric(gsub("chr", "", output_data$chr))
  output_data <- output_data[order(chr_num, output_data$start), ]

  # guardar
  output_file <- file.path(output_dir, file_name)
  write.table(output_data,
    file = output_file, sep = "\t",
    quote = FALSE, row.names = FALSE, col.names = TRUE
  )

  cat("  Traducido:", nrow(output_data), "CpGs\n")
  return(nrow(output_data))
}
# procesar todos los archivos
total_processed <- 0
for (file in input_files) {
  result <- process_file(file, translation_dict, output_dir)
  if (!is.null(result)) {
    total_processed <- total_processed + 1
  }
}

cat("\nArchivos procesados:", total_processed, "\n")
cat("Ubicación:", output_dir, "\n\n")
