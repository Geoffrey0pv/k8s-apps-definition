#!/bin/bash

# Script para iniciar port-forward de aplicaciones
# Autor: Sistema de Despliegue K8s

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Función para mostrar header
show_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Función para mostrar información
show_info() {
    echo -e "${GREEN}✓${NC} $1"
}

# Función para mostrar advertencia
show_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Función para mostrar error
show_error() {
    echo -e "${RED}✗${NC} $1"
}

# Función para iniciar port-forward
start_port_forward() {
    show_header "INICIANDO PORT-FORWARD"
    
    echo -e "${CYAN}Iniciando port-forward para Jenkins...${NC}"
    kubectl port-forward -n tools svc/jenkins 8080:8080 &
    JENKINS_PID=$!
    
    echo -e "${CYAN}Iniciando port-forward para Grafana...${NC}"
    kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80 &
    GRAFANA_PID=$!
    
    sleep 3
    
    show_info "Port-forward iniciado exitosamente"
    echo ""
    show_header "URLs DE ACCESO"
    echo -e "${YELLOW}JENKINS:${NC}"
    echo -e "  URL: ${GREEN}http://localhost:8080${NC}"
    echo -e "  Usuario: ${GREEN}admin${NC}"
    echo -e "  Contraseña: ${GREEN}$(kubectl exec --namespace tools -it svc/jenkins -c jenkins -- /bin/cat /run/secrets/additional/chart-admin-password 2>/dev/null || echo "No disponible")${NC}"
    echo ""
    echo -e "${YELLOW}GRAFANA:${NC}"
    echo -e "  URL: ${GREEN}http://localhost:3000${NC}"
    echo -e "  Usuario: ${GREEN}admin${NC}"
    echo -e "  Contraseña: ${GREEN}$(kubectl --namespace monitoring get secrets prometheus-grafana -o jsonpath="{.data.admin-password}" 2>/dev/null | base64 -d || echo "No disponible")${NC}"
    echo ""
    
    show_warning "Presiona Ctrl+C para detener los port-forwards"
    
    # Función para limpiar procesos al salir
    cleanup() {
        echo -e "\n${CYAN}Deteniendo port-forwards...${NC}"
        kill $JENKINS_PID 2>/dev/null || true
        kill $GRAFANA_PID 2>/dev/null || true
        show_info "Port-forwards detenidos"
        exit 0
    }
    
    # Capturar Ctrl+C
    trap cleanup SIGINT
    
    # Mantener el script ejecutándose
    while true; do
        sleep 1
    done
}

# Función principal
main() {
    case ${1:-start} in
        start)
            start_port_forward
            ;;
        stop)
            show_header "DETENIENDO PORT-FORWARDS"
            pkill -f "kubectl port-forward" || true
            show_info "Port-forwards detenidos"
            ;;
        status)
            show_header "ESTADO DE PORT-FORWARDS"
            if pgrep -f "kubectl port-forward" > /dev/null; then
                show_info "Port-forwards activos"
                ps aux | grep "kubectl port-forward" | grep -v grep
            else
                show_warning "No hay port-forwards activos"
            fi
            ;;
        *)
            echo -e "${YELLOW}Uso: $0 [start|stop|status]${NC}"
            echo -e "  ${GREEN}start${NC}  - Iniciar port-forwards (default)"
            echo -e "  ${GREEN}stop${NC}   - Detener port-forwards"
            echo -e "  ${GREEN}status${NC} - Ver estado de port-forwards"
            ;;
    esac
}

# Ejecutar función principal
main "$@"
