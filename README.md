# Aplicaciones Kubernetes - E-commerce DevOps

Este repositorio contiene la configuración y scripts para desplegar herramientas de monitoreo, CI/CD y observabilidad en un cluster de Kubernetes usando Helm y Helmfile.

## Estructura del Proyecto

```
k8s-apps/
├── helmfile/                    # Configuración de Helmfile
│   └── helmfile.yaml           # Orquestación de aplicaciones
├── config/                     # Configuraciones por ambiente
│   ├── development/            # Configuración de desarrollo
│   ├── staging/               # Configuración de staging
│   └── production/            # Configuración de producción
├── scripts/                    # Scripts de automatización
│   ├── deploy-apps.sh         # Desplegar aplicaciones
│   └── setup-ingress.sh       # Configurar ingress
├── charts/                     # Charts personalizados (futuro)
└── manifests/                  # Manifiestos Kubernetes (futuro)
```

## Aplicaciones Incluidas

### Herramientas de Monitoreo
- **Prometheus**: Métricas y alertas
- **Grafana**: Dashboards y visualización
- **AlertManager**: Gestión de alertas

### Herramientas de CI/CD
- **Jenkins**: Automatización de pipelines
- **KEDA**: Autoscaling basado en eventos

### Herramientas de Observabilidad
- **Elasticsearch**: Almacenamiento de logs
- **Kibana**: Visualización de logs
- **Jaeger**: Tracing distribuido

### Bases de Datos y Cache
- **PostgreSQL**: Base de datos principal
- **Redis**: Cache y message queue

### Networking
- **Ingress Nginx**: Controlador de ingress
- **Cert-Manager**: Gestión de certificados SSL

## Prerequisitos

### Herramientas Requeridas
```bash
# Instalar kubectl
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Instalar Helm
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Instalar Helmfile
curl -L https://github.com/helmfile/helmfile/releases/download/v0.156.0/helmfile_0.156.0_linux_amd64.tar.gz | tar -xz
sudo mv helmfile /usr/local/bin/
```

### Configuración del Cluster
```bash
# Conectar al cluster GKE
gcloud container clusters get-credentials ecommerce-devops-cluster --region us-central1 --project ecommerce-backend-1760307199

# Verificar conexión
kubectl cluster-info
```

## Despliegue Rápido

### 1. Instalar Prerequisitos
```bash
./scripts/deploy-apps.sh install
```

### 2. Desplegar Aplicaciones
```bash
# Desplegar ambiente de desarrollo
./scripts/deploy-apps.sh development deploy

# Ver estado
./scripts/deploy-apps.sh development status
```

### 3. Configurar Ingress
```bash
# Configurar acceso externo
./scripts/setup-ingress.sh development setup

# Ver estado del ingress
./scripts/setup-ingress.sh development status
```

## URLs de Acceso

Una vez desplegado, las aplicaciones estarán disponibles en:

| Aplicación | URL | Usuario | Contraseña |
|------------|-----|---------|------------|
| **Jenkins** | https://jenkins.dev.ecommerce.local | admin | admin123 |
| **Grafana** | https://grafana.dev.ecommerce.local | admin | admin123 |
| **Kibana** | https://kibana.dev.ecommerce.local | - | - |
| **Jaeger** | https://jaeger.dev.ecommerce.local | - | - |

## Comandos Útiles

### Gestión de Aplicaciones
```bash
# Desplegar aplicaciones
./scripts/deploy-apps.sh development deploy

# Ver estado
./scripts/deploy-apps.sh development status

# Ver logs
./scripts/deploy-apps.sh development logs jenkins
./scripts/deploy-apps.sh development logs grafana

# Destruir aplicaciones
./scripts/deploy-apps.sh development destroy
```

### Gestión de Ingress
```bash
# Configurar ingress
./scripts/setup-ingress.sh development setup

# Ver estado del ingress
./scripts/setup-ingress.sh development status

# Limpiar configuración
./scripts/setup-ingress.sh development cleanup
```

### Comandos de Kubernetes
```bash
# Ver todos los pods
kubectl get pods --all-namespaces

# Ver servicios
kubectl get services --all-namespaces

# Ver ingress
kubectl get ingress --all-namespaces

# Ver logs de una aplicación
kubectl logs -n tools -l app.kubernetes.io/name=jenkins
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana
```

