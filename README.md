<div align="center">

![Portada de laboratorios de observabilidad con métricas, logs, trazas y proyectos integradores](assets/portada-observabilidad-etiquetas.png)

<br><br>

<!-- Fila 1: Badges Principales -->
<p align="center">
  <a href="https://github.com/edwinbermudez91/labs-observabilidad/actions/workflows/validacion.yml"><img src="https://github.com/edwinbermudez91/labs-observabilidad/actions/workflows/validacion.yml/badge.svg" alt="Validación" /></a>
  <a href="https://github.com/edwinbermudez91/labs-observabilidad/actions/workflows/check-links.yml"><img src="https://github.com/edwinbermudez91/labs-observabilidad/actions/workflows/check-links.yml/badge.svg" alt="Validar Enlaces" /></a>
  <a href="#catalogo"><img src="./assets/botones/badge-obs.svg" height="24" alt="Observabilidad Prometheus y Grafana" /></a>
  <a href="#catalogo"><img src="./assets/botones/badge-labs.svg" height="24" alt="18 Prácticas y 3 Proyectos" /></a>
  <a href="./documentacion/00-preparacion-entorno.md"><img src="./assets/botones/badge-kind.svg" height="24" alt="Entorno Kind + Kubernetes" /></a>
  <a href="./LICENSE"><img src="./assets/botones/badge-mit.svg" height="24" alt="Licencia MIT" /></a>
</p>

<!-- Fila 2: Redes Sociales y Portafolio de Edwin Bermúdez -->
<p align="center">
  <a href="https://edwinbermudez91.github.io/"><img src="./assets/botones/soc-web.svg" height="26" alt="Portafolio Web" /></a>
  <a href="https://www.linkedin.com/in/edwin-bermudez-cuervo"><img src="./assets/botones/soc-linkedin.svg" height="26" alt="LinkedIn" /></a>
  <a href="https://www.youtube.com/@edwinbermudez91"><img src="./assets/botones/soc-youtube.svg" height="26" alt="YouTube @edwinbermudez91" /></a>
  <a href="https://www.instagram.com/ing.edwinbermudez/"><img src="./assets/botones/soc-instagram.svg" height="26" alt="Instagram @ing.edwinbermudez" /></a>
  <a href="https://www.credly.com/users/edwin-harley-bermudez-cuervo/"><img src="./assets/botones/soc-credly.svg" height="26" alt="Credly" /></a>
  <a href="https://github.com/edwinbermudez91"><img src="./assets/botones/soc-github.svg" height="26" alt="GitHub @edwinbermudez91" /></a>
</p>

<p align="center">
  <b>Aprende observabilidad paso a paso: Prometheus, Grafana, Loki, Tempo, OpenTelemetry, Cilium Hubble/Tetragon, Thanos, Pyroscope y OpenCost.</b><br>
  Correlaciona métricas, logs, trazas y eventos de kernel eBPF en un clúster local con <b>Kind</b>.<br>
  <sub>🔗 Complementa el workshop <a href="https://github.com/edwinbermudez91/Fundamentos-Kubernetes"><b>Fundamentos-Kubernetes</b></a>.</sub>
</p>

<!-- Barra Limpia de Módulos del Curso -->
<p align="center">
  <a href="#empieza-aqui"><img src="./assets/botones/mod-fase01.svg" height="24" alt="Fase 0–1 Base" /></a>
  <a href="#catalogo"><img src="./assets/botones/mod-fase2.svg" height="24" alt="Fase 2 Señales y SRE" /></a>
  <a href="#catalogo"><img src="./assets/botones/mod-fase3.svg" height="24" alt="Fase 3 Avanzado" /></a>
  <a href="#proyectos-integradores"><img src="./assets/botones/mod-proyectos.svg" height="24" alt="Proyectos A B C" /></a>
  <a href="./documentacion/compatibilidad-y-diagnostico.md"><img src="./assets/botones/mod-compat.svg" height="24" alt="Compatibilidad" /></a>
