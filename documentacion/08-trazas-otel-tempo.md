# 08. Trazas Distribuidas con OpenTelemetry Collector y Grafana Tempo

![08. Trazas Distribuidas con OpenTelemetry Collector y Grafana Tempo](../assets/titulos/guia-08-trazas-otel-tempo.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 07 · Logs Loki/Alloy](07-logs-loki-alloy.md) · [09 · eBPF Hubble/Tetragon ➡️](09-ebpf-hubble-tetragon.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

Cuando una compra tarda 3 segundos o falla en una arquitectura de microservicios, ¿la culpa es del `frontend`, de `pagos-api` o de `postgres`? Las **trazas distribuidas** reconstruyen la cascada exacta (*waterfall*) de cada petición a través de todos los servicios usando un único identificador compartido: **`trace_id`**.

---

## 1. El Triángulo de la Observabilidad y el Pipeline OTel

> 🧠 **Cómo recordar OpenTelemetry + las 3 Señales:**
> - **Pipeline OTel (`R → P → E`):** **R**eceiver (`OTLP :4317/:4318`) → **P**rocessor (`memory_limiter` + `batch`) → **E**xporter (`Tempo`).
> - **Pegamento Universal (`trace_id`):** Métrica (**Prometheus**) detecta el síntoma → Log (**Loki**) muestra el `trace_id` del error → Traza (**Tempo**) revela exactamente qué *span* hijo tardó o falló.

```mermaid
flowchart LR
    classDef app fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef otel fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef store fill:#f3e5f5,stroke:#6a1b9a,stroke-width:2px,color:#4a148c;
    classDef viz fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;

    FE["🛒 checkout-frontend"]:::app
    API["🐍 pagos-api (:8080)"]:::app

    subgraph OTel ["📡 OpenTelemetry Collector"]
        R["1️⃣ Receiver OTLP (:4317 / :4318)"]:::otel
        P["2️⃣ Processor (memory_limiter + batch)"]:::otel
        E["3️⃣ Exporter OTLP"]:::otel
        R --> P --> E
    end

    TEMPO["⏱️ Grafana Tempo (:3200)"]:::store
    LOKI["📜 Grafana Loki (:3100)"]:::store
    GRAF["📊 Grafana (Salto Logs <-> Trazas)"]:::viz

    FE -->|"Header X-Trace-Id"| API
    FE -->|"Spans OTLP HTTP :4318"| R
    E -->|"gRPC :4317"| TEMPO
    API -->|"JSON con trace_id"| LOKI
    GRAF <-->|"TraceQL"| TEMPO
    GRAF <-->|"LogQL + Botón Tempo"| LOKI

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
    linkStyle 7 stroke:#ec4899,stroke-width:3px
```

---

## 2. Despliegue Paso a Paso

### Antes de empezar

Completa el Lab 06 y el Lab 07 para correlacionar trazas con solicitudes y registros. Confirma el kubeconfig antes de aplicar recursos. Ejecuta desde la raíz.

Completa el Lab 06 y el Lab 07 para poder correlacionar trazas con solicitudes y registros. Confirma el kubeconfig antes de aplicar recursos. Ejecuta los comandos desde la raíz.

> 💡 **Compatible con Zero-Trust:** El archivo [`cilium-network-policies.yaml`](../manifiestos/seguridad/cilium-network-policies.yaml) ya incluye las reglas `allow-loki-and-alloy`, `allow-otel-and-tempo` y `allow-tempo` para permitir la ingesta OTLP (`:4317`/`:4318`) y las consultas de Grafana (`:3100`/`:3200`).

Antes de instalar, comprueba con `kubectl get storageclass` que hay una clase predeterminada con aprovisionamiento dinámico. Loki y Tempo solicitan 5 Gi cada uno. Los tres PV estáticos del Lab 02 ya están reservados para otros servicios. Si el clúster solo tiene `localhost`, añade `--set persistence.enabled=false` al comando de Helm de este paso para usar almacenamiento efímero. Los datos se perderán al recrear el pod.

### Paso 1: Instalar Grafana Tempo con Helm

Esta guía usa Tempo 3 con el chart comunitario. Para un laboratorio nuevo, instala el chart en un volumen vacío. Si ya tienes Tempo 2 con datos que quieras conservar, respalda el volumen y planifica la migración antes de actualizar el release.
```bash
helm repo add grafana-community https://grafana-community.github.io/helm-charts
helm upgrade --install tempo grafana-community/tempo --version 3.2.2 \
  --namespace monitoring \
  -f manifiestos/lab-08-otel-tempo/01-tempo-values.yaml
```

### Paso 2: Desplegar OpenTelemetry Collector y el Datasource GitOps de Tempo
```bash
kubectl apply -f manifiestos/lab-08-otel-tempo/02-otel-collector.yaml
kubectl apply -f manifiestos/lab-08-otel-tempo/03-grafana-tempo-datasource.yaml
kubectl get pods -n monitoring -l 'app.kubernetes.io/name in (tempo, otel-collector)'
```

### Paso 3: Generar Trazas sintéticas (`checkout-frontend → pagos-api → postgres`)
El Job llama a `pagos-api` del Lab 06 y construye los tres spans. PostgreSQL es simulado. Espera a que Tempo y el Collector estén listos. Para repetir, espera los cinco minutos de limpieza automática del Job.
```bash
kubectl apply -f manifiestos/lab-08-otel-tempo/04-checkout-trace-generator.yaml
kubectl logs -n demo-app job/checkout-trace-generator -f
```

**Resultado esperado** — El Job imprime quince líneas `trace_id=...`. Al menos algunas solicitudes terminan con HTTP 500 de manera intencional. Grafana Explore debe encontrar la misma traza en Tempo y el evento relacionado en Loki.

Consulta el identificador completo en Loki:

```logql
{namespace="demo-app", app="pagos-api"} | json | trace_id != ""
```

Si no se recibe la traza, verifica la disponibilidad del Collector y sus logs. Si hay traza pero no enlace, revisa las fuentes de datos y el campo `trace_id` del evento.

---

## 3. Verificación: Salto en 1 Clic de Loki a Tempo y Viceversa

1. Copia cualquiera de los `trace_id` impresos por el Job ( o abre **Grafana → Explore → Loki** y ejecuta `{namespace="demo-app", app="pagos-api"} | json`).
2. Despliega la línea de pagos-api que contiene ese ID del Job: verás el campo derivado **`TraceID`** con el botón azul **`Tempo`**.
3. Al hacer clic en **`Tempo`**, Grafana abrirá a la derecha el diagrama de cascada con los **3 spans anidados**:
   - `checkout-frontend`: `POST /checkout`
   - `pagos-api`: `GET /orders`
   - `pagos-api`: `SELECT orders FROM postgres` (marcando en rojo `db_connection_timeout` en las trazas fallidas).

## Limpieza

En Kind conserva Tempo y Collector para los labs avanzados y la prueba smoke. En un entorno aislado, elimina el Job y los recursos del Lab 08 cuando termines. Detén port-forwards con Ctrl+C.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 07 · Logs Loki/Alloy](07-logs-loki-alloy.md) · [09 · eBPF Hubble/Tetragon ➡️](09-ebpf-hubble-tetragon.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
