# Script de instalación de paquetes R
# Este script instala renv y restaura el entorno desde renv.lock

cat("\nInstalacion de paquetes R desde snapshot\n")

# verificar si renv.lock existe
if (!file.exists("renv.lock")) {
  cat("Error: No se encontro renv.lock\n")
  cat("Este archivo contiene las versiones exactas de todos los paquetes\n")
  stop("Por favor, asegurate de tener renv.lock en el directorio raiz del proyecto")
}

# instalar renv si no esta instalado
if (!requireNamespace("renv", quietly = TRUE)) {
  cat("Instalando renv...\n")
  install.packages("renv", repos = "https://cloud.r-project.org")
  cat("renv instalado\n\n")
} else {
  cat("renv ya instalado\n\n")
}

# restaurar entorno desde renv.lock
cat("Restaurando entorno desde renv.lock\n")
cat("Esto puede tomar tiempo significativo, dependiendo de tu conexion\n\n")

renv::restore(prompt = FALSE)

cat("\nInstalacion completada\n")
cat("Todos los paquetes instalados desde renv.lock\n")