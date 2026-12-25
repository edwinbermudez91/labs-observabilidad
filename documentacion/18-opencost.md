# 18. FinOps con OpenCost

![18. FinOps con OpenCost](../assets/titulos/guia-18-opencost.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 17 · Pyroscope](17-pyroscope.md) · [Proyecto A · TLS + GitOps ➡️](proyecto-integrador-a-plataforma-tls-gitops.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Consultar una estimación de costes por namespace y relacionarla con las métricas de recursos.

## Antes de empezar

Requiere Kubernetes con Prometheus, kubelet, kube-state-metrics y node-exporter. Los precios del laboratorio son valores simulados. La cifra es estimada, no una factura.

En un clúster externo, confirma el contexto Kubernetes antes de instalar. El script crea un release Helm y una política de red, así que úsalo en un entorno de práctica aislado.

## Arquitectura

```mermaid
flowchart LR
    A["kubelet y kube-state-metrics"] --> B["Prometheus"]
    C["OpenCost"] -->|"Consulta métricas"| B
    D["Tarifas simuladas"] --> C
    C -->|"API de asignación"| E["Estudiante"]
    E -->|"Compara CPU y RAM"| F["Coste por namespace"]

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
```

En Kind con las políticas del repositorio, los pods de OpenCost deben poder consultar Prometheus. La [política](../laboratorios/18-opencost/politica.yaml) permite esa conexión.

## Paso 1 · Instalar OpenCost

[politica.yaml](../laboratorios/18-opencost/politica.yaml)

El instalador aplica la política, instala OpenCost 2.5.36 con su ServiceMonitor y abre el port-forward. Conserva activa la terminal.

```bash
laboratorios/18-opencost/instalar.sh
```

## Paso 2 · Consultar asignaciones

En otra terminal:

```bash
laboratorios/18-opencost/verificar.sh
```

La API debe devolver datos JSON de asignación. Compara `cpuCost` y `ramCost` por namespace y ventana de 60 minutos. La configuración usa tarifas sintéticas de 0.04 por núcleo-hora y 0.005 por GiB-hora. Espera varios ciclos de scraping tras una instalación nueva. Un coste redondeado a cero puede indicar poca actividad. Si faltan series, comprueba en Prometheus `container_cpu_usage_seconds_total` y la conexión de OpenCost a Prometheus. En Kind puedes etiquetar el nodo `node.kubernetes.io/instance-type=kind-local` para identificar métricas de precio.

## Limpieza

Ejecuta `helm uninstall lab18 -n opencost`, elimina la política `lab18-opencost` y cierra el port-forward. Confirma que el release ya no aparece en Helm.

[Índice de laboratorios](../README.md)

[Instalación Helm](https://opencost.io/docs/installation/helm/) · [API de asignación](https://opencost.io/docs/integrations/api/).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 17 · Pyroscope](17-pyroscope.md) · [Proyecto A · TLS + GitOps ➡️](proyecto-integrador-a-plataforma-tls-gitops.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
