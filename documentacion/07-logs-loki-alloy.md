# 07. Centralización de Logs con Grafana Loki y Grafana Alloy

![07. Centralización de Logs con Grafana Loki y Grafana Alloy](../assets/titulos/guia-07-logs-loki-alloy.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 06 · Métricas RED](06-instrumentacion-red-alertas.md) · [08 · Trazas OTel/Tempo ➡️](08-trazas-otel-tempo.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

Las métricas (**Prometheus**) te dicen **qué** se rompió y **cuándo** (`5xx > 5%`), pero los logs (**Loki**) te dicen **por qué** (`db_connection_timeout`). En este laboratorio desplegarás **Grafana Loki** junto con **Grafana Alloy** (el recolector moderno que reemplaza a Promtail) y lo conectarás a Grafana como código.

---

## 1. Arquitectura de Loki: "Como Prometheus, pero para Logs"

A diferencia de Elasticsearch (que indexa cada palabra de cada línea de log consumiendo gigabytes de RAM), **Loki solo indexa las etiquetas (`labels`)** y comprime el texto crudo en bloques.

> 🧠 **Regla de Oro de Cardinalidad en Loki (Fácil de Recordar):**
> - ✅ **SÍ va en etiquetas (`labels`):** `namespace`, `app`, `container` (pocos valores únicos → índice diminuto y veloz).
> - ❌ **NUNCA va en etiquetas:** `trace_id`, `user_id`, `ip`, `latency_ms` (millones de valores → se filtran al vuelo con `| json` en **LogQL**).

```mermaid
flowchart LR
    classDef pod fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef agent fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef store fill:#f3e5f5,stroke:#6a1b9a,stroke-width:2px,color:#4a148c;
    classDef viz fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;

    APP["🐍 Pod pagos-api - stdout JSON"]:::pod
    ALLOY["🔄 1️⃣ Grafana Alloy (Deployment de una réplica) - Extrae namespace, app, pod"]:::agent
    LOKI["📜 2️⃣ Grafana Loki (:3100) - Índice TSDB + Chunks comprimidos"]:::store
    DS["📄 3️⃣ ConfigMap GitOps - grafana_datasource=1"]:::viz
    GRAF["📊 4️⃣ Grafana Explore (LogQL) - Salto directo a TraceID"]:::viz

    APP -->|"Logs stdout"| ALLOY
    ALLOY -->|"HTTP Push /loki/api/v1/push"| LOKI
    DS -.->|"Registra Datasource Loki"| GRAF
    GRAF -->|"Consulta LogQL (:3100)"| LOKI

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
```

---

## 2. Despliegue Paso a Paso

### Antes de empezar

Completa los labs 06 y 08 y confirma el kubeconfig del clúster de práctica. Loki requiere almacenamiento dinámico o el modo efímero indicado. Ejecuta desde la raíz.

Completa los labs 06 y 08 y confirma el kubeconfig del clúster de práctica. El chart requiere almacenamiento dinámico para Loki. Ejecuta desde la raíz del repositorio.

Antes de instalar, comprueba con `kubectl get storageclass` que hay una clase predeterminada con aprovisionamiento dinámico. Loki y Tempo solicitan 5 Gi cada uno. Los tres PV estáticos del Lab 02 ya están reservados para otros servicios. Si el clúster solo tiene `localhost`, añade `--set singleBinary.persistence.enabled=false` al comando de Helm de este paso para usar almacenamiento efímero. Los datos se perderán al recrear el pod.

### Paso 1: Añadir el Repositorio Oficial de Grafana e Instalar Loki
```bash
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update

helm upgrade --install loki grafana/loki --version 7.7.0 \
  --namespace monitoring \
  -f manifiestos/lab-07-loki-alloy/01-loki-values.yaml
```

### Paso 2: Desplegar Grafana Alloy para Recolectar Logs de Pods
```bash
helm upgrade --install alloy grafana/alloy --version 1.16.1 \
  --namespace monitoring \
  -f manifiestos/lab-07-loki-alloy/02-alloy-values.yaml
```

### Paso 3: Registrar Loki en Grafana Automáticamente (GitOps Sidecar)
```bash
kubectl apply -f manifiestos/lab-07-loki-alloy/03-grafana-loki-datasource.yaml
kubectl get pods -n monitoring -l 'app.kubernetes.io/name in (loki, alloy)'
```

**Resultado esperado** — Loki y Alloy muestran pods disponibles. Genera pedidos con `scripts/carga.sh normal`, abre Grafana Explore, selecciona Loki y consulta:

```logql
{namespace="demo-app", app="pagos-api"} | json
```

Debe aparecer un evento JSON con `service`, `status`, `latency_ms` y `trace_id`. Si no aparece, revisa permisos y logs de Alloy, y el estado de Loki.

---

## 3. Consultas Prácticas en LogQL (Correlación Métricas ↔ Logs)

Con Alloy listo, ejecuta `scripts/carga.sh errores` para generar logs nuevos. Alloy lee los pods de `demo-app` mediante la API. Mantén una sola réplica para evitar lecturas duplicadas.

## Limpieza

En el recorrido Kind, conserva Loki y Alloy para los labs 08 y 10. Al terminar toda la práctica, `make clean` elimina el clúster dedicado. En una instalación aislada, elimina los releases Loki y Alloy solo tras guardar las evidencias.

Abre **Grafana → Explore**, selecciona el origen de datos **`Loki`** y prueba estas 3 consultas progresivas sobre el tráfico del **Lab 06**:

```logql
# 1. Ver todos los logs estructurados de pagos-api
{namespace="demo-app", app="pagos-api"}

# 2. Parsear JSON al vuelo y filtrar únicamente errores HTTP 500
{namespace="demo-app", app="pagos-api"} | json | status = 500

# 3. Calcular desde los propios logs cuántas fallas por minuto ocurren por Pod
sum by (pod) (count_over_time({namespace="demo-app", app="pagos-api"} | json | level="error" [1m]))
```

> 🔗 **Puente al Lab 08:** Observa que nuestro `ConfigMap` (`03-grafana-loki-datasource.yaml`) ya incluye `derivedFields` para detectar `"trace_id"` dentro de cada línea JSON y mostrar un botón **`Tempo`** que abre la traza distribuida con un clic.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 06 · Métricas RED](06-instrumentacion-red-alertas.md) · [08 · Trazas OTel/Tempo ➡️](08-trazas-otel-tempo.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
