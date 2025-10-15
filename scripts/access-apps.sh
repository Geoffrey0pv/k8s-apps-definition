#!/bin/bash

# Script para acceder a las aplicaciones desplegadas
# Autor: Sistema de Despliegue K8s
# Fecha: $(date)

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Función para mostrar header
show_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}================================${NC}"
}

# Función para mostrar subheader
show_subheader() {
    echo -e "${CYAN}--- $1 ---${NC}"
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

# Función para obtener credenciales
get_credentials() {
    show_header "CREDENCIALES DE ACCESO"
    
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
    
    echo -e "${YELLOW}REDIS:${NC}"
    echo -e "  Host: ${GREEN}redis-master.tools.svc.cluster.local${NC}"
    echo -e "  Puerto: ${GREEN}6379${NC}"
    echo -e "  Contraseña: ${GREEN}$(kubectl get secret --namespace tools redis -o jsonpath="{.data.redis-password}" 2>/dev/null | base64 -d || echo "No configurada")${NC}"
    echo ""
}

# Función para port-forward de Jenkins
jenkins_access() {
    show_subheader "Accediendo a Jenkins"
    show_info "Iniciando port-forward para Jenkins..."
    show_info "Accede a: http://localhost:8080"
    show_info "Presiona Ctrl+C para detener"
    kubectl --namespace tools port-forward svc/jenkins 8080:8080
}

# Función para port-forward de Grafana
grafana_access() {
    show_subheader "Accediendo a Grafana"
    show_info "Iniciando port-forward para Grafana..."
    show_info "Accede a: http://localhost:3000"
    show_info "Presiona Ctrl+C para detener"
    kubectl --namespace monitoring port-forward svc/prometheus-grafana 3000:80
}

# Función para mostrar estado de aplicaciones
show_status() {
    show_header "ESTADO DE APLICACIONES"
    
    echo -e "${YELLOW}JENKINS:${NC}"
    kubectl get pods -n tools -l app.kubernetes.io/name=jenkins 2>/dev/null || echo "  No disponible"
    echo ""
    
    echo -e "${YELLOW}GRAFANA:${NC}"
    kubectl get pods -n monitoring -l app.kubernetes.io/name=grafana 2>/dev/null || echo "  No disponible"
    echo ""
    
    echo -e "${YELLOW}PROMETHEUS:${NC}"
    kubectl get pods -n monitoring -l app.kubernetes.io/name=prometheus 2>/dev/null || echo "  No disponible"
    echo ""
    
    echo -e "${YELLOW}REDIS:${NC}"
    kubectl get pods -n tools -l app.kubernetes.io/name=redis 2>/dev/null || echo "  No disponible"
    echo ""
}

# Función para mostrar logs
show_logs() {
    local app=$1
    show_subheader "Logs de $app"
    
    case $app in
        jenkins)
            kubectl logs -n tools -l app.kubernetes.io/name=jenkins --tail=50
            ;;
        grafana)
            kubectl logs -n monitoring -l app.kubernetes.io/name=grafana --tail=50
            ;;
        prometheus)
            kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus --tail=50
            ;;
        redis)
            kubectl logs -n tools -l app.kubernetes.io/name=redis --tail=50
            ;;
        *)
            show_error "Aplicación no reconocida: $app"
            show_info "Aplicaciones disponibles: jenkins, grafana, prometheus, redis"
            ;;
    esac
}

# Función para mostrar ayuda
show_help() {
    echo -e "${BLUE}Uso: $0 [comando]${NC}"
    echo ""
    echo -e "${YELLOW}Comandos disponibles:${NC}"
    echo -e "  ${GREEN}credentials${NC}    - Mostrar credenciales de acceso"
    echo -e "  ${GREEN}jenkins${NC}       - Acceder a Jenkins (port-forward)"
    echo -e "  ${GREEN}grafana${NC}       - Acceder a Grafana (port-forward)"
    echo -e "  ${GREEN}status${NC}        - Mostrar estado de aplicaciones"
    echo -e "  ${GREEN}logs <app>${NC}    - Mostrar logs de aplicación"
    echo -e "  ${GREEN}help${NC}          - Mostrar esta ayuda"
    echo ""
    echo -e "${YELLOW}Ejemplos:${NC}"
    echo -e "  $0 credentials"
    echo -e "  $0 jenkins"
    echo -e "  $0 grafana"
    echo -e "  $0 status"
    echo -e "  $0 logs jenkins"
}

# Función principal
main() {
    case ${1:-help} in
        credentials)
            get_credentials
            ;;
        jenkins)
            jenkins_access
            ;;
        grafana)
            grafana_access
            ;;
        status)
            show_status
            ;;
        logs)
            if [ -z "$2" ]; then
                show_error "Debes especificar una aplicación"
                show_info "Aplicaciones disponibles: jenkins, grafana, prometheus, redis"
                exit 1
            fi
            show_logs "$2"
            ;;
        help|--help|-h)
            show_help
            ;;
        *)
            show_error "Comando no reconocido: $1"
            show_help
            exit 1
            ;;
    esac
}

# Ejecutar función principal
main "$@"
