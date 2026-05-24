# Monitoreo en Kubernetes con Prometheus y Grafana (Cilium CNI & Gateway API)

Este repositorio contiene la documentación detallada y los manifiestos de Kubernetes listos para producción para desplegar una solución completa de observabilidad en el cluster **`labs.iximuiz`**. 

La arquitectura implementa los estándares más modernos de la industria, aprovechando el potencial de **eBPF a través de Cilium CNI**, la modularidad de **Prometheus Operator** y la nueva especificación de **Gateway API** para la exposición de servicios.

---

## 🗺️ Índice de Documentación

La documentación se divide en cuatro guías secuenciales diseñadas para explicar tanto el "cómo" (implementación) como el "por qué" (arquitectura y decisiones de diseño):

1. **[01. Introducción y Arquitectura de Componentes](documentacion/01-introduccion-y-arquitectura.md)**
   * Análisis técnico detallado de cada componente de la pila (Prometheus, Alertmanager, Node Exporter, Kube-State-Metrics y Grafana).
   * Diagrama del flujo de datos de métricas e interacción entre servicios.
2. **[02. Instalación y Mejores Prácticas de Prometheus Operator](documentacion/02-instalacion-prometheus.md)**
   * Guía de despliegue de `kube-prometheus-stack` mediante Helm.
   * Ajustes óptimos de persistencia, límites de recursos (CPU/Memoria), retención de datos e ingestión eficiente.
3. **[03. Instalación, Aprovisionamiento y Tableros en Grafana](documentacion/03-instalacion-grafana.md)**
   * Despliegue de Grafana y aprovisionamiento automático de Data Sources (Prometheus) y Dashboards interactivos como código (GitOps).
4. **[04. Exposición Segura de Servicios mediante Gateway API y Cilium](documentacion/04-exposicion-gateway-api.md)**
   * Comparativa técnica entre Ingress tradicional y Gateway API.
   * Configuración paso a paso de recursos `Gateway` y `HTTPRoute` controlados por Cilium para exponer Prometheus y Grafana sin necesidad de controladores externos (como Nginx).

---

## 🚀 Arquitectura de Referencia

La arquitectura se fundamenta en tres pilares de alto rendimiento:

```mermaid
graph TD
    subgraph "Tráfico Externo"
        Client[Cliente Web / Operador]
    end

    subgraph "Controlador Cilium (Cilium Gateway API)"
        GW[Gateway: cilium-gateway]
        RouteProm[HTTPRoute: prometheus.labs.iximuiz]
        RouteGraf[HTTPRoute: grafana.labs.iximuiz]
    end

    subgraph "Namespace: monitoring"
        PromOp[Prometheus Operator]
        PromSvc[Service: Prometheus Operated]
        PromTSDB[(Prometheus TSDB PVC)]
        GrafSvc[Service: Grafana]
        GrafDB[(Grafana DB PVC)]
        AlertM[Alertmanager]
        
        PromSvc --> PromTSDB
        GrafSvc --> GrafDB
    end

    subgraph "Nodos del Cluster (Kubernetes)"
        NodeExp[Node Exporter]
        KSM[Kube-State-Metrics]
    end

    %% Flujo de Exposición (Gateway API)
    Client --> GW
    GW --> RouteProm
    GW --> RouteGraf
    RouteProm --> PromSvc
    RouteGraf --> GrafSvc

    %% Flujo de Métricas
    PromSvc -- Scrape L7 (eBPF) --> NodeExp
    PromSvc -- Scrape L7 (eBPF) --> KSM
    PromSvc -- Scrape L7 (eBPF) --> PromOp
    GrafSvc -- Query PromQL --> PromSvc
    PromSvc -- Alertas --> AlertM
```

---

## 🔒 Seguridad e Isolation (eBPF)

Al utilizar **Cilium CNI**, evitamos la sobrecarga de rendimiento asociada a las reglas de IPTables tradicionales en Kubernetes. Además, implementamos seguridad robusta con **CiliumNetworkPolicy**:
* **Aislamiento Zero-Trust**: Por defecto se deniega todo el tráfico no explícito en el espacio de nombres `monitoring`.
* **Seguridad L7**: Permite aplicar inspección y filtrado HTTP en las conexiones que llegan a los Prometheus Servers y Grafana.
* **Seguridad de Pods**: Restricciones de contexto de seguridad a nivel de sistema operativo para ejecutar contenedores con privilegios mínimos y usuarios no-root.

---

## 🛠️ Comienzo Rápido (Orden de Despliegue)

Para desplegar los manifiestos incluidos en este repositorio en el cluster `labs.iximuiz`, sigue el siguiente orden:

```bash
# 1. Crear el namespace
kubectl apply -f manifiestos/prometheus-operator/namespace.yaml

# 2. Desplegar Kube-Prometheus-Stack con Helm y nuestros valores optimizados
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm install prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  -f manifiestos/prometheus-operator/values.yaml

# 3. Aplicar políticas de red para asegurar el Namespace mediante Cilium
kubectl apply -f manifiestos/seguridad/cilium-network-policies.yaml

# 4. Desplegar la Gateway y Rutas HTTP (Gateway API) para acceso externo
kubectl apply -f manifiestos/gateway-api/gateway.yaml
kubectl apply -f manifiestos/gateway-api/prometheus-route.yaml
kubectl apply -f manifiestos/gateway-api/grafana-route.yaml
```
