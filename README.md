# 📊 Laboratorios de Observabilidad & Redes Cloud Native

![Kubernetes](https://img.shields.io/badge/Kubernetes-326CE5?style=flat-square&logo=kubernetes&logoColor=white)
![Prometheus](https://img.shields.io/badge/Prometheus-E6522C?style=flat-square&logo=prometheus&logoColor=white)
![Grafana](https://img.shields.io/badge/Grafana-F46800?style=flat-square&logo=grafana&logoColor=white)
![Cilium](https://img.shields.io/badge/Cilium_eBPF-F8C517?style=flat-square&logo=cilium&logoColor=black)
![Gateway API](https://img.shields.io/badge/Gateway_API-0D9488?style=flat-square&logo=kubernetes&logoColor=white)
![Linux](https://img.shields.io/badge/Linux_Systemd-FCC624?style=flat-square&logo=linux&logoColor=black)

Repositorio práctico (*hands-on*) de **Observabilidad, Seguridad de Red con eBPF y Exposición Moderna de Servicios**, diseñado para practicar con despliegues de laboratorio tanto en **Kubernetes (`labs.iximiuz` / Kind / Cloud)** como en **servidores Linux (VM / Bare-Metal)**.

---

## 🧭 Ruta base de aprendizaje (labs 01 al 10)

| Ruta | Laboratorio / Guía | Qué vas a construir y aprender |
| :---: | :--- | :--- |
| **☸️ K8s · 01** | [**01. Introducción y Arquitectura**](documentacion/01-introduccion-y-arquitectura.md) | Modelo **Pull**, mapa mental de los 4 CRDs del Operator (*Motor, Radar y Cerebro*) y ciclo de vida de una métrica en 6 pasos. |
| **☸️ K8s · 02** | [**02. Prometheus Operator & TSDB**](documentacion/02-instalacion-prometheus.md) | Despliegue con Helm (`kube-prometheus-stack`), almacenamiento persistente (`StorageClass` + `PV/PVC`), límites anti-`OOMKilled` y **Regla del 80%** en TSDB. |
| **☸️ K8s · 03** | [**03. Grafana & Dashboards as Code**](documentacion/03-instalacion-grafana.md) | Ejecución `non-root` (`UID 472`), persistencia y aprovisionamiento GitOps en caliente mediante `k8s-sidecar` (`grafana_dashboard: "1"`). |
| **☸️ K8s · 04** | [**04. Exposición con Gateway API & Cilium**](documentacion/04-exposicion-gateway-api.md) | Modelo de **3 Roles** (`GatewayClass` → `Gateway` → `HTTPRoute`) con Envoy + eBPF sin controladores Ingress heredados. |
| **🐧 Linux · 05** | [**05. Prometheus & Node Exporter en Linux**](prometheus-linux/README.md) | Instalación automatizada ([`install.sh`](prometheus-linux/install.sh)), usuarios sin shell, *hardening* en `systemd`, validación con `promtool` y recarga con `systemctl reload`. |
| **🐍 App · 06** | [**06. Instrumentación RED, ServiceMonitor y Alertas**](documentacion/06-instrumentacion-red-alertas.md) | Microservicio `pagos-api` (`PSS: restricted`), métricas **RED** (*Rate, Errors, Duration*), `ServiceMonitor`, `PrometheusRule` y Dashboard GitOps. |
| **📜 Logs · 07** | [**07. Centralización de Logs con Loki & Alloy**](documentacion/07-logs-loki-alloy.md) | Despliegue de **Grafana Loki** (`TSDB v13`) + **Grafana Alloy**, regla de oro de baja cardinalidad y consultas **LogQL**. |
| **⏱️ Trazas · 08** | [**08. Trazas Distribuidas con OTel & Tempo**](documentacion/08-trazas-otel-tempo.md) | Pipeline de **OpenTelemetry Collector**, **Grafana Tempo** y correlación en 1 clic `Logs ↔ Trazas` mediante `trace_id`. |
| **🐝 eBPF · 09** | [**09. Red y Kernel con Cilium Hubble & Tetragon**](documentacion/09-ebpf-hubble-tetragon.md) | Flujos L3/L4/L7 y paquetes `DROPPED` en **Hubble** (`ReferenceGrant` Gateway API) + detección de accesos a `/etc/passwd` y `/etc/shadow` con **Tetragon**. |
| **🎯 SRE · 10** | [**10. Ingeniería SRE: SLOs, Error Budget y Burn-Rate**](documentacion/10-sre-slos-burn-rate.md) | `SLI`/`SLO` del `99.9%` (`0.1% de solicitudes fallidas en 30 días`), alertas **Multi-Window Burn-Rate** (`14.4x` Fast / `6x` Slow) y tablero ejecutivo de Error Budget. |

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
│   ├── 04-exposicion-gateway-api.md        # Modelo de 3 roles Gateway API con Cilium Envoy
│   ├── 06-instrumentacion-red-alertas.md   # Método RED, ServiceMonitor, PrometheusRule y Caos
│   ├── 07-logs-loki-alloy.md               # Grafana Loki + Alloy y consultas LogQL
│   ├── 08-trazas-otel-tempo.md             # OpenTelemetry Collector + Tempo (Logs <-> Trazas)
│   ├── 09-ebpf-hubble-tetragon.md          # Cilium Hubble (DROPPED) + Tetragon (Kernel Security)
│   └── 10-sre-slos-burn-rate.md            # SLIs, SLO 99.9%, Error Budget y alertas Burn-Rate
├── manifiestos/
│   ├── prometheus-operator/                # Namespace, StorageClass/PVs y values.yaml de Helm
│   ├── seguridad/                          # CiliumNetworkPolicy Zero-Trust (Prometheus/Loki/Tempo/OTel)
│   ├── gateway-api/                        # GatewayClass 'cilium' y HTTPRoutes
│   ├── lab-06-red-metrics/                 # pagos-api, ServiceMonitor, PrometheusRule y Dashboard RED
│   ├── lab-07-loki-alloy/                  # Helm values de Loki/Alloy y Datasource GitOps
│   ├── lab-08-otel-tempo/                  # Tempo values, OTel Collector, Datasource y Job OTLP
│   ├── lab-09-ebpf-hubble-tetragon/        # Hubble values, ReferenceGrant y Tetragon TracingPolicy
│   └── lab-10-sre-slos/                    # Reglas Multi-Window Burn-Rate y Dashboard SRE SLO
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
- **Principio de mínimo privilegio interno**: Grafana puede consultar a Prometheus (`:9090`), Loki (`:3100`), Tempo (`:3200`) y al `kube-apiserver` (para su sidecar de dashboards); Prometheus solo puede raspar métricas, notificar a Alertmanager (`:9093`) y consultar el `kube-apiserver`.

---

## 🚀 Comienzo Rápido en Kubernetes

```bash
# 1. Crear el namespace y aprovisionar StorageClass + PersistentVolumes locales
kubectl apply -f manifiestos/prometheus-operator/namespace.yaml
kubectl apply -f manifiestos/prometheus-operator/localhost-storage.yaml

# 2. Desplegar kube-prometheus-stack con Helm y valores de laboratorio
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
helm upgrade --install prometheus-stack prometheus-community/kube-prometheus-stack --version 94.2.0 \
  --namespace monitoring \
  -f manifiestos/prometheus-operator/values.yaml

# 3. Verificar que Pods y PVCs estén en estado Running / Bound
kubectl get pods,pvc -n monitoring

# 4. Aplicar políticas Zero-Trust de Cilium
kubectl apply -f manifiestos/seguridad/cilium-network-policies.yaml

# 5. Opcional, solo en redes de laboratorio aisladas y sin acceso público.
# Exponer Prometheus y Grafana mediante Cilium Gateway API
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

## Validación y automatización

Requisitos de validación local: Python 3.9+, Make, Git, Helm, `promtool` 2.52.0, Kubeconform 0.7.0 y Gitleaks 8.24.3. El [workflow](.github/workflows/validacion.yml) muestra la instalación de las herramientas en Linux. La comprobación de esquemas y los charts necesitan conexión a Internet.

```bash
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r requirements.txt
make validate
```

| Comando | Alcance |
|---|---|
| `make lint` | ShellCheck, yamllint y espacios en el diff de Git. |
| `make test` | Enlaces, paneles, integración HTTP local, configuración Linux y reglas RED y SLO con promtool. |
| `make schemas` | Kubeconform estricto para recursos nativos de Kubernetes 1.34. Los tipos personalizados se validan al desplegar sus CRD en Kind. |
| `make charts` | Genera localmente las plantillas de los [seis charts con versión fija](scripts/charts.sh). |
| `make secrets` | Gitleaks sobre el directorio y el historial disponible con los valores redactados. |

GitHub Actions ejecuta estas comprobaciones en cada push y pull request. En los PR que afectan al despliegue de Kind o al Lab 11 se prueba también HTTPS. Los PR que modifican el instalador de Linux ejecutan la prueba con systemd en un runner desechable. El lanzamiento manual ejecuta ambas pruebas. Dependabot revisa las dependencias Python y GitHub Actions semanalmente.

### Laboratorio completo en Kind

Requiere Docker en ejecución, Kind 0.33.0, kubectl, Helm y Python con PyYAML. El entorno de prueba utilizó 8 GB de RAM asignados a Docker. Ejecuta los comandos desde la raíz del repositorio.

```bash
make install
KUBECONFIG="$PWD/.lab-kind/kubeconfig" kubectl get pods -A
make smoke
```

`make install` crea el clúster dedicado `labs-observabilidad`, despliega los componentes y ejecuta la prueba de integración. Usa almacenamiento dinámico de Kind. La IP de documentación `192.0.2.10` permite programar el Gateway dentro del laboratorio. Las pruebas acceden por el Service interno. No se necesita publicar puertos del host. Reserva las rutas HTTP para este entorno aislado. El Lab 05 se instala por separado en Linux.

`make smoke` repite las comprobaciones de scraping y rutas HTTP y genera pedidos, incluidos fallos simulados. Busca el mismo identificador en Loki y Tempo. Si se interrumpe la instalación después de crear el clúster, ejecuta `scripts/charts.sh install` y luego `make smoke`.

**Limpieza:** `make clean` elimina el clúster dedicado y sus volúmenes locales tras comprobar su contexto y el UID del namespace `kube-system`. Conserva la configuración de los demás clústeres.

Con el Lab 06 desplegado, usa `scripts/carga.sh normal`, `errores`, `latencia` o `slo` para generar tráfico. Verifica primero el contexto de `kubectl`. Los tres últimos modos pueden activar alertas.

## 🗺️ Estado de Laboratorios y Próximos Proyectos Integradores

Evolución completa hacia **Observabilidad Full-Stack (Métricas + Logs + Trazas + eBPF + SRE)**:

- [x] **Lab 06 — Instrumentación de Apps y Custom Metrics (`ServiceMonitor` + `PrometheusRule`)**: Microservicio `pagos-api` exponiendo métricas RED (*Rate, Errors, Duration*) + alerta real y Dashboard GitOps.
- [x] **Lab 07 — Centralización de Logs con Grafana Loki & Grafana Alloy**: Correlación directa de métricas a logs con **LogQL** sin salir de Grafana.
- [x] **Lab 08 — Trazas Distribuidas con OpenTelemetry Collector & Grafana Tempo**: Seguimiento extremo a extremo (*Logs ↔ Traces* con `trace_id` compartido).
- [x] **Lab 09 — Observabilidad de Red y Seguridad en Kernel con Cilium Hubble & Tetragon (eBPF)**: Flujos bloqueados por `CiliumNetworkPolicy`, `ReferenceGrant` y detección de acceso a archivos sensibles.
- [x] **Lab 10 — Ingeniería SRE: SLOs, Error Budgets y Multi-Window Burn-Rate Alerts**: Alertas accionables `14.4x`/`6x` basadas en presupuesto de error (`99.9%`).
- [ ] **Proyecto Integrador A — Plataforma LGTM + TLS Automático (`cert-manager` + Gateway API HTTPS + Argo CD)**: Despliegue GitOps 100% declarativo con TLS en `:443`.
- [ ] **Proyecto Integrador B — Chaos & Observability GameDay**: 3 escenarios rotos guiados para diagnosticar en menos de 10 minutos con las 3 señales + Hubble.
- [ ] **Proyecto Integrador C — Retención Multi-Mes y Alta Disponibilidad (`Thanos` / `Grafana Mimir` + S3/MinIO)**: Deduplicación de réplicas de Prometheus sobre Object Storage.

## Laboratorios avanzados

Estas prácticas amplían la instalación base con componentes opcionales. Los scripts, manifiestos y aplicaciones están en [laboratorios/](laboratorios/). Ejecuta cada práctica desde la raíz con el kubeconfig de tu entorno de prueba. Cada guía indica los requisitos, la comprobación esperada y la limpieza.

- [Lab 11 · HTTPS con cert-manager y Gateway API](documentacion/11-https-cert-manager.md)
- [Lab 12 · Alertmanager y notificaciones](documentacion/12-alertmanager.md)
- [Lab 13 · GitOps con Argo CD](documentacion/13-argocd.md)
- [Lab 14 · Alta disponibilidad con Thanos y MinIO](documentacion/14-thanos-minio.md)
- [Lab 15 · OpenTelemetry en Python y Java](documentacion/15-otel-python-java.md)
- [Lab 16 · Observability GameDay](documentacion/16-gameday.md)
- [Lab 17 · Profiling continuo con Pyroscope](documentacion/17-pyroscope.md)
- [Lab 18 · FinOps con OpenCost](documentacion/18-opencost.md)

## Mantenimiento

- [Cómo contribuir](CONTRIBUTING.md)
- [Reporte de vulnerabilidades](SECURITY.md)
- [Registro de cambios](CHANGELOG.md)
- [Compatibilidad, recursos y diagnóstico](documentacion/compatibilidad-y-diagnostico.md)

## Licencia

Este repositorio se distribuye bajo la [licencia MIT](LICENSE).
