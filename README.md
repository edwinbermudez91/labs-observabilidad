# Laboratorios de Observabilidad Cloud Native

**Aprende observabilidad paso a paso.** Despliega una pila de Prometheus y Grafana, instrumenta aplicaciones y sigue un incidente desde la alerta hasta su causa.

[![Validación](https://github.com/edwinbermudez91/labs-observabilidad/actions/workflows/validacion.yml/badge.svg)](https://github.com/edwinbermudez91/labs-observabilidad/actions/workflows/validacion.yml)
[![Licencia MIT](https://img.shields.io/badge/licencia-MIT-2563eb.svg)](LICENSE)

18 prácticas con Kubernetes, Prometheus, Grafana, Loki, Tempo, OpenTelemetry, Cilium, Thanos y OpenCost. El material está en español. Los ejemplos usan datos sintéticos.

> Laboratorio educativo. Los umbrales y costes son demostrativos. No uses estos despliegues como configuración de producción sin revisarlos.

## Empieza aquí

Elige la ruta que corresponda a tu entorno. Para el recorrido acumulativo de Kubernetes, Kind instala la base de prácticas y no requiere cambiar el contexto global de kubectl.

| Entorno | Requisitos | Inicio |
|---|---|---|
| Kind local | Docker, Kind 0.33, kubectl, Helm, Python 3.9+ y 8 GiB asignados a Docker | Ejecuta los pasos de abajo |
| Kubernetes existente | Clúster de laboratorio, kubectl, Helm y almacenamiento dinámico | Sigue los prerrequisitos del laboratorio elegido |
| Linux con systemd | VM Ubuntu/Debian/RHEL, amd64 o arm64 y sudo | [Lab 05](prometheus-linux/README.md) |
| Docker local | Docker y curl | [Lab 12](documentacion/12-alertmanager.md) o [Lab 17](documentacion/17-pyroscope.md) |

Sigue [Preparar el entorno](documentacion/00-preparacion-entorno.md) si necesitas instalar y verificar las herramientas paso a paso. Para Kind, desde la raíz:

```bash
python3 --version
docker info
kind version
kubectl version --client
helm version
make install
```

La última orden crea el clúster dedicado `labs-observabilidad`, instala la pila y ejecuta el smoke test. La operación puede tardar varios minutos. Mantén una terminal abierta en la raíz del proyecto para los siguientes comandos. En esa terminal, configura el kubeconfig dedicado:

```bash
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
kubectl config current-context
kubectl get pods -A
```

El contexto esperado es `kind-labs-observabilidad`. Si abres otra terminal, repite la asignación de `KUBECONFIG`. Así los comandos de la práctica usan el clúster creado para este repositorio.

Para verificar la pila:

```bash
make smoke
```

Al terminar toda la ruta Kind, elimina el entorno dedicado con `make clean`. Esto elimina ese clúster y sus datos locales.

## Ruta de aprendizaje

```mermaid
flowchart TD
    A["Preparar el entorno"] --> B["01–04 · Fundamentos de Kubernetes"]
    A --> C["05 · Prometheus en Linux"]
    B --> D["06 · Métricas RED"]
    D --> E["07 · Logs con Loki"]
    E --> F["08 · Trazas con Tempo"]
    F --> G["09 · Red con Hubble y Tetragon"]
    G --> H["10 · SLO y alertas"]
    H --> I["11–18 · Prácticas avanzadas"]
    I --> J["Proyectos integradores"]
    style A fill:#2563eb,color:#fff
    style H fill:#7c3aed,color:#fff
    style J fill:#059669,color:#fff
```

## Catálogo

| Lab | Vas a construir | Guía |
|---|---|---|
| 01 | Arquitectura de observabilidad y modelo Pull | [Introducción](documentacion/01-introduccion-y-arquitectura.md) |
| 02 | Prometheus Operator y almacenamiento TSDB | [Prometheus](documentacion/02-instalacion-prometheus.md) |
| 03 | Dashboards en Grafana como código | [Grafana](documentacion/03-instalacion-grafana.md) |
| 04 | Rutas HTTP con Gateway API y Cilium | [Gateway API](documentacion/04-exposicion-gateway-api.md) |
| 05 | Prometheus y Node Exporter en Linux | [Guía Linux](prometheus-linux/README.md) |
| 06 | Métricas RED, scraping y alertas | [Instrumentación](documentacion/06-instrumentacion-red-alertas.md) |
| 07 | Logs de aplicaciones con Loki y Alloy | [Logs](documentacion/07-logs-loki-alloy.md) |
| 08 | Trazas distribuidas con OpenTelemetry y Tempo | [Trazas](documentacion/08-trazas-otel-tempo.md) |
| 09 | Flujos de red y eventos de kernel con eBPF | [Hubble y Tetragon](documentacion/09-ebpf-hubble-tetragon.md) |
| 10 | SLO, presupuesto de error y burn rate | [SRE](documentacion/10-sre-slos-burn-rate.md) |
| 11 | HTTPS local con cert-manager y Gateway API | [HTTPS](documentacion/11-https-cert-manager.md) |
| 12 | Enrutamiento de alertas | [Alertmanager](documentacion/12-alertmanager.md) |
| 13 | Reconciliación GitOps con Argo CD | [Argo CD](documentacion/13-argocd.md) |
| 14 | Alta disponibilidad de Prometheus con Thanos y MinIO | [Thanos](documentacion/14-thanos-minio.md) |
| 15 | Instrumentación Python y Java con OpenTelemetry | [OTel](documentacion/15-otel-python-java.md) |
| 16 | Diagnóstico guiado de incidentes | [GameDay](documentacion/16-gameday.md) |
| 17 | Perfilado de CPU con Pyroscope | [Profiling](documentacion/17-pyroscope.md) |
| 18 | Estimación de costes con OpenCost | [FinOps](documentacion/18-opencost.md) |

La [guía de compatibilidad](documentacion/compatibilidad-y-diagnostico.md) detalla versiones y recursos recomendados. Cada laboratorio explica dependencias, ejecución, verificación y limpieza. El Lab 05 y los labs 11–18 pueden hacerse de manera independiente si se cumplen sus requisitos.

## Cómo seguir una guía

Lee los prerrequisitos, comprueba el entorno, ejecuta los pasos en orden y compara cada salida con el resultado esperado. Las cifras de carga y costes son simuladas. Guarda las evidencias para ti y omite credenciales, kubeconfig, certificados privados y datos personales.

Para generar carga en el recorrido Kind después de instalar la pila:

```bash
scripts/carga.sh normal
```

Los modos `errores`, `latencia` y `slo` generan fallos o demoras intencionales. Úsalos solo en el clúster de laboratorio.

## Proyectos integradores

- **A · Plataforma con TLS y GitOps** reúne cert-manager, Gateway API y Argo CD. Reutiliza labs 11 y 13. El despliegue unificado aún requiere guía propia.
- **B · GameDay de observabilidad** practica alertas, registros, trazas y flujos de red. El Lab 16 aporta escenarios individuales; falta un recorrido facilitado de diez minutos que combine las tres señales.
- **C · Retención y alta disponibilidad** combina Thanos, Prometheus y almacenamiento de objetos. Reutiliza el Lab 14. La lectura histórica necesita bloque cerrado o una prueba sintética documentada y validada en el entorno objetivo.

Los [labs 11–18](documentacion/11-https-cert-manager.md) contienen ejercicios de estas áreas. Consulta las respectivas guías para conocer su alcance y requisitos.

## Estructura

```text
documentacion/    guías de los laboratorios y compatibilidad
manifiestos/      recursos Kubernetes y configuración Helm
laboratorios/     scripts y componentes auxiliares para labs 11–18
prometheus-linux/ instalación Linux con systemd
scripts/          instalación Kind, pruebas y generación de carga
tests/            configuración de integración
```

## Mantenimiento del proyecto

La validación automatizada está en [GitHub Actions](.github/workflows/validacion.yml). Para contribuir, instalar herramientas y ejecutar `make validate`, consulta [CONTRIBUTING.md](CONTRIBUTING.md). El [CHANGELOG](CHANGELOG.md) registra cambios y [SECURITY.md](SECURITY.md) explica cómo reportar vulnerabilidades.

## Licencia

Distribuido bajo la [licencia MIT](LICENSE).