## Configuración por Ambiente

### Desarrollo
- **Recursos**: Limitados para desarrollo
- **Persistencia**: Volúmenes pequeños
- **Seguridad**: Configuración básica
- **Dominio**: dev.ecommerce.local

### Staging
- **Recursos**: Intermedios
- **Persistencia**: Volúmenes medianos
- **Seguridad**: Configuración intermedia
- **Dominio**: staging.ecommerce.local

### Producción
- **Recursos**: Altos para producción
- **Persistencia**: Volúmenes grandes
- **Seguridad**: Configuración robusta
- **Dominio**: ecommerce.local

## Monitoreo y Observabilidad

### Métricas
- **Prometheus**: Recolecta métricas del cluster y aplicaciones
- **Grafana**: Visualiza métricas en dashboards
- **AlertManager**: Envía alertas basadas en reglas

### Logs
- **Elasticsearch**: Almacena logs centralizados
- **Kibana**: Visualiza y analiza logs
- **Fluentd**: Recolecta logs de pods

### Tracing
- **Jaeger**: Traza requests a través de microservicios
- **OpenTelemetry**: Instrumentación de aplicaciones

## CI/CD con Jenkins

### Configuración Inicial
1. Acceder a Jenkins: https://jenkins.dev.ecommerce.local
2. Usuario: admin / Contraseña: admin123
3. Configurar plugins necesarios
4. Crear pipelines para microservicios

### Pipelines Recomendados
- **Build**: Compilar y testear código
- **Package**: Crear imágenes Docker
- **Deploy**: Desplegar en Kubernetes
- **Monitor**: Verificar salud de aplicaciones

## Autoscaling con KEDA

### Escaladores Configurados
- **CPU/Memory**: Escalado basado en recursos
- **Prometheus**: Escalado basado en métricas
- **Redis**: Escalado basado en cola de mensajes
- **PostgreSQL**: Escalado basado en métricas de DB

### Configuración de Ejemplo
```yaml
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: order-processor-scaler
spec:
  scaleTargetRef:
    name: order-processor
  minReplicaCount: 0
  maxReplicaCount: 10
  triggers:
  - type: prometheus
    metadata:
      serverAddress: http://prometheus-server.monitoring.svc.cluster.local
      metricName: order_queue_length
      threshold: '5'
```

## Troubleshooting

### Problemas Comunes

#### 1. Aplicaciones no accesibles
```bash
# Verificar estado de pods
kubectl get pods --all-namespaces

# Verificar servicios
kubectl get services --all-namespaces

# Verificar ingress
kubectl get ingress --all-namespaces
```

#### 2. Problemas de DNS
```bash
# Verificar /etc/hosts
cat /etc/hosts | grep ecommerce

# Verificar resolución DNS
nslookup jenkins.dev.ecommerce.local
```

#### 3. Problemas de certificados SSL
```bash
# Verificar certificados
kubectl get certificates --all-namespaces

# Ver logs de cert-manager
kubectl logs -n cert-manager -l app=cert-manager
```

### Logs de Aplicaciones
```bash
# Jenkins
kubectl logs -n tools -l app.kubernetes.io/name=jenkins

# Grafana
kubectl logs -n monitoring -l app.kubernetes.io/name=grafana

# Prometheus
kubectl logs -n monitoring -l app.kubernetes.io/name=prometheus
```

## Próximos Pasos

### 1. Desplegar Microservicios
- Crear charts para microservicios
- Configurar pipelines de CI/CD
- Implementar service mesh

### 2. Mejorar Seguridad
- Configurar RBAC
- Implementar network policies
- Agregar secret management

### 3. Optimizar Recursos
- Configurar resource quotas
- Implementar HPA
- Optimizar costos

## Contribución

1. Fork el repositorio
2. Crear feature branch
3. Hacer cambios
4. Crear pull request

## Licencia

MIT License - Ver LICENSE file para detalles.

---

**Última actualización**: Enero 2025
**Versión**: 1.0
**Mantenido por**: Equipo de DevOps
