# Proyecto integrador C · Alta disponibilidad e historial con Thanos

![Proyecto integrador C · Alta disponibilidad e historial con Thanos](../assets/titulos/guia-proyecto-integrador-c-thanos-minio.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ Proyecto B · GameDay](16-gameday.md#gameday-integrado-pedido-fallido-en-checkout) · [Proyecto A · TLS + GitOps](proyecto-integrador-a-plataforma-tls-gitops.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Resultado** — Consultar dos réplicas Prometheus con deduplicación y leer al menos un bloque histórico almacenado en MinIO.

## Alcance y prerrequisitos

Integra el [Lab 14](14-thanos-minio.md). Requiere clúster de laboratorio con Cilium, Helm, almacenamiento persistente dinámico suficiente para dos PVC de Prometheus y capacidad de esperar al cierre del bloque TSDB. El MinIO incluido usa almacenamiento efímero, por lo que los objetos desaparecen al retirar el Pod.

Esta práctica cambia la configuración del release Prometheus. Hazla en un clúster dedicado.

## Arquitectura

```mermaid
flowchart LR
    A["Prometheus 0"] -->|"Store API"| E["Thanos Query"]
    B["Prometheus 1"] -->|"Store API"| E
    A -->|"bloque cerrado"| C[("MinIO · S3")]
    B -->|"bloque cerrado"| C
    C --> D["Thanos Store Gateway"]
    D --> E
    E --> F["PromQL actual e histórico"]

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
```

## Paso 1 · Instalar MinIO y habilitar dos réplicas

Desde la raíz y con el contexto del clúster dedicado:

```bash
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
laboratorios/14-thanos-minio/instalar-minio.sh
laboratorios/14-thanos-minio/actualizar-prometheus.sh
kubectl -n monitoring get pods -l app.kubernetes.io/name=prometheus
```

Resultado esperado: dos pods Prometheus Ready y el Deployment MinIO disponible. Las credenciales se generan como Secrets.

## Paso 2 · Instalar Query y Store Gateway

En una terminal dedicada:

```bash
laboratorios/14-thanos-minio/instalar-consulta.sh
```

El script conserva abierto el port-forward en `127.0.0.1:19090`. Abre la interfaz, confirma que Stores contiene las dos réplicas y Store Gateway.

## Paso 3 · Comprobar deduplicación en datos recientes

Ejecuta `up{job="pagos-api"}` en Query. Con deduplicación habilitada se esperan dos series de endpoints. Deshabilítala en la interfaz para comprobar las series de ambas réplicas. Reactívala después.

## Paso 4 · Esperar el bloque histórico

Genera tráfico de laboratorio con `scripts/carga.sh normal`. El TSDB cierra bloques aproximadamente cada dos horas. Espera a que Thanos Sidecar suba el bloque a MinIO y confirma que Store Gateway lo lista. Consulta un rango anterior al head actual con Query.

**Aceptación histórica** — La vista Stores muestra Store Gateway saludable y una consulta en un rango respaldado por un bloque cerrado devuelve series. La existencia de un bucket o que Query inicie no comprueba por sí sola lectura histórica.

Para una presentación breve que no dure dos horas, prepara de antemano un bloque histórico compatible y valida su lectura en este entorno. No inyectes datos directamente en el TSDB activo durante la presentación. La compatibilidad de una importación sintética debe comprobarse con las versiones exactas antes de convertirla en paso de clase.

## Paso 5 · Continuidad ante una réplica caída

En un clúster desechable elimina uno de los Pods Prometheus y repite la consulta de disponibilidad. Query debe mantener la serie de la réplica restante. Espera que Kubernetes recree el Pod y documenta la recuperación.

## Criterios de aceptación

- [ ] Dos endpoints Prometheus saludables en Thanos Query.
- [ ] Deduplicación reduce a una serie por target lógico.
- [ ] Un bloque cerrado está visible en MinIO y servido por Store Gateway.
- [ ] Query mantiene datos de la réplica superviviente durante una interrupción.
- [ ] El estudiante distingue disponibilidad reciente de retención histórica.

## Limpieza

Cierra el port-forward, elimina Query y Store Gateway, y restaura el chart Prometheus al número y valores de réplicas previos. Retira políticas, manifiestos MinIO y Secrets solo después de guardar evidencia. El bucket efímero se pierde con MinIO.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ Proyecto B · GameDay](16-gameday.md#gameday-integrado-pedido-fallido-en-checkout) · [Proyecto A · TLS + GitOps](proyecto-integrador-a-plataforma-tls-gitops.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
