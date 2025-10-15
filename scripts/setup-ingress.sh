#!/bin/bash

# Script para configurar ingress y acceso a herramientas
# Uso: ./setup-ingress.sh [environment]

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ID="${PROJECT_ID:-ecommerce-backend-1760307199}"

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Función para mostrar encabezado
show_header() {
    local title=$1
    echo -e "\n${BLUE}================================${NC}"
    echo -e "${BLUE}$title${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Función para mostrar subencabezado
show_subheader() {
    local title=$1
    echo -e "\n${CYAN}--- $title ---${NC}"
}

# Función para configurar ingress
setup_ingress() {
    local env=${1:-"development"}
    
    show_header "CONFIGURANDO INGRESS - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    # Obtener IP del LoadBalancer
    show_subheader "OBTENIENDO IP DEL LOAD BALANCER"
    local lb_ip=""
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        lb_ip=$(kubectl get service ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
        if [ -n "$lb_ip" ] && [ "$lb_ip" != "null" ]; then
            break
        fi
        echo -e "Esperando IP del LoadBalancer... (intento $((attempt + 1))/$max_attempts)"
        sleep 10
        ((attempt++))
    done
    
    if [ -z "$lb_ip" ] || [ "$lb_ip" = "null" ]; then
        echo -e "${RED}✗ No se pudo obtener la IP del LoadBalancer${NC}"
        echo -e "Verifica que el servicio ingress-nginx-controller esté funcionando"
        return 1
    fi
    
    echo -e "IP del LoadBalancer: ${GREEN}$lb_ip${NC}"
    
    # Configurar /etc/hosts
    show_subheader "CONFIGURANDO /etc/hosts"
    local hosts_file="/etc/hosts"
    local hosts_entry="$lb_ip jenkins.dev.ecommerce.local grafana.dev.ecommerce.local kibana.dev.ecommerce.local jaeger.dev.ecommerce.local"
    
    # Verificar si ya existe la entrada
    if grep -q "jenkins.dev.ecommerce.local" "$hosts_file" 2>/dev/null; then
        echo -e "Actualizando entrada existente en /etc/hosts..."
        sudo sed -i "s/.*jenkins.dev.ecommerce.local.*/$hosts_entry/" "$hosts_file"
    else
        echo -e "Agregando entrada a /etc/hosts..."
        echo "$hosts_entry" | sudo tee -a "$hosts_file"
    fi
    
    echo -e "${GREEN}✓ /etc/hosts configurado${NC}"
    
    # Mostrar URLs de acceso
    show_subheader "URLS DE ACCESO"
    echo -e "Jenkins: ${CYAN}https://jenkins.dev.ecommerce.local${NC}"
    echo -e "Grafana: ${CYAN}https://grafana.dev.ecommerce.local${NC}"
    echo -e "Kibana: ${CYAN}https://kibana.dev.ecommerce.local${NC}"
    echo -e "Jaeger: ${CYAN}https://jaeger.dev.ecommerce.local${NC}"
    
    # Verificar conectividad
    show_subheader "VERIFICANDO CONECTIVIDAD"
    for service in jenkins grafana kibana jaeger; do
        local url="https://${service}.dev.ecommerce.local"
        echo -e "Verificando ${service}..."
        if curl -k -s -o /dev/null -w "%{http_code}" "$url" | grep -q "200\|302\|401"; then
            echo -e "  ${GREEN}✓ ${service} está accesible${NC}"
        else
            echo -e "  ${YELLOW}⚠ ${service} no está accesible aún${NC}"
        fi
    done
    
    show_header "INGRESS CONFIGURADO"
    echo -e "Para verificar estado: ${CYAN}kubectl get ingress --all-namespaces${NC}"
    echo -e "Para ver logs: ${CYAN}kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx${NC}"
}

# Función para mostrar estado del ingress
show_ingress_status() {
    local env=${1:-"development"}
    
    show_header "ESTADO DEL INGRESS - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    # Estado de ingress
    show_subheader "ESTADO DE INGRESS"
    kubectl get ingress --all-namespaces
    
    # Estado de servicios
    show_subheader "ESTADO DE SERVICIOS"
    kubectl get services --all-namespaces | grep -E "(ingress-nginx|jenkins|grafana|kibana|jaeger)"
    
    # Estado de pods
    show_subheader "ESTADO DE PODS"
    kubectl get pods --all-namespaces | grep -E "(ingress-nginx|jenkins|grafana|kibana|jaeger)"
    
    # IP del LoadBalancer
    show_subheader "IP DEL LOAD BALANCER"
    local lb_ip=$(kubectl get service ingress-nginx-controller -n ingress-nginx -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "No disponible")
    echo -e "IP: ${GREEN}$lb_ip${NC}"
    
    # URLs de acceso
    show_subheader "URLS DE ACCESO"
    echo -e "Jenkins: ${CYAN}https://jenkins.dev.ecommerce.local${NC}"
    echo -e "Grafana: ${CYAN}https://grafana.dev.ecommerce.local${NC}"
    echo -e "Kibana: ${CYAN}https://kibana.dev.ecommerce.local${NC}"
    echo -e "Jaeger: ${CYAN}https://jaeger.dev.ecommerce.local${NC}"
}

# Función para limpiar ingress
cleanup_ingress() {
    local env=${1:-"development"}
    
    show_header "LIMPIANDO INGRESS - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    # Confirmar limpieza
    echo -e "${RED}⚠ ADVERTENCIA: Esto eliminará las entradas de /etc/hosts${NC}"
    read -p "¿Estás seguro? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Operación cancelada${NC}"
        exit 0
    fi
    
    # Limpiar /etc/hosts
    show_subheader "LIMPIANDO /etc/hosts"
    sudo sed -i '/jenkins.dev.ecommerce.local/d' /etc/hosts
    echo -e "${GREEN}✓ /etc/hosts limpiado${NC}"
    
    show_header "INGRESS LIMPIADO"
}

# Función de ayuda
show_help() {
    echo -e "${BLUE}Script para Configurar Ingress${NC}"
    echo -e ""
    echo -e "${CYAN}Uso:${NC}"
    echo -e "  ./setup-ingress.sh [environment] [action]"
    echo -e ""
    echo -e "${CYAN}Ambientes disponibles:${NC}"
    echo -e "  development - Ambiente de desarrollo"
    echo -e "  staging     - Ambiente de staging"
    echo -e "  production  - Ambiente de producción"
    echo -e ""
    echo -e "${CYAN}Acciones disponibles:${NC}"
    echo -e "  setup       - Configurar ingress (por defecto)"
    echo -e "  status      - Mostrar estado del ingress"
    echo -e "  cleanup     - Limpiar configuración"
    echo -e "  help        - Mostrar esta ayuda"
    echo -e ""
    echo -e "${CYAN}Ejemplos:${NC}"
    echo -e "  ./setup-ingress.sh development setup"
    echo -e "  ./setup-ingress.sh development status"
    echo -e "  ./setup-ingress.sh development cleanup"
    echo -e ""
    echo -e "${YELLOW}Nota: Requiere permisos de sudo para modificar /etc/hosts${NC}"
}

# Función principal
main() {
    local env=${1:-"development"}
    local action=${2:-"setup"}
    
    case $action in
        "setup")
            setup_ingress "$env"
            ;;
        "status")
            show_ingress_status "$env"
            ;;
        "cleanup")
            cleanup_ingress "$env"
            ;;
        "help"|*)
            show_help
            ;;
    esac
}

# Ejecutar función principal
main "$@"
