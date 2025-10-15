#!/bin/bash

# Script para desplegar aplicaciones usando Helmfile
# Uso: ./deploy-apps.sh [environment] [action]
# Actions: deploy, destroy, status, logs

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HELMFILE_DIR="$SCRIPT_DIR/../helmfile"
HELMFILE_BIN="$SCRIPT_DIR/../helmfile"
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

# Función para verificar prerequisitos
check_prerequisites() {
    show_subheader "VERIFICANDO PREREQUISITOS"
    
    # Verificar kubectl
    if ! command -v kubectl >/dev/null 2>&1; then
        echo -e "${RED}✗ kubectl no está instalado${NC}"
        exit 1
    else
        echo -e "${GREEN}✓ kubectl está instalado${NC}"
    fi
    
    # Verificar helm
    if ! command -v helm >/dev/null 2>&1; then
        echo -e "${RED}✗ helm no está instalado${NC}"
        exit 1
    else
        echo -e "${GREEN}✓ helm está instalado${NC}"
    fi
    
    # Verificar helmfile
    if ! command -v helmfile >/dev/null 2>&1; then
        if [ -f "$SCRIPT_DIR/../helmfile" ]; then
            echo -e "${GREEN}✓ helmfile encontrado localmente${NC}"
            export HELMFILE_BIN="$SCRIPT_DIR/../helmfile"
        else
            echo -e "${RED}✗ helmfile no está instalado${NC}"
            exit 1
        fi
    else
        echo -e "${GREEN}✓ helmfile está instalado${NC}"
    fi
    
    # Verificar conexión al cluster
    if ! kubectl cluster-info >/dev/null 2>&1; then
        echo -e "${RED}✗ No hay conexión al cluster de Kubernetes${NC}"
        exit 1
    else
        echo -e "${GREEN}✓ Conexión al cluster establecida${NC}"
    fi
}

# Función para desplegar aplicaciones
deploy_apps() {
    local env=${1:-"development"}
    
    show_header "DESPLEGANDO APLICACIONES - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    cd "$SCRIPT_DIR/.."
    
    # Sincronizar repositorios de Helm
    show_subheader "SINCRONIZANDO REPOSITORIOS DE HELM"
    ${HELMFILE_BIN:-helmfile} repos
    
    # Verificar cambios
    show_subheader "VERIFICANDO CAMBIOS"
    ${HELMFILE_BIN:-helmfile} -e "$env" diff
    
    # Desplegar aplicaciones
    show_subheader "DESPLEGANDO APLICACIONES"
    ${HELMFILE_BIN:-helmfile} -e "$env" apply
    
    # Verificar estado
    show_subheader "VERIFICANDO ESTADO"
    ${HELMFILE_BIN:-helmfile} -e "$env" status
    
    show_header "APLICACIONES DESPLEGADAS"
    echo -e "Para ver logs: ${CYAN}./deploy-apps.sh logs $env${NC}"
    echo -e "Para ver estado: ${CYAN}./deploy-apps.sh status $env${NC}"
    echo -e "Para destruir: ${CYAN}./deploy-apps.sh destroy $env${NC}"
}

# Función para destruir aplicaciones
destroy_apps() {
    local env=${1:-"development"}
    
    show_header "DESTRUYENDO APLICACIONES - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    cd "$SCRIPT_DIR/.."
    
    # Confirmar destrucción
    echo -e "${RED}⚠ ADVERTENCIA: Esto destruirá todas las aplicaciones del ambiente $env${NC}"
    read -p "¿Estás seguro? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Operación cancelada${NC}"
        exit 0
    fi
    
    # Destruir aplicaciones
    show_subheader "DESTRUYENDO APLICACIONES"
    ${HELMFILE_BIN:-helmfile} -e "$env" destroy
    
    show_header "APLICACIONES DESTRUIDAS"
    echo -e "Para desplegar nuevamente: ${CYAN}./deploy-apps.sh deploy $env${NC}"
}

# Función para mostrar estado
show_status() {
    local env=${1:-"development"}
    
    show_header "ESTADO DE APLICACIONES - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    cd "$SCRIPT_DIR/.."
    
    # Estado de Helmfile
    show_subheader "ESTADO DE HELMFILE"
    ${HELMFILE_BIN:-helmfile} -e "$env" status
    
    # Estado de pods
    show_subheader "ESTADO DE PODS"
    kubectl get pods --all-namespaces | grep -E "(monitoring|tools|ingress-nginx|keda)"
    
    # Estado de servicios
    show_subheader "ESTADO DE SERVICIOS"
    kubectl get services --all-namespaces | grep -E "(monitoring|tools|ingress-nginx|keda)"
    
    # Estado de ingress
    show_subheader "ESTADO DE INGRESS"
    kubectl get ingress --all-namespaces
    
    # URLs de acceso
    show_subheader "URLS DE ACCESO"
    echo -e "Jenkins: ${CYAN}https://jenkins.dev.ecommerce.local${NC}"
    echo -e "Grafana: ${CYAN}https://grafana.dev.ecommerce.local${NC}"
    echo -e "Kibana: ${CYAN}https://kibana.dev.ecommerce.local${NC}"
    echo -e "Jaeger: ${CYAN}https://jaeger.dev.ecommerce.local${NC}"
}

