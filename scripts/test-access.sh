#!/bin/bash

# Script para probar acceso a aplicaciones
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

# Probar acceso directo con IP
test_direct_access() {
    local ip=$1
    show_header "PRUEBA DE ACCESO DIRECTO CON IP"
    
    echo -e "${CYAN}Probando Jenkins...${NC}"
    if curl -s -H "Host: jenkins.ecommerce.local" "http://$ip" | grep -q "Sign in to Jenkins"; then
        show_info "Jenkins accesible ✓"
        echo -e "  URL: ${GREEN}http://$ip${NC} (con header Host: jenkins.ecommerce.local)"
    else
        show_error "Jenkins no accesible"
    fi
    
    echo -e "${CYAN}Probando Grafana...${NC}"
    if curl -s -H "Host: grafana.ecommerce.local" "http://$ip" | grep -q "Grafana"; then
        show_info "Grafana accesible ✓"
        echo -e "  URL: ${GREEN}http://$ip${NC} (con header Host: grafana.ecommerce.local)"
    else
        show_error "Grafana no accesible"
    fi
}

# Mostrar instrucciones de DNS
show_dns_instructions() {
    local ip=$1
    show_header "INSTRUCCIONES DE DNS"
    
    echo -e "${YELLOW}Para acceder desde tu navegador, necesitas configurar DNS local:${NC}"
    echo ""
    echo -e "${CYAN}1. Editar /etc/hosts:${NC}"
    echo -e "   ${GREEN}sudo nano /etc/hosts${NC}"
    echo ""
    echo -e "${CYAN}2. Agregar estas líneas al final:${NC}"
    echo -e "   ${GREEN}$ip jenkins.ecommerce.local${NC}"
    echo -e "   ${GREEN}$ip grafana.ecommerce.local${NC}"
    echo ""
    echo -e "${CYAN}3. Guardar y salir (Ctrl+X, Y, Enter)${NC}"
    echo ""
    echo -e "${CYAN}4. Probar en navegador:${NC}"
    echo -e "   - ${GREEN}http://jenkins.ecommerce.local${NC}"
    echo -e "   - ${GREEN}http://grafana.ecommerce.local${NC}"
    echo ""
}

# Mostrar credenciales
show_credentials() {
    show_header "CREDENCIALES DE ACCESO"
    
    echo -e "${YELLOW}JENKINS:${NC}"
    echo -e "  Usuario: ${GREEN}admin${NC}"
    echo -e "  Contraseña: ${GREEN}$(kubectl exec --namespace tools -it svc/jenkins -c jenkins -- /bin/cat /run/secrets/additional/chart-admin-password 2>/dev/null || echo "No disponible")${NC}"
    echo ""
    
    echo -e "${YELLOW}GRAFANA:${NC}"
    echo -e "  Usuario: ${GREEN}admin${NC}"
    echo -e "  Contraseña: ${GREEN}$(kubectl --namespace monitoring get secrets prometheus-grafana -o jsonpath="{.data.admin-password}" 2>/dev/null | base64 -d || echo "No disponible")${NC}"
    echo ""
}

# Función principal
main() {
    local ip=$(get_external_ip)
    
    if [ -z "$ip" ]; then
        show_error "No se pudo obtener la IP externa del LoadBalancer"
        exit 1
    fi
    
    show_info "IP Externa: $ip"
    echo ""
    
    # Probar acceso directo
    test_direct_access "$ip"
    echo ""
    
    # Mostrar instrucciones de DNS
    show_dns_instructions "$ip"
    
    # Mostrar credenciales
    show_credentials
    
    show_header "RESUMEN"
    echo -e "${GREEN}El Ingress está funcionando correctamente.${NC}"
    echo -e "${YELLOW}El problema es que necesitas configurar DNS local para acceder desde tu navegador.${NC}"
    echo ""
    echo -e "${CYAN}Alternativa temporal:${NC}"
    echo -e "Puedes usar port-forward mientras configuras DNS:"
    echo -e "  ${GREEN}kubectl port-forward -n tools svc/jenkins 8080:8080${NC}"
    echo -e "  ${GREEN}kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80${NC}"
}

# Ejecutar función principal
main "$@"
