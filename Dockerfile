# Dockerfile para MAGE-H v2.0
# TODAS las dependencias incluidas

FROM rocker/r-ver:4.3.1

# Instalar dependencias del sistema
RUN apt-get update && apt-get install -y \
    python3 \
    python3-pip \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    libfontconfig1-dev \
    libharfbuzz-dev \
    libfribidi-dev \
    libfreetype6-dev \
    libpng-dev \
    libtiff5-dev \
    libjpeg-dev \
    libfftw3-dev \
    git \
    wget \
    libbz2-dev \
    && rm -rf /var/lib/apt/lists/*

RUN ln -s /usr/bin/python3 /usr/bin/python

# Instalar BiocManager 
RUN R -e "install.packages('BiocManager', repos='https://cloud.r-project.org')"

# Paquetes CRAN 
RUN R -e "install.packages(c( \
    'yaml', \
    'jsonlite', \
    'knitr', \
    'stringr', \
    'RColorBrewer', \
    'cli', \
    'grid', \
    'jpeg' \
    ), repos='https://cloud.r-project.org')"

# Paquetes de Bioconductor
RUN R -e "BiocManager::install(c( \
    'limma', \
    'minfi', \
    'minfiData', \
    'IlluminaHumanMethylationEPICanno.ilm10b4.hg19', \
    'IlluminaHumanMethylationEPICmanifest', \
    'IlluminaHumanMethylation450kanno.ilmn12.hg19', \
    'IlluminaHumanMethylation450kmanifest', \
    'missMethyl', \
    'Gviz', \
    'DMRcate', \
    'illuminaio', \
    'HilbertCurve', \
    'circlize', \
    'sva', \
    'EBImage' \
    ), update=FALSE, ask=FALSE)"

# Instalar devtools Y maxprobes en el mismo paso
RUN R -e "BiocManager::install('remotes')" && \
    R -e "remotes::install_github('markgene/maxprobes', \
        dependencies = FALSE, \
        upgrade = 'never', \
        force = TRUE)"

RUN pip3 install --no-cache-dir \
    numpy==1.26.4 \
    pandas==2.1.4 \
    pyyaml==6.0.1 \
    tensorflow==2.16.1 \
    scikit-learn==1.3.2 \
    matplotlib==3.8.2 \
    seaborn==0.13.1

WORKDIR /workspace

# Copiar archivos del proyecto
COPY . /workspace/

# Crear estructura de directorios
RUN mkdir -p config \
    data/raw \
    data/processed \
    data/beta_values \
    data/beta_values_per_sample \
    data/translated \
    data/hilbert_curves/1channel \
    data/hilbert_curves/3channel \
    data/reduced_features \
    models/trained \
    models/configs \
    logs \
    notebooks \
    tests \
    docs

RUN rm -f /workspace/.Rprofile && \
    rm -rf /workspace/renv

# Hacer ejecutables
RUN chmod +x run.sh && \
    find scripts -type f -name "*.sh" -exec chmod +x {} \; && \
    find . -maxdepth 1 -type f -name "*.py" -exec chmod +x {} \; && \
    find . -name "*.sh" -type f -exec sed -i 's/\r$//' {} \;

# Variables de entorno
ENV R_LIBS_USER=/usr/local/lib/R/site-library
ENV PYTHONUNBUFFERED=1

CMD ["/bin/bash"]