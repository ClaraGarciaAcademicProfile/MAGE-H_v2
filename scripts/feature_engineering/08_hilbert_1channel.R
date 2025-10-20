# Script 08: Generación de curvas de Hilbert genómicas de 1 canal
# Convierte archivos traducidos a imágenes en escala de grises

library(HilbertCurve)
library(circlize)
library(grid)
library(EBImage)
library(yaml)

cat("\nGeneración de curvas de Hilbert (1 canal)\n")

# cargar configuración
config_path <- file.path("config", "config.yaml")
if (!file.exists(config_path)) {
  config_path <- file.path("config", "config.yaml.example")
}
config <- yaml::read_yaml(config_path)

# obtener parámetros
hilbert_level <- config$hilbert$level
image_size <- config$hilbert$image_size
chromosomes <- config$hilbert$chromosomes

# definir rutas
base_dir <- getwd()
input_folder <- file.path(base_dir, "data", "translated")
output_folder <- file.path(base_dir, "data", "hilbert_curves", "1channel")

cat("\ndirectorio de entrada:", input_folder, "\n")
cat("directorio de salida:", output_folder, "\n")
cat("nivel de Hilbert:", hilbert_level, "\n")
cat("tamaño de imagen:", image_size, "x", image_size, "\n\n")

# crear directorio de salida
dir.create(output_folder, showWarnings = FALSE, recursive = TRUE)

# función para procesar archivo
process_file <- function(file_name) {
  # Leer archivo de entrada
  df_gain <- read.table(file_name, header = TRUE, stringsAsFactors = FALSE)
  
  # convertir tipo a numérico
  df_gain$type_numeric <- as.numeric(df_gain$type)
  
  # filtrar valores NA
  df_gain <- df_gain[!is.na(df_gain$type_numeric), ]
  
  # escalar type_numeric (0 a 1) a gradiente de escala de grises
  # usar transformación no lineal para enfatizar valores de rango medio
  df_gain$gray <- 0.7 * (1 - (df_gain$type_numeric)^1.5)
  
  # Limitar valores de gris a [0,1] para manejar valores negativos y asegurar rango válido
  df_gain$gray <- pmax(0, pmin(1, df_gain$gray))
  
  # generar nombre de archivo de salida (PNG)
  output_file_name <- paste0(output_folder, "/hilbert_1ch_", 
                            tools::file_path_sans_ext(basename(file_name)), ".png")
  
  # crear archivo PNG temporal
  temp_file <- paste0(tempfile(), ".png")
  png(temp_file, width = image_size, height = image_size)
  
  # crear curva de Hilbert
  grid.newpage()
  chr_list <- paste0("chr", chromosomes)
  hc <- GenomicHilbertCurve(chr = chr_list, level = hilbert_level, mode = "pixel")
  
  # generar curva de Hilbert con valores de escala de grises
  hc_layer(hc, df_gain, grid_line = 0, grid_line_col = "grey",
           overlay = function(r0, g0, b0, r, g, b, alpha) {
             gray_value <- df_gain$gray
             # Asegurar que gray_value está dentro de [0,1] (redundante pero agregado por seguridad)
             gray_value <- pmax(0, pmin(1, gray_value))
             # Retornar el mismo valor de gris para r, g, b para simular escala de grises
             r <- gray_value
             g <- gray_value
             b <- gray_value
             list(r, g, b)
           })
  
  # cerrar dispositivo temporal
  dev.off()
  
  # Leer imagen temporal y convertir a 1 canal
  temp_img <- readImage(temp_file)
  img <- channel(temp_img, "gray")  # Convertir a escala de grises de 1 canal verdadero
  
  # normalizar para asegurar rango de escala de grises adecuado
  img <- normalize(img)
  
  # guardar imagen como PNG de 1 canal
  writeImage(img, output_file_name, type = "png")
  
  # Limpiar archivo temporal
  unlink(temp_file)
}

# procesar todos los archivos .txt en la carpeta de entrada
txt_files <- list.files(path = input_folder, pattern = "\\.txt$", full.names = TRUE)

if (length(txt_files) == 0) {
  stop("Error: No se encontraron archivos .txt en ", input_folder)
}

cat("Archivos a procesar:", length(txt_files), "\n\n")

for (file in txt_files) {
  cat("Procesando:", basename(file), "\n")
  process_file(file)
}

cat("\nProceso completado")
cat("\nImágenes creadas en:", output_folder, "\n\n")