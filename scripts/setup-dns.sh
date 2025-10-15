#!/bin/bash

# Script para configurar DNS local y acceso a aplicaciones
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

# Obtener IP externa del LoadBalancer
get_external_ip() {
    kubectl get service -n ingress-nginx ingress-nginx-controller -o jsonpath="{.status.loadBalancer.ingress[0].ip}"
}

# Configurar DNS local
setup_dns() {
    local external_ip=$1
    
    show_header "CONFIGURACIÓN DE DNS LOCAL"
    
    echo -e "${YELLOW}Para acceder a las aplicaciones desde tu navegador, necesitas configurar DNS local.${NC}"
    echo ""
    echo -e "${CYAN}Opción 1: Modificar /etc/hosts (Recomendado)${NC}"
    echo -e "Ejecuta como root:"
    echo -e "${GREEN}sudo echo \"$external_ip jenkins.ecommerce.local\" >> /etc/hosts${NC}"
    echo -e "${GREEN}sudo echo \"$external_ip grafana.ecommerce.local\" >> /etc/hosts${NC}"
    echo ""
    echo -e "${CYAN}Opción 2: Usar curl con headers${NC}"
    echo -e "Jenkins: ${GREEN}curl -H \"Host: jenkins.ecommerce.local\" http://$external_ip${NC}"
    echo -e "Grafana: ${GREEN}curl -H \"Host: grafana.ecommerce.local\" http://$external_ip${NC}"
    echo ""
}

# Mostrar URLs de acceso
show_access_urls() {
    local external_ip=$1
    
    show_header "URLs DE ACCESO"
    
    echo -e "${YELLOW}JENKINS:${NC}"
    echo -e "  URL: ${GREEN}http://jenkins.ecommerce.local${NC}"
    echo -e "  IP Directa: ${GREEN}http://$external_ip${NC} (con header Host: jenkins.ecommerce.local)"
    echo ""
    
    echo -e "${YELLOW}GRAFANA:${NC}"
    echo -e "  URL: ${GREEN}http://grafana.ecommerce.local${NC}"
    echo -e "  IP Directa: ${GREEN}http://$external_ip${NC} (con header Host: grafana.ecommerce.local)"
    echo ""
    
    echo -e "${YELLOW}CREDENCIALES:${NC}"
    echo -e "  Jenkins - Usuario: ${GREEN}admin${NC}, Contraseña: ${GREEN}$(kubectl exec --namespace tools -it svc/jenkins -c jenkins -- /bin/cat /run/secrets/additional/chart-admin-password 2>/dev/null || echo "No disponible")${NC}"
    echo -e "  Grafana - Usuario: ${GREEN}admin${NC}, Contraseña: ${GREEN}$(kubectl --namespace monitoring get secrets prometheus-grafana -o jsonpath="{.data.admin-password}" 2>/dev/null | base64 -d || echo "No disponible")${NC}"
    echo ""
}

# Probar conectividad
test_connectivity() {
    local external_ip=$1
    
    show_header "PRUEBA DE CONECTIVIDAD"
    
    echo -e "${CYAN}Probando Jenkins...${NC}"
    if curl -s -H "Host: jenkins.ecommerce.local" "http://$external_ip" | grep -q "Jenkins"; then
        show_info "Jenkins accesible ✓"
    else
        show_warning "Jenkins no accesible - puede estar iniciando"
    fi
    
    echo -e "${CYAN}Probando Grafana...${NC}"
    if curl -s -H "Host: grafana.ecommerce.local" "http://$external_ip" | grep -q "Grafana"; then
        show_info "Grafana accesible ✓"
    else
        show_warning "Grafana no accesible - puede estar iniciando"
    fi
    echo ""
}

# Función principal
main() {
    show_header "CONFIGURACIÓN DE ACCESO EXTERNO"
    
    # Obtener IP externa
    local external_ip=$(get_external_ip)
    
    if [ -z "$external_ip" ]; then
        show_error "No se pudo obtener la IP externa del LoadBalancer"
        show_info "Verificando estado del servicio..."
        kubectl get service -n ingress-nginx ingress-nginx-controller
        exit 1
    fi
    
    show_info "IP Externa del LoadBalancer: $external_ip"
    echo ""
    
    # Configurar DNS
    setup_dns "$external_ip"
    
    # Mostrar URLs
    show_access_urls "$external_ip"
    
    # Probar conectividad
    test_connectivity "$external_ip"
    
    show_header "INSTRUCCIONES FINALES"
    echo -e "${YELLOW}1.${NC} Configura el DNS local usando una de las opciones mostradas arriba"
    echo -e "${YELLOW}2.${NC} Abre tu navegador y ve a:"
    echo -e "   - ${GREEN}http://jenkins.ecommerce.local${NC} para Jenkins"
    echo -e "   - ${GREEN}http://grafana.ecommerce.local${NC} para Grafana"
    echo -e "${YELLOW}3.${NC} Usa las credenciales mostradas arriba para iniciar sesión"
    echo ""
    echo -e "${CYAN}Nota:${NC} Si las aplicaciones no cargan inmediatamente, espera unos minutos para que terminen de inicializar."
}

# Ejecutar función principal
main "$@"