</p>

</div>

> [!NOTE]
> **18 prácticas guiadas** con Kubernetes, Prometheus, Grafana, Loki, Tempo, OpenTelemetry, Cilium, Thanos, Pyroscope y OpenCost. Los umbrales, tarifas y cargas son sintéticos y demostrativos; revisa y endurece las configuraciones antes de llevarlas a producción.

---

<a id="empieza-aqui"></a>

<img src="./assets/titulos/sec-empieza.svg" width="100%" alt="Empieza aquí" />

<br>

Elige la ruta según tu entorno. Para el recorrido completo en Kubernetes, **Kind** crea un clúster aislado llamado `labs-observabilidad` sin tocar tu contexto global de `kubectl`.

| Entorno | Requisitos mínimos | Punto de entrada |
| :--- | :--- | :--- |
| **Kind local (Recomendado)** | Docker (8 GiB RAM), Kind 0.33, `kubectl`, Helm, Python 3.9+ | [00. Preparar el entorno](./documentacion/00-preparacion-entorno.md) → `make install` |
| **Kubernetes existente** | Clúster de laboratorio, `kubectl`, Helm y StorageClass dinámico | [01. Introducción y arquitectura](./documentacion/01-introduccion-y-arquitectura.md) |
| **Servidor Linux (`systemd`)** | VM Ubuntu/Debian/RHEL (`amd64`/`arm64`) y `sudo` | [05. Prometheus en Linux](./prometheus-linux/README.md) |
| **Docker local (sin K8s)** | Docker y `curl` | [12. Alertmanager](./documentacion/12-alertmanager.md) o [17. Pyroscope](./documentacion/17-pyroscope.md) |

### Arranque rápido en Kind (desde la raíz del repositorio)

```bash
# 1. Verificar herramientas locales (opcional: make doctor)
python3 --version && docker info >/dev/null && kind version && kubectl version --client && helm version

# 2. Crear clúster Kind, instalar la pila base y ejecutar smoke test
make install

# 3. Usar el kubeconfig dedicado en tu terminal actual
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
kubectl config current-context   # Esperado: kind-labs-observabilidad
kubectl get pods -A
```

> [!TIP]
> Usa `make smoke` para comprobar el estado del clúster en cualquier momento, `scripts/carga.sh normal` (o `errores`, `latencia`, `slo`) para generar tráfico sintético y `make clean` al finalizar.

---

<a id="ruta-de-aprendizaje"></a>

<img src="./assets/titulos/sec-ruta.svg" width="100%" alt="Ruta de aprendizaje" />

<br>

<details open>
<summary><img src="./assets/pill-desplegar.svg" height="20" align="absmiddle" alt="Desplegar" /> &nbsp;<b>🗺️ Diagrama visual de la ruta (Fases 0–3 + Proyectos A–C)</b></summary>
<br>

```mermaid
flowchart LR
    subgraph F0 ["0 · Base"]
        P0["00 · Entorno"]
    end
    subgraph F1 ["1 · Fundamentos (01–05)"]
        L1["01–04 · Prometheus, Grafana y Gateway API"]
        L5["05 · Prometheus Linux"]
    end
    subgraph F2 ["2 · Full-Stack & SRE (06–10)"]
        L6["06 · Métricas RED"]
        L7["07 · Logs Loki/Alloy"]
        L8["08 · Trazas OTel/Tempo"]
        L9["09 · eBPF Hubble/Tetragon"]
        L10["10 · SLOs & Burn-Rate"]
    end
    subgraph F3 ["3 · Avanzado & FinOps (11–18)"]
        L11["11–14 · TLS, Alertmanager, Argo CD, Thanos"]
        L15["15–18 · OTel Apps, GameDay, Pyroscope, OpenCost"]
    end
    subgraph PR ["🎓 Proyectos"]
        PA["A · TLS + GitOps"]
        PB["B · GameDay"]
        PC["C · Thanos HA"]
    end

    P0 --> L1 & L5
    L1 --> L6 --> L7 --> L8 --> L9 --> L10
    L10 --> L11 & L15
    L11 & L15 --> PA & PB & PC

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
    linkStyle 7 stroke:#ec4899,stroke-width:3px
    linkStyle 8 stroke:#22c55e,stroke-width:3px
    linkStyle 9 stroke:#3b82f6,stroke-width:3px
    linkStyle 10 stroke:#f59e0b,stroke-width:3px
    linkStyle 11 stroke:#a855f7,stroke-width:3px
    linkStyle 12 stroke:#06b6d4,stroke-width:3px
    linkStyle 13 stroke:#f97316,stroke-width:3px
    linkStyle 14 stroke:#ef4444,stroke-width:3px
```

