#!/bin/bash

# Script para configurar dominio personalizado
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

# Obtener IP externa
get_external_ip() {
    kubectl get service -n ingress-nginx ingress-nginx-controller -o jsonpath="{.status.loadBalancer.ingress[0].ip}"
}

# Configurar dominio
setup_domain() {
    local domain=$1
    local ip=$2
    
    show_header "CONFIGURACIÓN DE DOMINIO PERSONALIZADO"
    
    echo -e "${YELLOW}Opciones para obtener un dominio:${NC}"
    echo ""
    echo -e "${CYAN}1. Dominio gratuito (Recomendado para testing):${NC}"
    echo -e "   - ${GREEN}No-IP.com${NC} - Dominios gratuitos"
    echo -e "   - ${GREEN}Freenom.com${NC} - Dominios .tk, .ml, .ga"
    echo -e "   - ${GREEN}DuckDNS.org${NC} - Subdominios gratuitos"
    echo ""
    echo -e "${CYAN}2. Subdominio gratuito:${NC}"
    echo -e "   - ${GREEN}tu-nombre.duckdns.org${NC}"
    echo -e "   - ${GREEN}tu-nombre.ddns.net${NC}"
    echo ""
    echo -e "${CYAN}3. Dominio propio:${NC}"
    echo -e "   - Si ya tienes un dominio, usa un subdominio"
    echo ""
    
    if [ -n "$domain" ]; then
        echo -e "${YELLOW}Configurando para dominio: $domain${NC}"
        echo ""
        echo -e "${CYAN}Pasos para configurar:${NC}"
        echo -e "1. ${GREEN}Registra tu dominio${NC} en uno de los servicios arriba"
        echo -e "2. ${GREEN}Configura DNS${NC} para apuntar a: ${GREEN}$ip${NC}"
        echo -e "3. ${GREEN}Espera propagación DNS${NC} (5-30 minutos)"
        echo -e "4. ${GREEN}Actualiza el archivo de configuración${NC}"
        echo ""
        echo -e "${CYAN}Configuración DNS necesaria:${NC}"
        echo -e "   ${GREEN}A record: jenkins.$domain → $ip${NC}"
        echo -e "   ${GREEN}A record: grafana.$domain → $ip${NC}"
        echo ""
        echo -e "${CYAN}URLs finales:${NC}"
        echo -e "   ${GREEN}Jenkins: http://jenkins.$domain${NC}"
        echo -e "   ${GREEN}Grafana: http://grafana.$domain${NC}"
    else
        echo -e "${YELLOW}Para configurar un dominio, ejecuta:${NC}"
        echo -e "   ${GREEN}./scripts/setup-domain.sh tu-dominio.com${NC}"
    fi
}

# Actualizar configuración de Ingress
update_ingress_config() {
    local domain=$1
    
    if [ -z "$domain" ]; then
        show_error "Debes proporcionar un dominio"
        exit 1
    fi
    
    show_header "ACTUALIZANDO CONFIGURACIÓN DE INGRESS"
    
    # Crear archivo temporal con el dominio
    sed "s/tu-dominio.com/$domain/g" ingress/domain-ingress.yaml > ingress/domain-ingress-${domain}.yaml
    
    show_info "Archivo de configuración creado: ingress/domain-ingress-${domain}.yaml"
    
    echo -e "${CYAN}Para aplicar la configuración:${NC}"
    echo -e "   ${GREEN}kubectl apply -f ingress/domain-ingress-${domain}.yaml${NC}"
    echo ""
    echo -e "${CYAN}Para verificar:${NC}"
    echo -e "   ${GREEN}kubectl get ingress --all-namespaces${NC}"
}

# Mostrar estado actual
show_current_status() {
    local ip=$(get_external_ip)
    
    show_header "ESTADO ACTUAL"
    
    echo -e "${YELLOW}IP Externa:${NC} $ip"
    echo ""
    echo -e "${YELLOW}URLs actuales (IP directa):${NC}"
    echo -e "   ${GREEN}Jenkins: http://$ip/jenkins${NC}"
    echo -e "   ${GREEN}Grafana: http://$ip/grafana${NC}"
    echo ""
    echo -e "${YELLOW}Ingress configurados:${NC}"
    kubectl get ingress --all-namespaces
}

# Función principal
main() {
    local domain=$1
    local ip=$(get_external_ip)
    
    if [ -z "$ip" ]; then
        show_error "No se pudo obtener la IP externa del LoadBalancer"
        exit 1
    fi
    
    case ${2:-status} in
        setup)
            setup_domain "$domain" "$ip"
            ;;
        update)
            update_ingress_config "$domain"
            ;;
        status)
            show_current_status
            ;;
        *)
            echo -e "${YELLOW}Uso: $0 [dominio] [comando]${NC}"
            echo -e "  ${GREEN}setup${NC}  - Mostrar instrucciones para configurar dominio"
            echo -e "  ${GREEN}update${NC} - Actualizar configuración de Ingress"
            echo -e "  ${GREEN}status${NC} - Mostrar estado actual (default)"
            echo ""
            echo -e "${CYAN}Ejemplos:${NC}"
            echo -e "  ${GREEN}$0${NC}                    # Ver estado actual"
            echo -e "  ${GREEN}$0 mi-dominio.com setup${NC}  # Configurar dominio"
            echo -e "  ${GREEN}$0 mi-dominio.com update${NC} # Actualizar configuración"
            ;;
    esac
}

# Ejecutar función principal
main "$@"