# Función para mostrar logs
show_logs() {
    local env=${1:-"development"}
    local app=${2:-"all"}
    
    show_header "LOGS DE APLICACIONES - AMBIENTE: $env"
    echo -e "Proyecto: ${GREEN}$PROJECT_ID${NC}"
    echo -e "Fecha: ${YELLOW}$(date)${NC}"
    
    case $app in
        "jenkins")
            show_subheader "LOGS DE JENKINS"
            kubectl logs -n tools -l app.kubernetes.io/name=jenkins --tail=50
            ;;
        "grafana")
            show_subheader "LOGS DE GRAFANA"
            kubectl logs -n monitoring -l app.kubernetes.io/name=grafana --tail=50
            ;;
        "prometheus")
            show_subheader "LOGS DE PROMETHEUS"
            kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus --tail=50
            ;;
        "all"|*)
            show_subheader "LOGS DE TODAS LAS APLICACIONES"
            echo -e "${YELLOW}Jenkins:${NC}"
            kubectl logs -n tools -l app.kubernetes.io/name=jenkins --tail=10
            echo -e "\n${YELLOW}Grafana:${NC}"
            kubectl logs -n monitoring -l app.kubernetes.io/name=grafana --tail=10
            echo -e "\n${YELLOW}Prometheus:${NC}"
            kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus --tail=10
            ;;
    esac
}

# Función para instalar prerequisitos
install_prerequisites() {
    show_header "INSTALANDO PREREQUISITOS"
    
    # Instalar Helm
    if ! command -v helm >/dev/null 2>&1; then
        show_subheader "INSTALANDO HELM"
        curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
    fi
    
    # Instalar Helmfile
    if ! command -v helmfile >/dev/null 2>&1; then
        show_subheader "INSTALANDO HELMFILE"
        curl -L https://github.com/helmfile/helmfile/releases/download/v0.156.0/helmfile_0.156.0_linux_amd64.tar.gz | tar -xz
        sudo mv helmfile /usr/local/bin/
    fi
    
    show_header "PREREQUISITOS INSTALADOS"
}

# Función de ayuda
show_help() {
    echo -e "${BLUE}Script para Desplegar Aplicaciones con Helmfile${NC}"
    echo -e ""
    echo -e "${CYAN}Uso:${NC}"
    echo -e "  ./deploy-apps.sh [environment] [action]"
    echo -e ""
    echo -e "${CYAN}Ambientes disponibles:${NC}"
    echo -e "  development - Ambiente de desarrollo"
    echo -e "  staging     - Ambiente de staging"
    echo -e "  production  - Ambiente de producción"
    echo -e ""
    echo -e "${CYAN}Acciones disponibles:${NC}"
    echo -e "  deploy      - Desplegar aplicaciones"
    echo -e "  destroy     - Destruir aplicaciones"
    echo -e "  status      - Mostrar estado"
    echo -e "  logs        - Mostrar logs"
    echo -e "  install     - Instalar prerequisitos"
    echo -e "  help        - Mostrar esta ayuda"
    echo -e ""
    echo -e "${CYAN}Ejemplos:${NC}"
    echo -e "  ./deploy-apps.sh development deploy"
    echo -e "  ./deploy-apps.sh development status"
    echo -e "  ./deploy-apps.sh development logs jenkins"
    echo -e ""
    echo -e "${YELLOW}Nota: Asegúrate de tener kubectl configurado para tu cluster${NC}"
}

# Función principal
main() {
    local action=${1:-"help"}
    local env=${2:-"development"}
    local app=${3:-"all"}
    
    case $action in
        "deploy")
            check_prerequisites
            deploy_apps "$env"
            ;;
        "destroy")
            check_prerequisites
            destroy_apps "$env"
            ;;
        "status")
            check_prerequisites
            show_status "$env"
            ;;
        "logs")
            check_prerequisites
            show_logs "$env" "$app"
            ;;
        "install")
            install_prerequisites
            ;;
        "help"|*)
            show_help
            ;;
    esac
}

# Ejecutar función principal
main "$@"
