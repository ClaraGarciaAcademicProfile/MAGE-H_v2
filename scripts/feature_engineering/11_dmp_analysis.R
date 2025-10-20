# Script 11: Análisis de posiciones metiladas diferencialmente (DMPs)
# Identifica CpGs específicos de GBM vs otros tipos de cáncer

library(limma)
library(sva)
library(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)
library(yaml)

cat("\nAnálisis de DMPs específicos de GBM\n")
cat(paste(rep("-", 60), collapse=""), "\n")

# Cargar configuración
config_path <- file.path("config", "config.yaml")
if (!file.exists(config_path)) {
  config_path <- file.path("config", "config.yaml.example")
}
config <- yaml::read_yaml(config_path)

# Definir rutas
base_dir <- getwd()
beta_dir <- file.path(base_dir, "data", "beta_values")
output_dir <- beta_dir

cat("\nDirectorio de datos:", beta_dir, "\n")
cat("Directorio de salida:", output_dir, "\n\n")

# 1. Función para cargar datos procesados
load_processed_data <- function() {
  processed_files <- list.files(beta_dir, pattern = "_processed_data.rds$", full.names = TRUE)
  
  if (length(processed_files) == 0) {
    stop("No se encontraron archivos procesados en ", beta_dir)
  }
  
  cat("Archivos encontrados:", paste(basename(processed_files), collapse = ", "), "\n")
  
  all_data <- lapply(processed_files, function(x) {
    tryCatch({
      data <- readRDS(x)
      if (!all(c("bVals", "targets") %in% names(data))) {
        stop("Estructura incorrecta en ", basename(x), ": debe contener 'bVals' y 'targets'")
      }
      if (!"Sample_Group" %in% colnames(data$targets)) {
        stop("Columna 'Sample_Group' no encontrada en targets de ", basename(x))
      }
      if (!"Project" %in% colnames(data$targets)) {
        stop("Columna 'Project' no encontrada en targets de ", basename(x))
      }
      cat("Cargado", basename(x), "con", nrow(data$targets), "muestras y",
              nrow(data$bVals), "sondas. Grupos:",
              paste(unique(data$targets$Sample_Group), collapse = ", "), "\n")
      data
    }, error = function(e) {
      warning("Error al cargar ", basename(x), ": ", e$message)
      NULL
    })
  })
  
  all_data <- all_data[!sapply(all_data, is.null)]
  if (length(all_data) == 0) stop("No se pudo cargar ningún archivo válido")
  
  names(all_data) <- sapply(all_data, function(x) unique(x$targets$Project)[1])
  cat("Estudios cargados:", paste(names(all_data), collapse = ", "), "\n")
  return(all_data)
}

# 2. Función para combinar estudios
combine_studies <- function(all_data) {
  probe_list <- lapply(all_data, function(x) rownames(x$bVals))
  common_probes <- Reduce(intersect, probe_list)
  rm(probe_list)
  
  if (length(common_probes) == 0) stop("No hay sondas comunes entre estudios")
  cat("Sondas comunes identificadas:", length(common_probes), "\n")
  
  combined_bVals <- matrix(nrow = length(common_probes), ncol = 0)
  combined_targets <- data.frame()
  
  for (i in seq_along(all_data)) {
    study_name <- names(all_data)[i]
    study_data <- all_data[[i]]
    
    bvals <- study_data$bVals[common_probes, , drop = FALSE]
    colnames(bvals) <- paste(study_name, colnames(bvals), sep = "|")
    
    combined_bVals <- cbind(combined_bVals, bvals)
    combined_targets <- rbind(combined_targets, study_data$targets)
    cat("Combinado estudio", study_name, "con", nrow(study_data$targets), "muestras\n")
    rm(bvals)
    gc()
  }
  
  if (nrow(combined_targets) == 0) stop("No se combinaron muestras")
  rownames(combined_targets) <- colnames(combined_bVals)
  cat("Total de muestras combinadas:", nrow(combined_targets), "\n")
  cat("Distribución inicial de grupos:", paste(table(combined_targets$Sample_Group), collapse = ", "), "\n")
  return(list(bVals = combined_bVals, targets = combined_targets))
}

