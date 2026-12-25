# 06. Instrumentación de Aplicaciones: Método RED, `ServiceMonitor` y Alertas

![06. Instrumentación de Aplicaciones: Método RED, ServiceMonitor y Alertas](../assets/titulos/guia-06-instrumentacion-red-alertas.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 05 · Prometheus Linux](../prometheus-linux/README.md) · [07 · Logs Loki/Alloy ➡️](07-logs-loki-alloy.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

Monitorear CPU y RAM de los nodos no basta: un servidor puede tener 15% de CPU y aun así devolver **100% de errores HTTP 500** a tus usuarios. En este laboratorio desplegarás un microservicio real (`pagos-api`), recolectarás sus métricas de negocio con `ServiceMonitor`, crearás reglas de alerta con `PrometheusRule` y aprovisionarás su tablero en Grafana vía GitOps.

---

## 1. El Método RED (Fácil de Recordar)

Para cualquier microservicio HTTP o gRPC, recuerda las **3 señales RED** propuestas por Tom Wilkie:

> 🧠 **Regla mnemotécnica (`R-E-D`):**
> - **R — Rate (Tráfico):** ¿Cuántas peticiones por segundo estamos recibiendo? (`rate(pagos_http_requests_total[1m])`)
> - **E — Errors (Errores):** ¿Qué porcentaje de esas peticiones está fallando (`5xx`)?
> - **D — Duration (Latencia):** ¿Cuánto tarda el percentil 95 (`P95`) de los usuarios? (`histogram_quantile(0.95, ...)`)

```mermaid
flowchart LR
    classDef app fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef crd fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef core fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef alert fill:#ffebee,stroke:#c62828,stroke-width:2px,color:#b71c1c;

    subgraph AppNS ["📦 Namespace: demo-app (PSS: restricted)"]
        POD["🐍 pagos-api (UID 10001) - :8080/orders y /metrics"]:::app
        SVC["🔌 Service: pagos-api (:8080)"]:::app
        SVC --> POD
    end

    subgraph MonNS ["🛡️ Namespace: monitoring"]
        SM["📡 1️⃣ ServiceMonitor - pagos-api-monitor"]:::crd
        PROM["🔥 2️⃣ Prometheus (:9090)"]:::core
        PR["🧠 3️⃣ PrometheusRule - Recording + Alertas RED"]:::crd
        AM["🚨 4️⃣ Alertmanager (:9093)"]:::alert
        CM["📄 5️⃣ ConfigMap - grafana_dashboard=1"]:::crd
        GF["📊 6️⃣ Grafana - Tablero RED"]:::core
    end

    SM -.->|"Descubre endpoints"| SVC
    PROM -->|"Scrape cada 15s"| POD
    PR -.->|"Evalúa Error > 5% y P95 > 0.5s"| PROM
    PROM -->|"Dispara PagosApiHighErrorRate"| AM
    CM -.->|"Sidecar GitOps"| GF
    GF -->|"Consulta métricas RED"| PROM

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
```

---

## 2. Despliegue Paso a Paso

### Antes de empezar

Requiere el stack Prometheus/Grafana del Lab 02, la ruta de Grafana del Lab 04 y conexión al clúster de práctica. Desde la raíz, exporta el kubeconfig Kind en cada terminal nueva y confirma el contexto.

### Paso 1 · Comprobar el contexto y los prerrequisitos

Ejecuta desde la raíz del repositorio. Para Kind, exporta KUBECONFIG en cada terminal nueva. Requiere que el stack Prometheus ya esté instalado.

```bash
kubectl config current-context
kubectl get namespace demo-app monitoring
```

### Paso 2 · Aplicar la aplicación

Aplica el Deployment, Service y Namespace:

```bash
kubectl apply -f manifiestos/lab-06-red-metrics/01-pagos-api.yaml
kubectl rollout status deployment/pagos-api -n demo-app --timeout=180s
```

### Paso 3 · Configurar scraping, alertas y dashboard

```bash
kubectl apply -f manifiestos/lab-06-red-metrics/02-servicemonitor.yaml
kubectl apply -f manifiestos/lab-06-red-metrics/03-prometheusrule.yaml
kubectl apply -f manifiestos/lab-06-red-metrics/04-grafana-dashboard.yaml
```

**Resultado esperado** — `kubectl get deployment pagos-api -n demo-app` muestra `2/2` disponibles. Tras uno o dos ciclos de scrape, Prometheus muestra dos targets UP. Grafana carga el panel RED. Si faltan targets, comprueba labels del Service, namespaceSelector del ServiceMonitor y el puerto `http-metrics`.

> 💡 **Verificación rápida:** En la interfaz de Prometheus ve a **Status → Targets** y confirma que `serviceMonitor/monitoring/pagos-api-monitor/0` aparece con sus **2 réplicas en estado `UP`**. En Grafana encontrarás automáticamente el tablero **`Lab 06 - Pagos API (Metodo RED)`**.

---

**Resultado esperado** — El Deployment muestra dos réplicas disponibles. En Prometheus aparecen dos targets `pagos-api` con estado `UP`. En Grafana aparece el tablero **Lab 06 - Pagos API (Metodo RED)**. El scraping tarda uno o dos ciclos.

Si faltan targets, comprueba el label del Service, el selector y el puerto nombrado `http-metrics`. Si el Pod no inicia, consulta `kubectl describe pod` y `kubectl logs`.

## 4. Prueba de fuego: tráfico normal y errores

### A. Simular tráfico normal (`HTTP 200`)
```bash
scripts/carga.sh normal
```

## Limpieza

En el recorrido acumulativo conserva el Deployment para los labs 07–10. Al final, `make clean` elimina el clúster dedicado. En un clúster aislado elimina los recursos del Lab 06 solo cuando los labs dependientes ya terminaron, y confirma el contexto antes de aplicar la limpieza.

### B. Inyectar fallos (`HTTP 500`) para disparar `PagosApiHighErrorRate`
Abre una prueba de errores durante unos 2 minutos y medio (superando el umbral `> 5%` por `for: 1m`):
```bash
scripts/carga.sh errores
```

Para probar `PagosApiHighLatencyP95`, ejecuta `scripts/carga.sh latencia`. Cada petición tarda unos 800 ms. Los scripts requieren permiso de `kubectl exec` y usan Python dentro de una réplica para llamar al Service.

### C. Observar el Ciclo de la Alerta (`Inactive → Pending → Firing`)
1. En Prometheus ve a **Alerts** y observa cómo `PagosApiHighErrorRate` pasa de amarillo (**`Pending`**) a rojo (**`Firing`**) al cumplirse `1m`.
2. En Grafana abre **`Lab 06 - Pagos API (Metodo RED)`**: el medidor **E - Errors** pasará a rojo y las líneas estructuradas JSON en `kubectl logs -n demo-app -l app=pagos-api` mostrarán el motivo exacto (`db_connection_timeout simulated`), ¡que correlacionaremos en el **Lab 07 con Loki**!

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 05 · Prometheus Linux](../prometheus-linux/README.md) · [07 · Logs Loki/Alloy ➡️](07-logs-loki-alloy.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
