#!/bin/bash
# ============================================================
#  cleanup.sh — Script de limpieza y restablecimiento del Lab
#  Detiene y limpia los contenedores, redes y volúmenes de Docker.
# ============================================================
set -e

# Colores para salida en consola
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Desactivar paginación
export PAGER=cat

echo -e "${BLUE}🧹 Iniciando script de limpieza para el Lab de MCP...${NC}\n"

# Verificar si docker está instalado
if ! command -v docker >/dev/null 2>&1; then
    echo -e "${RED}❌ Error: 'docker' no está instalado o no está en el PATH.${NC}"
    exit 1
fi

# Detectar comando de docker compose (docker compose o docker-compose)
DOCKER_COMPOSE_CMD="docker compose"
if ! docker compose version >/dev/null 2>&1; then
    if command -v docker-compose >/dev/null 2>&1; then
        DOCKER_COMPOSE_CMD="docker-compose"
    else
        echo -e "${RED}❌ Error: No se encontró 'docker compose' ni 'docker-compose'.${NC}"
        exit 1
    fi
fi

# Función de ayuda
show_help() {
    echo "Uso: ./sh/cleanup.sh [opción]"
    echo ""
    echo "Opciones:"
    echo "  --soft, -s       Detiene y elimina contenedores y redes (conserva los datos/volúmenes)."
    echo "  --hard, -h       Detiene contenedores, redes y elimina los volúmenes (borra todos los datos)."
    echo "  --help           Muestra este mensaje de ayuda."
    echo ""
    echo "Si se ejecuta sin opciones, se le preguntará interactivamente qué tipo de limpieza desea."
}

# Procesar argumentos
CLEANUP_MODE=""
for arg in "$@"; do
    case "$arg" in
        --soft|-s)
            CLEANUP_MODE="soft"
            ;;
        --hard|-h)
            CLEANUP_MODE="hard"
            ;;
        --help)
            show_help
            exit 0
            ;;
        *)
            echo -e "${RED}⚠️ Opción no válida: $arg${NC}"
            show_help
            exit 1
            ;;
    esac
done

# Si no se pasó argumento, preguntar de forma interactiva
if [ -z "$CLEANUP_MODE" ]; then
    if [ -t 0 ]; then
        echo -e "¿Qué nivel de limpieza deseas realizar?"
        echo -e "  ${GREEN}[1] Soft Cleanup (Recomendado para pausas):${NC} Detiene contenedores y redes. Preserva tus datos/volúmenes."
        echo -e "  ${RED}[2] Hard Reset (Limpieza Completa):${NC} Detiene contenedores, redes y ${RED}BORRA todos los datos de la DB y pgAdmin${NC}."
        echo -e "  [3] Cancelar"
        echo ""
        read -p "Selecciona una opción [1-3]: " opt
        case "$opt" in
            1)
                CLEANUP_MODE="soft"
                ;;
            2)
                CLEANUP_MODE="hard"
                ;;
            *)
                echo -e "\n${BLUE}⏹️ Operación cancelada por el usuario.${NC}"
                exit 0
                ;;
        esac
    else
        # Si no es interactiva y no se pasaron parámetros, por defecto hacemos soft
        echo -e "${YELLOW}🤖 Ejecución no interactiva detectada y sin argumentos. Seleccionando por defecto 'soft'...${NC}"
        CLEANUP_MODE="soft"
    fi
fi

# Ejecutar limpieza según la opción seleccionada
if [ "$CLEANUP_MODE" == "soft" ]; then
    echo -e "\n${YELLOW}⏳ Deteniendo contenedores y redes del Lab (conservando datos)...${NC}"
    $DOCKER_COMPOSE_CMD down
    echo -e "\n${GREEN}✅ Lab detenido correctamente. Los datos de la base de datos están intactos.${NC}"
    echo -e "👉 Para volver a iniciar el Lab: ${BLUE}docker compose up -d${NC}"
elif [ "$CLEANUP_MODE" == "hard" ]; then
    echo -e "\n${RED}⚠️ ADVERTENCIA: Se van a eliminar todos los volúmenes de datos. Se perderá toda la información acumulada en la base de datos y configuraciones de pgAdmin.${NC}"
    
    # Pedir confirmación si es interactivo
    if [ -t 0 ]; then
        read -p "¿Estás seguro de que deseas continuar? [s/N]: " confirm
        if [[ ! "$confirm" =~ ^[sS]$ && ! "$confirm" =~ ^[yY]$ ]]; then
            echo -e "\n${BLUE}⏹️ Operación de Hard Reset cancelada. No se han borrado datos.${NC}"
            exit 0
        fi
    else
        echo -e "\n${YELLOW}🤖 Ejecución no interactiva detectada. Procediendo con el Hard Reset...${NC}"
    fi

    echo -e "\n${YELLOW}⏳ Realizando Hard Reset (deteniendo contenedores, redes y purgando volúmenes)...${NC}"
    $DOCKER_COMPOSE_CMD down -v
    echo -e "\n${GREEN}✅ Hard Reset completado. Todo el entorno ha sido limpiado y los volúmenes han sido purgados.${NC}"
    echo -e "👉 Para recrear el entorno desde cero en la próxima sesión:"
    echo -e "   1. ${BLUE}docker compose up -d${NC}"
    echo -e "   2. ${BLUE}./sh/init_employees.sh${NC}"
fi
