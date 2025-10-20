# Script 09: Generación de curvas de Hilbert genómicas de 3 canales
# Convierte archivos traducidos a imágenes RGB con gradientes de color

library(HilbertCurve)
library(circlize)
library(grid)
library(jpeg)
library(yaml)

cat("\nGeneración de curvas de Hilbert (3 canales)\n")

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
output_folder <- file.path(base_dir, "data", "hilbert_curves", "3channel")

cat("\ndirectorio de entrada:", input_folder, "\n")
cat("directorio de salida:", output_folder, "\n")
cat("nivel de Hilbert:", hilbert_level, "\n")
cat("tamaño de imagen:", image_size, "x", image_size, "\n\n")

# crear directorio de salida
dir.create(output_folder, showWarnings = FALSE, recursive = TRUE)

# función para generar colores de gradiente RGB
generate_gradient_colors_rgb <- function(start_color, end_color, n_steps) {
  start_rgb <- col2rgb(start_color) / 255
  end_rgb <- col2rgb(end_color) / 255
  
  gradient_r <- seq(start_rgb[1], end_rgb[1], length.out = n_steps)
  gradient_g <- seq(start_rgb[2], end_rgb[2], length.out = n_steps)
  gradient_b <- seq(start_rgb[3], end_rgb[3], length.out = n_steps)
  
  return(data.frame(r = gradient_r, g = gradient_g, b = gradient_b))
}