# 3 Función para análisis DMP específico de GBM
perform_gbm_specific_analysis <- function(combined_data) {
  bVals <- combined_data$bVals
  targets <- combined_data$targets
  
  cat("\nValidando datos de entrada...\n")
  if (any(is.na(bVals))) {
    cat("Advertencia: Se encontraron", sum(is.na(bVals)), "valores NA en bVals\n")
    bVals[is.na(bVals)] <- mean(bVals, na.rm = TRUE)
  }
  if (any(is.infinite(bVals))) {
    cat("Advertencia: Se encontraron valores infinitos en bVals\n")
    bVals[is.infinite(bVals)] <- NA
    bVals[is.na(bVals)] <- mean(bVals, na.rm = TRUE)
  }
  if (any(bVals < 0 | bVals > 1)) {
    cat("Advertencia: Se encontraron", sum(bVals < 0 | bVals > 1), 
            "valores fuera del rango [0,1] en bVals\n")
    bVals[bVals < 0] <- 0
    bVals[bVals > 1] <- 1
  }
  
  cat("\nUsando Sample_Group como factor para el análisis...\n")
  valid_groups <- unique(targets$Sample_Group)
  targets$Sample_Group <- factor(targets$Sample_Group, levels = valid_groups)
  
  cat("\nDistribución inicial de grupos (Sample_Group):\n")
  print(table(targets$Sample_Group))
  
  targets <- targets[targets$Sample_Group %in% valid_groups, ]
  bVals <- bVals[, rownames(targets), drop = FALSE]
  
  targets$Sample_Group <- droplevels(targets$Sample_Group)
  
  group_counts <- table(targets$Sample_Group)
  cat("\nDistribución de grupos después de filtrado:\n")
  print(group_counts)
  
  if (!"GBM" %in% names(group_counts) || group_counts["GBM"] == 0) {
    stop("Se requieren muestras de GBM para el análisis")
  }
  
  targets$Study <- factor(sapply(strsplit(colnames(bVals), "\\|"), `[`, 1))
  
  cat("\nDistribución de Sample_Group por Study:\n")
  print(table(targets$Study, targets$Sample_Group))
  
  design <- model.matrix(~ 0 + Sample_Group, data = targets)
  colnames(design) <- levels(targets$Sample_Group)
  
  corrected_bVals <- bVals
  if (length(unique(targets$Study)) > 1) {
    cat("\nMúltiples estudios detectados. Intentando aplicar ComBat \n")
    batch_group_table <- table(targets$Study, targets$Sample_Group)
    is_confounded <- any(apply(batch_group_table, 1, function(row) sum(row > 0) == 1))
    
    if (is_confounded) {
      cat("No se puede aplicar ComBat. Procediendo sin corrección de batch effects.\n")
    } else {
      chunk_size <- 5000
      chunks <- split(seq_len(nrow(bVals)), ceiling(seq_len(nrow(bVals))/chunk_size))
      
      corrected_bVals <- matrix(nrow = nrow(bVals), ncol = ncol(bVals))
      rownames(corrected_bVals) <- rownames(bVals)
      colnames(corrected_bVals) <- colnames(bVals)
      
      for (i in seq_along(chunks)) {
        chunk <- chunks[[i]]
        cat("Procesando chunk", i, "de", length(chunks), "\n")
        
        corrected_bVals[chunk, ] <- tryCatch({
          ComBat(
            dat = bVals[chunk, ],
            batch = targets$Study,
            mod = design,
            par.prior = TRUE,
            mean.only = TRUE
          )
        }, error = function(e) {
          cat("Error en ComBat para chunk", i, ":", e$message, "\n")
          cat("Usando valores sin corregir para este chunk.\n")
          bVals[chunk, ]
        })
        gc()
      }
    }
  } else {
    cat("\nSolo un estudio detectado. No se aplica corrección de batch effects.\n")
  }
  
  rm(bVals)
  gc()
  
  cat("Ajustando modelo lineal con limma\n")
  fit <- tryCatch({
    lmFit(corrected_bVals, design)
  }, error = function(e) {
    stop("Error en lmFit: ", e$message)
  })
  fit <- tryCatch({
    eBayes(fit)
  }, error = function(e) {
    stop("Error en eBayes: ", e$message)
  })
  
  cat("Coeficientes estimados:\n")
  print(colnames(fit$coefficients))
  
  other_groups <- setdiff(levels(targets$Sample_Group), "GBM")
  comparisons <- lapply(other_groups, function(group) {
    makeContrasts(
      contrasts = paste0("GBM - ", group),
      levels = design
    )
  })
  names(comparisons) <- paste0("GBM_vs_", other_groups)
  
  results <- lapply(names(comparisons), function(comp_name) {
    cat("Procesando", comp_name, "...\n")
    contrast <- comparisons[[comp_name]]
    fit_comp <- tryCatch({
      contrasts.fit(fit, contrast)
    }, error = function(e) {
      cat("Error en contrasts.fit para", comp_name, ":", e$message, "\n")
      return(NULL)
    })
    if (!is.null(fit_comp)) {
      fit_comp <- tryCatch({
        eBayes(fit_comp)
      }, error = function(e) {
        cat("Error en eBayes para", comp_name, ":", e$message, "\n")
        return(NULL)
      })
    }
    if (!is.null(fit_comp)) {
      tryCatch({
        topTable(fit_comp, number = Inf, sort.by = "p")
      }, error = function(e) {
        cat("Error en topTable para", comp_name, ":", e$message, "\n")
        data.frame()
      })
    } else {
      data.frame()
    }
  })
  names(results) <- names(comparisons)
  
  rm(fit)
  gc()
  
  filter_significant_probes <- function(df) {
    if (nrow(df) == 0) {
      cat("Advertencia: No se encontraron sondas en esta comparación\n")
      return(df)
    }
    df$adj.P.Val <- p.adjust(df$P.Value, method = "fdr")
    sig_probes <- df[df$adj.P.Val < 0.05 & abs(df$logFC) > log2(1.2), ]
    cat("Sondas significativas (FDR < 0.05, |logFC| > log2(1.2)):", nrow(sig_probes), "\n")
    sig_probes
  }
  
  cat("Filtrando sondas significativas...\n")
  sig_results <- lapply(names(results), function(comp_name) {
    cat("Filtrando", comp_name, "...\n")
    filter_significant_probes(results[[comp_name]])
  })
  names(sig_results) <- names(results)
  
  cat("Identificando sondas específicas de GBM...\n")
  sig_probes_list <- lapply(sig_results, rownames)
  common_probes <- Reduce(intersect, sig_probes_list)
  cat("Sondas comunes entre todas las comparaciones:", length(common_probes), "\n")
  
  if (length(common_probes) > 0) {
    logFCs <- lapply(sig_results, function(res) res[common_probes, "logFC", drop = FALSE])
    signs <- lapply(logFCs, function(fc) sign(fc))
    signs_matrix <- do.call(cbind, signs)
    consistent <- apply(signs_matrix, 1, function(row) length(unique(row)) == 1)
    gbm_specific_probes <- common_probes[consistent]
  } else {
    gbm_specific_probes <- character()
  }
  cat("Sondas específicas de GBM (mismo sentido de cambio):", length(gbm_specific_probes), "\n")
  
  cat("Obteniendo anotaciones...\n")
  annoEPIC <- getAnnotation(IlluminaHumanMethylationEPICanno.ilm10b4.hg19)
  
  if (length(gbm_specific_probes) > 0) {
    results_table <- data.frame(Probe = gbm_specific_probes, stringsAsFactors = FALSE)
    for (comp_name in names(sig_results)) {
      comp_short <- gsub("GBM_vs_", "", comp_name)
      results_table[[paste0("logFC_", comp_short)]] <- sig_results[[comp_name]][gbm_specific_probes, "logFC"]
      results_table[[paste0("P.Value_", comp_short)]] <- sig_results[[comp_name]][gbm_specific_probes, "P.Value"]
    }
    
    results_table <- cbind(
      results_table,
      annoEPIC[gbm_specific_probes, c("chr", "pos", "UCSC_RefGene_Name", "Relation_to_Island")]
    )
    
    p_value_cols <- grep("P.Value_", colnames(results_table), value = TRUE)
    results_table$Combined_score <- rowSums(sapply(results_table[p_value_cols], function(p) -log10(p)))
    results_table <- results_table[order(-results_table$Combined_score), ]
  } else {
    cat("Advertencia: No se identificaron sondas específicas de GBM\n")
    results_table <- data.frame()
  }
  
  return(list(
    gbm_specific_markers = results_table,
    corrected_bVals = corrected_bVals,
    full_comparisons = results,
    group_counts = group_counts
  ))
}