</details>

---

<a id="catalogo"></a>

<a id="catalogo"></a>

<img src="./assets/titulos/sec-catalogo.svg" width="100%" alt="Catálogo de Laboratorios" />

## Catálogo

<br>

### Fase 0 y 1 · Preparación y Fundamentos de Observabilidad

| Lab | Vas a construir | Tecnologías clave | Entorno | Guía |
| :---: | :--- | :--- | :---: | :---: |
| **00** | Instalación y verificación de herramientas | `kind`, `kubectl`, `helm`, `make doctor` | Local | [Preparar entorno](./documentacion/00-preparacion-entorno.md) |
| **01** | Arquitectura Pull, CRDs y ciclo de métricas | `Prometheus Operator`, `Cilium eBPF` | Conceptual | [Introducción](./documentacion/01-introduccion-y-arquitectura.md) |
| **02** | Prometheus Operator y retención TSDB (80%) | `kube-prometheus-stack`, `PVC`, `TSDB` | Kubernetes | [Prometheus](./documentacion/02-instalacion-prometheus.md) |
| **03** | Dashboards como código con Sidecar GitOps | `Grafana`, `k8s-sidecar`, `UID 472` | Kubernetes | [Grafana](./documentacion/03-instalacion-grafana.md) |
| **04** | Exposición L7 sin Ingress heredado | `Gateway API`, `Cilium Envoy`, `HTTPRoute` | Kubernetes | [Gateway API](./documentacion/04-exposicion-gateway-api.md) |
| **05** | Prometheus y Node Exporter en servidor Linux | `systemd`, `promtool`, `/-/reload` | Linux VM | [Guía Linux](./prometheus-linux/README.md) |

### Fase 2 · Las 3 Señales, eBPF en Kernel y SRE

| Lab | Vas a construir | Tecnologías clave | Entorno | Guía |
| :---: | :--- | :--- | :---: | :---: |
| **06** | App `pagos-api` con métricas RED y alertas | `ServiceMonitor`, `PrometheusRule`, `RED` | Kubernetes | [Instrumentación](./documentacion/06-instrumentacion-red-alertas.md) |
| **07** | Centralización de logs y baja cardinalidad | `Grafana Loki`, `Grafana Alloy`, `LogQL` | Kubernetes | [Logs](./documentacion/07-logs-loki-alloy.md) |
| **08** | Trazas distribuidas y correlación en 1 clic | `OTel Collector`, `Grafana Tempo`, `trace_id` | Kubernetes | [Trazas](./documentacion/08-trazas-otel-tempo.md) |
| **09** | Flujos de red `DROPPED` y eventos de kernel | `Cilium Hubble`, `Tetragon`, `ReferenceGrant` | Kubernetes | [Hubble y Tetragon](./documentacion/09-ebpf-hubble-tetragon.md) |
| **10** | SLIs, SLO `99.9%`, Error Budget y Burn-Rate | `Multi-Window Burn-Rate`, `SRE` | Kubernetes | [SRE y SLOs](./documentacion/10-sre-slos-burn-rate.md) |

### Fase 3 · Seguridad, GitOps, Alta Disponibilidad, Profiling y FinOps