# función para procesar archivo
process_file <- function(file_name) {
  df_gain <- read.table(file_name, header = TRUE, stringsAsFactors = FALSE)
  df_gain$type_numeric <- as.numeric(df_gain$type)
  
  if (any(is.na(df_gain$type_numeric))) {
    warning(paste("Se encontraron NAs en", basename(file_name)))
    df_gain <- df_gain[!is.na(df_gain$type_numeric), ]
  }
  
  color_palette <- colorRamp(c("blue", "deepskyblue", "lightblue", "white", 
                               "lightcoral", "tomato", "red"))
  
  normalized_palette <- color_palette(256) / 255
  
  breaks <- seq(0, 1, length.out = length(normalized_palette))
  col_scheme <- normalized_palette
  
  n_steps <- 100
  
  df_gain$highlight_hypo <- ifelse(df_gain$type_numeric < 0.1, 1, 0)
  df_gain$highlight_intermedio_1 <- ifelse(df_gain$type_numeric >= 0.1 & df_gain$type_numeric < 0.2, 1, 0)
  df_gain$highlight_intermedio_2 <- ifelse(df_gain$type_numeric >= 0.2 & df_gain$type_numeric < 0.3, 1, 0)
  df_gain$highlight_intermedio_3 <- ifelse(df_gain$type_numeric >= 0.3 & df_gain$type_numeric < 0.4, 1, 0)
  df_gain$highlight_intermedio_4 <- ifelse(df_gain$type_numeric >= 0.4 & df_gain$type_numeric < 0.5, 1, 0)
  df_gain$highlight_intermedio_5 <- ifelse(df_gain$type_numeric >= 0.5 & df_gain$type_numeric < 0.6, 1, 0)
  df_gain$highlight_intermedio_6 <- ifelse(df_gain$type_numeric >= 0.6 & df_gain$type_numeric < 0.7, 1, 0)
  df_gain$highlight_intermedio_7 <- ifelse(df_gain$type_numeric >= 0.7 & df_gain$type_numeric < 0.8, 1, 0)
  df_gain$highlight_hyper <- ifelse(df_gain$type_numeric >= 0.8 & df_gain$type_numeric <= 1.0, 1, 0)
  
  output_file_name <- paste0(output_folder, "/hilbert_3ch_", basename(file_name), ".jpeg")
  jpeg(output_file_name, width = image_size, height = image_size, quality = 100)
  
  grid.newpage()
  
  chr_list <- paste0("chr", chromosomes)
  hc <- GenomicHilbertCurve(chr = chr_list, level = hilbert_level, mode = "pixel")
  
  hc_plot <- hc_layer(hc, df_gain, grid_line = 0, grid_line_col = "grey",
                      overlay = function(r0, g0, b0, r, g, b, alpha) {
                        l <- !is_white(r0, g0, b0)
                        l_highlight_hypo <- df_gain$highlight_hypo == 1
                        l_highlight_hyper <- df_gain$highlight_hyper == 1
                        l_highlight_intermedio_1 <- df_gain$highlight_intermedio_1 == 1
                        l_highlight_intermedio_2 <- df_gain$highlight_intermedio_2 == 1
                        l_highlight_intermedio_3 <- df_gain$highlight_intermedio_3 == 1
                        l_highlight_intermedio_4 <- df_gain$highlight_intermedio_4 == 1
                        l_highlight_intermedio_5 <- df_gain$highlight_intermedio_5 == 1
                        l_highlight_intermedio_6 <- df_gain$highlight_intermedio_6 == 1
                        l_highlight_intermedio_7 <- df_gain$highlight_intermedio_7 == 1
                        
                        r[l] <- r0[l]
                        g[l] <- g0[l]
                        b[l] <- b0[l]
                        
                        r[l_highlight_hypo & !l_highlight_intermedio_1] <- 0
                        g[l_highlight_hypo & !l_highlight_intermedio_1] <- 0
                        b[l_highlight_hypo & !l_highlight_intermedio_1] <- 1
                        
                        r[l_highlight_hyper & !l_highlight_intermedio_2] <- 1
                        g[l_highlight_hyper & !l_highlight_intermedio_2] <- 0
                        b[l_highlight_hyper & !l_highlight_intermedio_2] <- 0
                        
                        colors_intermedio_1 <- generate_gradient_colors_rgb("#0015ff", "#0015ff", n_steps)
                        colors_intermedio_2 <- generate_gradient_colors_rgb("#4e5dfc", "#4e5dfc", n_steps)
                        colors_intermedio_3 <- generate_gradient_colors_rgb("#8b94f7", "#8b94f7", n_steps)
                        colors_intermedio_4 <- generate_gradient_colors_rgb("white", "white", n_steps)
                        colors_intermedio_5 <- generate_gradient_colors_rgb("#fad2d2", "#fad2d2", n_steps)
                        colors_intermedio_6 <- generate_gradient_colors_rgb("#f58282", "#f58282", n_steps)
                        colors_intermedio_7 <- generate_gradient_colors_rgb("#fa5f5f", "#fa5f5f", n_steps)
                        
                        r[l_highlight_intermedio_1] <- colors_intermedio_1$r
                        g[l_highlight_intermedio_1] <- colors_intermedio_1$g
                        b[l_highlight_intermedio_1] <- colors_intermedio_1$b
                        
                        r[l_highlight_intermedio_2] <- colors_intermedio_2$r
                        g[l_highlight_intermedio_2] <- colors_intermedio_2$g
                        b[l_highlight_intermedio_2] <- colors_intermedio_2$b
                        
                        r[l_highlight_intermedio_3] <- colors_intermedio_3$r
                        g[l_highlight_intermedio_3] <- colors_intermedio_3$g
                        b[l_highlight_intermedio_3] <- colors_intermedio_3$b
                        
                        r[l_highlight_intermedio_4] <- colors_intermedio_4$r
                        g[l_highlight_intermedio_4] <- colors_intermedio_4$g
                        b[l_highlight_intermedio_4] <- colors_intermedio_4$b
                        
                        r[l_highlight_intermedio_5] <- colors_intermedio_5$r
                        g[l_highlight_intermedio_5] <- colors_intermedio_5$g
                        b[l_highlight_intermedio_5] <- colors_intermedio_5$b
                        
                        r[l_highlight_intermedio_6] <- colors_intermedio_6$r
                        g[l_highlight_intermedio_6] <- colors_intermedio_6$g
                        b[l_highlight_intermedio_6] <- colors_intermedio_6$b
                        
                        r[l_highlight_intermedio_7] <- colors_intermedio_7$r
                        g[l_highlight_intermedio_7] <- colors_intermedio_7$g
                        b[l_highlight_intermedio_7] <- colors_intermedio_7$b
                        
                        list(r, g, b)
                      })
  
  print(hc_plot)
  dev.off()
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