# 01. Introducción y Arquitectura de Componentes de Observabilidad

![01. Introducción y Arquitectura de Componentes de Observabilidad](../assets/titulos/guia-01-introduccion-y-arquitectura.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 00 · Entorno](00-preparacion-entorno.md) · [02 · Prometheus ➡️](02-instalacion-prometheus.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Explicar cómo una aplicación expone métricas y cómo Prometheus y Grafana las convierten en información observable.

## Antes de empezar

Esta primera práctica es conceptual. Para probar los comandos de los labs siguientes, prepara un entorno siguiendo [Preparar el entorno](00-preparacion-entorno.md).

## Arquitectura del recorrido

---

## 1. El concepto de monitoreo basado en Pull

A diferencia de los sistemas tradicionales basados en empuje (push) donde los agentes envían métricas a un servidor centralizado, Prometheus funciona principalmente bajo un modelo de **extracción (pull)**:
* **Pull (Extracción)**: Prometheus inicia periódicamente peticiones HTTP GET contra puertos específicos expuestos por las aplicaciones (los "endpoints de métricas").
* **Beneficios en Kubernetes**:
  * **Sin sobrecarga en apps**: Si la base de datos de Prometheus se satura, el servidor disminuye el ritmo de consultas o se detiene, pero las aplicaciones del cluster no se ven afectadas ni acumulan métricas en memoria.
  * **Descubrimiento de Servicios Activo**: Prometheus consulta continuamente al Servidor de API (API Server) de Kubernetes para detectar dinámicamente nuevos Pods o Services creados, autoconfigurando el raspado (scraping) sin reinicios.
  * **Validación de salud integrada**: Si Prometheus no puede realizar la consulta HTTP, inmediatamente sabe que el servicio está caído o saturado (monitoreo y salud en una sola acción).

---

## 2. El Rol del Prometheus Operator

En entornos de Kubernetes complejos, configurar Prometheus de forma manual (mediante ConfigMaps extensos y despliegues estáticos) es insostenible y propenso a errores. El **Prometheus Operator** resuelve esto introduciendo el concepto de **Custom Resource Definitions (CRDs)**, transformando la infraestructura de monitoreo en código declarativo nativo.

El Operator gestiona 4 recursos clave que puedes memorizar como **Motor, Radar y Cerebro**:

```mermaid
flowchart LR
    classDef crd fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef op fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef pod fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;

    subgraph CRDs ["📜 Tus Manifiestos Declarativos (CRDs)"]
        P["⚙️ Prometheus (El Motor)"]:::crd
        SM["📡 ServiceMonitor (Radar de Services)"]:::crd
        PM["📡 PodMonitor (Radar de Pods)"]:::crd
        PR["🧠 PrometheusRule (Cerebro de Alertas)"]:::crd
    end

    OP["🤖 Prometheus Operator"]:::op
    STS["🗄️ StatefulSet Prometheus (:9090)"]:::pod

    P --> OP
    SM --> OP
    PM --> OP
    PR --> OP
    OP -->|"Genera y recarga config en caliente"| STS

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
```

### A. El Recurso `Prometheus`
Define un despliegue de servidores Prometheus administrados como un `StatefulSet`. El Operator lee esta especificación para aprovisionar los pods de Prometheus, montar los volúmenes persistentes y configurar la retención de datos.

### B. El Recurso `ServiceMonitor`
Define de forma declarativa cómo se debe monitorear un grupo de Kubernetes `Services`. 
* En lugar de configurar direcciones IP o nombres DNS manualmente en Prometheus, creas un `ServiceMonitor` indicando qué etiquetas (`labels`) del servicio buscar y en qué puerto consultar las métricas.
* El Operator detecta automáticamente este recurso, valida su formato y reconfigura Prometheus en caliente (sin tiempo de inactividad) para que comience a raspar el nuevo servicio.

### C. El Recurso `PodMonitor`
Es idéntico a `ServiceMonitor`, pero realiza el descubrimiento de objetivos a nivel de `Pods` directamente, saltándose la capa del Service. Es útil para demonios o trabajos por lotes que no están expuestos detrás de un balanceador de carga interno.

### D. El Recurso `PrometheusRule`
Define reglas de alertas (Alerting Rules) y reglas de grabación (Recording Rules).
* **Alerting Rules**: Expresiones PromQL que, de cumplirse (por ejemplo, `container_memory_working_set_bytes > 90%`), indican a Prometheus que genere una alerta y la envíe al Alertmanager.
* **Recording Rules**: Permiten pre-calcular consultas PromQL costosas y guardar el resultado como una nueva serie temporal, mejorando drásticamente el rendimiento de los dashboards de Grafana.

---

## 3. Desglose detallado de Componentes

La siguiente tabla resume los componentes de software esenciales que componen nuestra arquitectura de observabilidad:

| Componente | Rol Principal | Mecanismo de Funcionamiento |
| :--- | :--- | :--- |
| **Prometheus Server** | Motor Central / TSDB | Extrae métricas vía HTTP, procesa consultas PromQL, evalúa reglas de alerta y almacena datos en su base de datos de series temporales. |
| **Alertmanager** | Gestión de Ciclo de Alertas | Recibe alertas de Prometheus, las agrupa, elimina duplicados, aplica políticas de silencio (silencing) y las envía a integraciones (Slack, PagerDuty, Webhooks). |
| **kube-state-metrics** | Métricas del Estado del Cluster | Escucha al Kubernetes API Server y genera métricas sobre el estado de los recursos (ej. cuántos pods están corriendo, recursos solicitados en Deployments, réplicas deseadas). No recolecta métricas de SO. |
| **node-exporter** | Métricas a Nivel de Nodo | Ejecutado como un `DaemonSet` en cada nodo del cluster. Expone métricas de bajo nivel del kernel de Linux (uso de CPU por núcleo, E/S de disco, estadísticas de red, memoria RAM). |
| **Grafana** | Visualización Interactiva | Consulta datos a Prometheus vía API HTTP y renderiza tableros (dashboards) enriquecidos con gráficos de series temporales, alertas visuales y mapas térmicos. |

---

## 4. Flujo de Datos e Integración de Red con Cilium

El ciclo de vida de una métrica en el cluster `labs.iximiuz` se resume en **6 pasos numerados** fáciles de recordar:

> 🧠 **Regla mnemotécnica (`E-G-E-A-C-V`):** **E**xtrae (`/metrics`) → **G**uarda (`TSDB`) → **E**valúa (`PromQL`) → **A**lerta (`Alertmanager`) → **C**onsulta (`Grafana`) → **V**isualiza (`SRE`).

```mermaid
flowchart LR
    classDef src fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef core fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef viz fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef alrt fill:#ffebee,stroke:#c62828,stroke-width:2px,color:#b71c1c;

    EXP["🎯 App / Exporters (:9100, :8080)"]:::src
    PROM["🔥 Prometheus Server (:9090)"]:::core
    TSDB[("💾 TSDB PVC (20Gi)")]:::core
    GRAF["📊 Grafana (:3000)"]:::viz
    AM["🚨 Alertmanager (:9093)"]:::alrt
    SRE["👩‍💻 Operador / SRE"]:::viz
    CHAT["💬 Slack / Webhook"]:::alrt

    PROM -->|"1️⃣ Pull HTTP GET /metrics (eBPF)"| EXP
    PROM -->|"2️⃣ Escribe series"| TSDB
    PROM -->|"3️⃣ Evalúa reglas y dispara"| AM
    AM -->|"4️⃣ Agrupa y notifica"| CHAT
    GRAF -->|"5️⃣ Consulta PromQL"| PROM
    SRE -->|"6️⃣ Abre Dashboard vía Gateway API"| GRAF

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
```

Sigue las flechas en orden. Prometheus inicia el scrape. El exporter expone métricas. Prometheus evalúa las reglas y envía alertas a Alertmanager. Grafana consulta las series y las presenta al operador.

## Comprobación de aprendizaje

- Explica quién realiza la petición HTTP a `/metrics`.
- Describe la diferencia entre ServiceMonitor y Prometheus Operator.
- Sigue una métrica desde el exporter hasta el panel de Grafana.

## Limpieza

No se crean recursos en esta práctica conceptual. Continúa al Lab 02 cuando puedas explicar el flujo.

[Siguiente: Prometheus Operator](02-instalacion-prometheus.md) · [Índice](../README.md)

### La Ventaja de Cilium CNI en la Ingesta de Métricas
Dado que Prometheus realiza cientos o miles de peticiones HTTP por segundo en clusters medianos/grandes, el CNI tradicional (como Calico o Flannel) genera un consumo elevado de CPU en el kernel debido al procesamiento de iptables y NAT.

Con **Cilium**:
1. **Rendimiento eBPF**: La redirección del tráfico omitiendo la pila de red tradicional (iptables bypass) reduce drásticamente la latencia de las consultas HTTP de Prometheus.
2. **Políticas Basadas en Identidad**: CiliumNetworkPolicy permite restringir que únicamente los Pods con la etiqueta `app: prometheus` puedan realizar peticiones a los puertos `/metrics` de otros pods, garantizando seguridad sin afectar el rendimiento de red.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 00 · Entorno](00-preparacion-entorno.md) · [02 · Prometheus ➡️](02-instalacion-prometheus.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
