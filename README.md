# 📊 Laboratorios de Observabilidad & Redes Cloud Native

![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=flat-square&logo=kubernetes&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?style=flat-square&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-F46800?style=flat-square&logo=grafana&logoColor=white)
![Cilium](https://img.shields.io/badge/Cilium_eBPF-F8C517?style=flat-square&logo=cilium&logoColor=black)
![Gateway API](https://img.shields.io/badge/Gateway_API-0D9488?style=flat-square&logo=kubernetes&logoColor=white)
![Linux](https://img.shields.io/badge/Linux_Systemd-FCC624?style=flat-square&logo=linux&logoColor=black)

Repositorio práctico (*hands-on*) de **Observabilidad, Seguridad de Red con eBPF y Exposición Moderna de Servicios**, diseñado para desplegar pilas listas para producción tanto en **Kubernetes (`labs.iximiuz` / Kind / Cloud)** como en **servidores Linux (VM / Bare-Metal)**.

---

## 🧭 Rutas de Aprendizaje Incluidas

| Ruta | Laboratorio / Guía | Qué vas a construir y aprender |
| :---: | :--- | :--- |
| **☸️ K8s · 01** | [**01. Introducción y Arquitectura**](documentacion/01-introduccion-y-arquitectura.md) | Modelo **Pull**, mapa mental de los 4 CRDs del Operator (*Motor, Radar y Cerebro*) y ciclo de vida de una métrica en 6 pasos. |
| **☸️ K8s · 02** | [**02. Prometheus Operator & TSDB**](documentacion/02-instalacion-prometheus.md) | Despliegue con Helm (`kube-prometheus-stack`), almacenamiento persistente (`StorageClass` + `PV/PVC`), límites anti-`OOMKilled` y **Regla del 80%** en TSDB. |
| **☸️ K8s · 03** | [**03. Grafana & Dashboards as Code**](documentacion/03-instalacion-grafana.md) | Ejecución `non-root` (`UID 472`), persistencia y aprovisionamiento GitOps en caliente mediante `k8s-sidecar` (`grafana_dashboard: "1"`). |
| **☸️ K8s · 04** | [**04. Exposición con Gateway API & Cilium**](documentacion/04-exposicion-gateway-api.md) | Modelo de **3 Roles** (`GatewayClass` → `Gateway` → `HTTPRoute`) con Envoy + eBPF sin controladores Ingress heredados. |
| **🐧 Linux · 05** | [**05. Prometheus & Node Exporter en Linux**](prometheus-linux/README.md) | Instalación automatizada ([`install.sh`](prometheus-linux/install.sh)), usuarios sin shell, *hardening* en `systemd`, validación con `promtool` y recarga en caliente (`/-/reload`). |

---

## 🧠 Arquitectura Maestra en 4 Capas (Fácil de Recordar)

> 💡 **Regla de las 4 Capas (`E → V → M → F`):**
> 1. **Entrada (`Gateway API`)**: Cilium Envoy recibe al usuario por hostname y enruta sin `iptables`.
> 2. **Visualización y Alertas (`Grafana` + `Alertmanager`)**: Tableros PromQL y despacho de incidentes.
> 3. **Motor Central (`Prometheus` + `TSDB`)**: Raspa objetivos cada `30s`, evalúa reglas y persiste en PVC (`20Gi`).
> 4. **Fuentes (`Exporters`)**: `node-exporter` (hardware/kernel `:9100`) y `kube-state-metrics` (estado de objetos K8s `:8080`).

```mermaid
flowchart TB
    classDef layer1 fill:#f3e5f5,stroke:#6a1b9a,stroke-width:2px,color:#4a148c;
    classDef layer2 fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef layer3 fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef layer4 fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;

    subgraph L1 ["1️⃣ CAPA DE ENTRADA — Cilium Gateway API (Envoy + eBPF)"]
        SRE["👩‍💻 Operador / SRE"]
        GW["🚪 Gateway: monitoring-gateway (:80)"]:::layer1
        RG["🛣️ HTTPRoute: grafana.labs.iximiuz"]:::layer1
        RP["🛣️ HTTPRoute: prometheus.labs.iximiuz"]:::layer1
    end

    subgraph L2 ["2️⃣ CAPA DE VISUALIZACIÓN Y RESPUESTA — Namespace: monitoring"]
        GRAF["📊 Grafana (:3000) + Sidecar GitOps"]:::layer2
        GRAFDB[("💾 PVC Grafana 5Gi")]:::layer2
        AM["🚨 Alertmanager (:9093)"]:::layer2
    end

    subgraph L3 ["3️⃣ CAPA DE MOTOR Y SERIES TEMPORALES — Namespace: monitoring"]
        OP["🤖 Prometheus Operator (CRDs)"]:::layer3
        PROM["🔥 Prometheus Server (:9090)"]:::layer3
        TSDB[("💾 PVC TSDB 20Gi - Límite 16GB")]:::layer3
    end

    subgraph L4 ["4️⃣ CAPA DE FUENTES (TARGETS) — Nodos del Clúster"]
        NE["🐧 Node Exporter (:9100 - Kernel/CPU/RAM/Disco)"]:::layer4
        KSM["☸️ kube-state-metrics (:8080 - Pods/Deployments)"]:::layer4
    end

    SRE --> GW
    GW --> RG --> GRAF
    GW --> RP --> PROM

    GRAF --> GRAFDB
    GRAF -->|"Consulta PromQL"| PROM
    OP -.->|"Reconcilia CRDs"| PROM
    PROM --> TSDB
    PROM -->|"Dispara Alertas"| AM

    PROM -->|"Pull HTTP GET /metrics"| NE
    PROM -->|"Pull HTTP GET /metrics"| KSM
```

---

## 📂 Estructura del Repositorio

```text
labs-observabilidad/
├── documentacion/
│   ├── 01-introduccion-y-arquitectura.md   # Modelo Pull, CRDs del Operator y flujo en 6 pasos
│   ├── 02-instalacion-prometheus.md        # Helm values, StorageClass/PVs y Regla del 80% TSDB
│   ├── 03-instalacion-grafana.md           # Dashboards as Code (Sidecar GitOps) y seguridad UID 472
│   └── 04-exposicion-gateway-api.md        # Modelo de 3 roles Gateway API con Cilium Envoy
├── manifiestos/
│   ├── prometheus-operator/
│   │   ├── namespace.yaml                  # Namespace 'monitoring' con etiquetas PodSecurity
│   │   ├── localhost-storage.yaml          # StorageClass 'localhost' + PVs (20Gi, 5Gi, 2Gi)
│   │   └── values.yaml                     # Configuración optimizada de kube-prometheus-stack
│   ├── seguridad/
│   │   └── cilium-network-policies.yaml    # Zero-Trust L3/L4 por identidad (default-deny + allow)
│   └── gateway-api/
│       ├── gateway.yaml                    # GatewayClass 'cilium' en puerto 80
│       ├── prometheus-route.yaml           # HTTPRoute para prometheus.labs.iximiuz
│       └── grafana-route.yaml              # HTTPRoute para grafana.labs.iximiuz
└── prometheus-linux/
    ├── install.sh                          # Instalador automatizado para Ubuntu/Debian/RHEL (amd64/arm64)
    ├── prometheus.yml                      # Configuración base con auto-monitoreo y relabeling
    └── README.md                           # Guía completa en servidores Linux con Systemd
```

---

## 🔒 Seguridad Zero-Trust con Cilium eBPF

En lugar de reglas `iptables` lineales, utilizamos **[`cilium-network-policies.yaml`](manifiestos/seguridad/cilium-network-policies.yaml)** basadas en identidades eBPF:
- **`default-deny-all`**: Bloquea por defecto todo tráfico entrante y saliente en `monitoring`.
- **Apertura exacta por puerto real de Pod**: Permite tráfico desde Envoy (`fromEntities: ["ingress"]`) únicamente hacia Prometheus (`:9090`) y el contenedor de Grafana (`:3000`).
- **Principio de mínimo privilegio interno**: Grafana solo puede consultar a Prometheus (`:9090`) y al `kube-apiserver` (para su sidecar de dashboards); Prometheus solo puede raspar métricas, notificar a Alertmanager (`:9093`) y consultar el `kube-apiserver`.

---

## 🚀 Comienzo Rápido en Kubernetes (Orden Verificado)

```bash
# 1. Crear el namespace y aprovisionar StorageClass + PersistentVolumes locales
kubectl apply -f manifiestos/prometheus-operator/namespace.yaml
kubectl apply -f manifiestos/prometheus-operator/localhost-storage.yaml

# 2. Desplegar kube-prometheus-stack con Helm y valores de producción
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  -f manifiestos/prometheus-operator/values.yaml

# 3. Verificar que Pods y PVCs estén en estado Running / Bound
kubectl get pods,pvc -n monitoring

# 4. Aplicar políticas Zero-Trust de Cilium
kubectl apply -f manifiestos/seguridad/cilium-network-policies.yaml

# 5. Exponer Prometheus y Grafana mediante Cilium Gateway API
kubectl apply -f manifiestos/gateway-api/gateway.yaml
kubectl apply -f manifiestos/gateway-api/prometheus-route.yaml
kubectl apply -f manifiestos/gateway-api/grafana-route.yaml
kubectl get gateway,httproute -n monitoring
```

### 🐧 Comienzo Rápido en Servidor Linux (VM / Bare-Metal)

```bash
cd prometheus-linux
chmod +x install.sh
sudo ./install.sh
```

---

## 🗺️ Roadmap de Próximos Laboratorios y Proyectos

Evolución planificada hacia **Observabilidad Full-Stack (Métricas + Logs + Trazas + eBPF)**:

- [ ] **Lab 06 — Instrumentación de Apps y Custom Metrics (`ServiceMonitor` + `PrometheusRule`)**: Microservicio de ejemplo exponiendo métricas RED (*Rate, Errors, Duration*) + alerta real en Alertmanager.
- [ ] **Lab 07 — Centralización de Logs con Grafana Loki & Grafana Alloy**: Correlación directa de métricas a logs sin salir de Grafana.
- [ ] **Lab 08 — Trazas Distribuidas con OpenTelemetry Collector & Grafana Tempo**: Seguimiento extremo a extremo (*Metrics ↔ Logs ↔ Traces* con Exemplars).
- [ ] **Lab 09 — Observabilidad de Red y Seguridad en Kernel con Cilium Hubble & Tetragon (eBPF)**: Mapa de servicio en vivo, flujos bloqueados por `CiliumNetworkPolicy` y detección de procesos sospechosos.
- [ ] **Lab 10 — Ingeniería SRE: SLOs, Error Budgets y Multi-Window Burn-Rate Alerts**: Alertas accionables basadas en impacto al usuario en lugar de umbrales estáticos de CPU.
- [ ] **Proyecto Integrador — Plataforma LGTM + TLS Automático (`cert-manager` + Gateway API HTTPS)**: Pila completa *Logs, Grafana, Tempo, Mimir/Thanos* asegurada con TLS en `Gateway` `:443` y desplegada vía **Argo CD GitOps**.