# 4. Función para guardar resultados
save_gbm_results <- function(results, combined_data) {
  if (!dir.exists(output_dir)) dir.create(output_dir, recursive = TRUE)
  
  if (!is.null(results$gbm_specific_markers) && nrow(results$gbm_specific_markers) > 0) {
    write.table(
      results$gbm_specific_markers,
      file.path(output_dir, "GBM_specific_markers.txt"),
      sep = "\t", quote = FALSE, row.names = FALSE
    )
    
    writeLines(
      results$gbm_specific_markers$Probe,
      file.path(output_dir, "GBM_specific_probes.txt")
    )
    
    write.table(
      data.frame(Group = names(results$group_counts), Count = as.integer(results$group_counts)),
      file.path(output_dir, "sample_group_counts.txt"),
      sep = "\t", quote = FALSE, row.names = FALSE
    )
  } else {
    cat("No se identificaron marcadores específicos de GBM\n")
  }
  
  if (!is.null(results$corrected_bVals)) {
    saveRDS(results$corrected_bVals, file.path(output_dir, "corrected_beta_values.rds"))
  }
  
  saveRDS(combined_data, file.path(output_dir, "combined_processed_data.rds"))
}

# Ejecución del pipeline
tryCatch({
  cat("Iniciando análisis para marcadores específicos de GBM\n")
  
  cat("Cargando datos procesados\n")
  all_data <- load_processed_data()
  
  cat("Combinando estudios\n")
  combined_data <- combine_studies(all_data)
  rm(all_data)
  gc()
  
  cat("Realizando análisis específico para GBM\n")
  results <- perform_gbm_specific_analysis(combined_data)
  
  cat("Guardando resultados\n")
  save_gbm_results(results, combined_data)
  
  cat("\nAnálisis completado con éxito!\n")
  cat("Distribución de muestras:\n")
  print(results$group_counts)
  cat("Marcadores específicos de GBM guardados en:", output_dir, "\n")
  cat("Número de marcadores identificados:", nrow(results$gbm_specific_markers), "\n")
  
}, error = function(e) {
  cat("\nError crítico:", e$message, "\n")
}, warning = function(w) {
  cat("\nAdvertencia:", w$message, "\n")
})