cat("\nInstalacion de paquetes\n")

# instalar BiocManager si no esta
if (!requireNamespace("BiocManager", quietly = TRUE)) {
  install.packages("BiocManager")
}

# librerías CRAN
cran_packages <- c(
  "yaml",
  "jsonlite",
  "knitr",
  "stringr",
  "RColorBrewer"
)

# librerías de Bioconductor
bioc_packages <- c(
  "limma",
  "minfi",
  "IlluminaHumanMethylationEPICanno.ilm10b4.hg19",
  "IlluminaHumanMethylationEPICmanifest",
  "missMethyl",
  "Gviz",
  "DMRcate",
  "illuminaio"
)

# Instalar librerías CRAN
cat("Instalando paquetes CRAN\n\n")
for (pkg in cran_packages) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    cat("Instalando", pkg, "...\n")
    install.packages(pkg, repos = "https://cloud.r-project.org")
    cat("OK\n\n")
  } else {
    cat(pkg, "ya instalado\n\n")
  }
}

# Instalar librerías Bioconductor
cat("Instalando paquetes Bioconductor\n\n")
BiocManager::install(bioc_packages, update = FALSE, ask = FALSE)

# Instalar maxprobes desde github
cat("\ninstalando maxprobes desde github\n")
if (!requireNamespace("devtools", quietly = TRUE)) {
  install.packages("devtools")
}

devtools::install_github("markgene/maxprobes",
  dependencies = FALSE,
  upgrade = "never",
  force = TRUE
)

# Guardar snapshot
cat("\nguardando snapshot de versiones...\n")
options(renv.config.dependencies.limit = Inf)
renv::snapshot(prompt = FALSE, force = TRUE)

cat("\nInstalacion completada\n")