| Lab | Vas a construir | Tecnologías clave | Entorno | Guía |
| :---: | :--- | :--- | :---: | :---: |
| **11** | HTTPS local con CA de laboratorio y TLS | `cert-manager`, `Gateway API TLS` | Kubernetes | [HTTPS](./documentacion/11-https-cert-manager.md) |
| **12** | Enrutamiento, agrupación e inhibición de alertas | `Alertmanager`, `webhook Python` | Docker / K8s | [Alertmanager](./documentacion/12-alertmanager.md) |
| **13** | Reconciliación declarativa GitOps | `Argo CD`, `Application` | Kubernetes | [Argo CD](./documentacion/13-argocd.md) |
| **14** | Retención histórica y HA de Prometheus | `Thanos Sidecar/Query`, `MinIO S3` | Kubernetes | [Thanos y MinIO](./documentacion/14-thanos-minio.md) |
| **15** | Instrumentación OTel en Python y Java | `OpenTelemetry SDK`, `FastAPI`, `Java` | Local / OTel | [OTel Python/Java](./documentacion/15-otel-python-java.md) |
| **16** | Diagnóstico guiado de incidentes (GameDay) | `Métricas + Logs + Trazas + Hubble` | Kubernetes | [GameDay](./documentacion/16-gameday.md) |
| **17** | Perfilado continuo de CPU y flamegraphs | `Grafana Pyroscope`, `pprof` | Docker / Local | [Pyroscope](./documentacion/17-pyroscope.md) |
| **18** | Estimación de costes por namespace (FinOps) | `OpenCost`, `ServiceMonitor` | Kubernetes | [OpenCost](./documentacion/18-opencost.md) |

> [!IMPORTANT]
> Consulta la [guía de compatibilidad y diagnóstico](./documentacion/compatibilidad-y-diagnostico.md) para ver versiones exactas probadas, requisitos de memoria y soluciones a errores frecuentes.

---

<a id="proyectos-integradores"></a>

<img src="./assets/titulos/sec-proyectos.svg" width="100%" alt="Proyectos integradores" />

<br>

