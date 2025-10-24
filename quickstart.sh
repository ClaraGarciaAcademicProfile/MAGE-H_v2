#!/bin/bash
# Inicio rápido para MAGE-H con Docker

echo "MAGE-H... inicio rápido (y automatizado) en docker"

# Verificar Docker
if ! command -v docker &> /dev/null; then
    echo "Docker no está instalado"
    exit 1
fi

if ! docker ps &> /dev/null; then
    echo "Docker no está corriendo"
    exit 1
fi

echo "[OK] Docker detectado y corriendo"

# Verificar si la imagen ya existe
if ! docker images | grep -q "mageh.*v2.0"; then
    echo "La imagen Docker aún no existe. Construyendo imagen..."
    docker-compose build
    if [ $? -ne 0 ]; then
        echo ""
        echo "Falló la construcción de la imagen"
        exit 1
    fi
    echo "[OK] Imagen construida exitosamente"
else
    echo "[OK] Imagen Docker ya existe"
fi

if ! find data/raw -name "*.idat" -type f 2>/dev/null | grep -q .; then
    echo "  No se encontraron datos"
    echo "Por favor coloca tus archivos .idat en:"
    echo "  $(pwd)/data/raw/"
    echo "  (pueden estar en subdirectorios)"
    echo "Archivos requeridos:"
    echo "  - *_Grn.idat"
    echo "  - *_Red.idat"
    echo ""
    read -p "Presiona Enter cuando hayas copiado los archivos (o ctrl+C para salir)..."
    echo ""
fi

# Iniciar contenedor
echo "Iniciando contenedor Docker..."
docker-compose up -d
if [ $? -ne 0 ]; then
    echo ""
    echo "ERROR: No se pudo iniciar el contenedor"
    exit 1
fi

echo "[OK] Contenedor iniciado"
echo ""

# Mostrar instrucciones generales
echo "El contenedor está corriendo. Ahora puedes:"
echo ""
echo "  1. Ejecutar pipeline completo (automático):"
echo "     docker exec -it mageh_pipeline bash -c \"./run.sh all-epic\" (para EPIC)"
echo "     docker exec -it mageh_pipeline bash -c \"./run.sh all-450k\" (para 450K)"
echo ""
echo "  2. Acceder al contenedor (interactivo):"
echo "     docker exec -it mageh_pipeline bash"
echo "     Luego ejecuta: ./run.sh help.. o algún otro script en run.sh (ver README)"
echo ""
echo "  3. Ejecutar pasos individuales:"
echo "     docker exec -it mageh_pipeline bash -c \"./run.sh preprocess\""
echo "     ...etc"
echo ""

# Preguntar si quiere ejecutar ahora
read -p "¿Quieres ejecutar el pipeline completo ahora? (S/N): " opcion
if [ "$opcion" = "S" ] || [ "$opcion" = "s" ]; then
    # Preguntar tipo de array
    echo ""
    echo "Selecciona el tipo de array:"
    echo "  1) EPIC"
    echo "  2) 450K"
    read -p "Opción (1 o 2): " array_type
    
    case "$array_type" in
        1)
            echo "Ejecutando pipeline completo para EPIC..."
            docker exec -it mageh_pipeline bash -c "./run.sh all-epic"
            ;;
        2)
            echo "Ejecutando pipeline completo para 450K..."
            docker exec -it mageh_pipeline bash -c "./run.sh all-450k"
            ;;
        *)
            echo "Opción no válida. Saliendo..."
            echo "Para ejecutar manualmente más tarde:"
            echo "  docker exec -it mageh_pipeline bash -c \"./run.sh all-epic\""
            echo "  docker exec -it mageh_pipeline bash -c \"./run.sh all-450k\""
            exit 0
            ;;
    esac
    
    echo ""
    echo "Resultados guardados en:"
    echo "  - $(pwd)/data/beta_values/"
    echo "  - $(pwd)/data/hilbert_curves/"
else
    echo "Para acceder al contenedor más tarde, ejecuta:"
    echo "  docker exec -it mageh_pipeline bash"
    echo ""
    echo "Para ejecutar el pipeline completo (también se pueden ejecutar scripts individualmente):"
    echo "  docker exec -it mageh_pipeline bash -c \"./run.sh all-epic\" (para EPIC)"
    echo "  docker exec -it mageh_pipeline bash -c \"./run.sh all-450k\" (para 450K)"
    echo ""
    echo "Para detener el contenedor:"
    echo "  docker-compose down"
fi