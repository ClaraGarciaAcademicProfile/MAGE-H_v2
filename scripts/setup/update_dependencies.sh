#!/bin/bash

echo "Actualizando archivos de dependencias"

# generar requirements.txt con pip
pip freeze > requirements.txt
echo "requirements.txt actualizado"

# Generar environment.yml con conda
conda env export > environment.yml
echo "environment.yml actualizado"

# Opcional: generar versión limpia de environment.yml
conda env export --from-history > environment-min.yml
echo "environment-min.yml actualizado"

echo "Dependencias actualizadas"