| Proyecto | Qué integra | Labs base | Guía |
| :---: | :--- | :--- | :---: |
| **A · Plataforma con TLS y GitOps** | `cert-manager` + `Gateway API HTTPS` + `Argo CD` | Labs 04, 11, 13 | [Abrir Proyecto A](./documentacion/proyecto-integrador-a-plataforma-tls-gitops.md) |
| **B · GameDay de observabilidad** | Resolución de pedido fallido en 10 min con 3 señales + Hubble | Labs 06–09, 16 | [Abrir Proyecto B](./documentacion/16-gameday.md#gameday-integrado-pedido-fallido-en-checkout) |
| **C · Retención y alta disponibilidad** | Deduplicación de réplicas y lectura histórica en S3 | Labs 02, 14 | [Abrir Proyecto C](./documentacion/proyecto-integrador-c-thanos-minio.md) |

<details>
<summary><img src="./assets/pill-desplegar.svg" height="20" align="absmiddle" alt="Desplegar" /> &nbsp;<b>✅ Checklist de Progreso del Estudiante (Labs 00–18 + Proyectos A–C)</b></summary>
<br>

- [ ] **Labs 00–05:** Preparar entorno Kind, entender arquitectura Pull, desplegar Prometheus, Grafana, Gateway API y Prometheus en Linux (`systemd`).
- [ ] **Labs 06–10:** Instrumentar métricas RED, centralizar logs (Loki/Alloy), trazas (OTel/Tempo), observabilidad eBPF (Hubble/Tetragon) y SLOs con Burn-Rate.
- [ ] **Labs 11–14:** Asegurar con TLS (`cert-manager`), enrutar alertas (`Alertmanager`), adoptar GitOps (`Argo CD`) y retención histórica (`Thanos + MinIO`).
- [ ] **Labs 15–18:** Instrumentar apps Python/Java, ejecutar el GameDay, perfilado continuo (`Pyroscope`) y costes por namespace (`OpenCost`).
- [ ] **Proyectos A, B y C:** Completar los tres escenarios integradores de plataforma, respuesta a incidentes y alta disponibilidad.

</details>

---

<img src="./assets/titulos/sec-estructura.svg" width="100%" alt="Estructura del repositorio" />

<br>

```text
labs-observabilidad/
├── documentacion/       # Guías paso a paso (00–18, Proyectos A/B/C y diagnóstico)
├── manifiestos/         # Recursos Kubernetes, políticas Cilium y values Helm (01–10)
├── laboratorios/        # Scripts, apps y manifiestos auxiliares (11–18)
├── prometheus-linux/    # Instalador automatizado Systemd y guía Linux (Lab 05)
├── plantillas/          # Plantillas para nuevos laboratorios y registro de evidencias
├── scripts/             # Kind, Helm charts, carga sintética, smoke tests y validadores
└── tests/               # Configuración Kind y pruebas unitarias PromQL
```

<img src="./assets/titulos/sec-mantenimiento.svg" width="100%" alt="Mantenimiento y contribución" />

<br>

- **Validación automática:** [GitHub Actions](./.github/workflows/validacion.yml) ejecuta `make validate` (linters, esquemas `kubeconform`, `promtool`, `gitleaks` y pruebas unitarias).
- **Diagnóstico local:** Ejecuta `make doctor` para comprobar qué herramientas tienes instaladas y `python3 scripts/validar.py -v` para validar manifiestos y contratos.
- **Documentación del proyecto:** [CONTRIBUTING.md](./CONTRIBUTING.md) · [CHANGELOG.md](./CHANGELOG.md) · [SECURITY.md](./SECURITY.md).

---

<img src="./assets/titulos/sec-autor.svg" width="100%" alt="Autor y Comunidad" />

<br>

Material diseñado y mantenido por **Edwin Bermúdez** — *Senior DevOps & SRE | Cloud Native Instructor*.

[![LinkedIn](https://img.shields.io/badge/LinkedIn-edwin--bermudez--cuervo-0A66C2?style=for-the-badge&logo=linkedin&logoColor=white)](https://www.linkedin.com/in/edwin-bermudez-cuervo)
[![YouTube](https://img.shields.io/badge/YouTube-@edwinbermudez91-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://www.youtube.com/@edwinbermudez91)
[![GitHub](https://img.shields.io/badge/GitHub-@edwinbermudez91-181717?style=for-the-badge&logo=github&logoColor=white)](https://github.com/edwinbermudez91)
[![Portafolio](https://img.shields.io/badge/Web-edwinbermudez91.github.io-0D9488?style=for-the-badge&logo=googlechrome&logoColor=white)](https://edwinbermudez91.github.io/)

<details>
<summary><img src="./assets/pill-desplegar.svg" height="20" align="absmiddle" alt="Desplegar" /> &nbsp;<b>🚀 Ecosistema de Repositorios Relacionados</b></summary>
<br>

| Repositorio | Enfoque |
| :--- | :--- |
| [**☸️ `Fundamentos-Kubernetes`**](https://github.com/edwinbermudez91/Fundamentos-Kubernetes) | Punto de partida (7 semanas desde cero hasta Helm y Proyecto Final). |
| [**🛡️ `blindando-kubernetes`**](https://github.com/edwinbermudez91/blindando-kubernetes) | Laboratorios prácticos de seguridad y *hardening* para **CKS**. |
| [**🔄 `argocd`**](https://github.com/edwinbermudez91/argocd) | Guía de estudio y laboratorios paso a paso para la certificación **CNCF CAPA**. |

</details>

---

<img src="./assets/titulos/sec-licencia.svg" width="100%" alt="Licencia" />

<br>

Distribuido bajo la [licencia MIT](./LICENSE).
