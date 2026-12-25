# 14. Alta disponibilidad con Thanos y MinIO

![14. Alta disponibilidad con Thanos y MinIO](../assets/titulos/guia-14-thanos-minio.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 13 · Argo CD](13-argocd.md) · [15 · OTel Python/Java ➡️](15-otel-python-java.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

**Objetivo** — Consultar dos réplicas de Prometheus, deduplicar sus métricas y leer bloques históricos desde almacenamiento de objetos.

## Antes de empezar

Requiere un clúster Kubernetes dedicado con la pila base, Cilium, Helm y almacenamiento dinámico. Las dos réplicas usan PVC. MinIO usa almacenamiento efímero en este ejercicio. La imagen de MinIO está fijada por digest y procede de una compilación comunitaria. Ejecuta desde la raíz y usa el kubeconfig del clúster de práctica.

## Arquitectura

```mermaid
flowchart LR
    A["Prometheus réplica 0"] --> C["Thanos Query"]
    B["Prometheus réplica 1"] --> C
    A -->|"Sidecar · bloques TSDB"| D[("MinIO · bucket thanos")]
    B -->|"Sidecar · bloques TSDB"| D
    D --> E["Thanos Store Gateway"]
    E --> C
    C --> F["PromQL · deduplicación"]

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
```

## Paso 1 · Iniciar MinIO y preparar Prometheus

```bash
laboratorios/14-thanos-minio/instalar-minio.sh
laboratorios/14-thanos-minio/actualizar-prometheus.sh
```

Ejecuta estos comandos en orden. **Resultado esperado** — el Deployment `lab14-minio` queda disponible y el script confirma o crea el bucket `thanos`. Las credenciales aleatorias se guardan como Secrets y no se imprimen.

Para usar un MinIO existente, prepara un bucket `thanos` y registra la configuración con `crear-secret.sh /ruta/privada/objstore.yml`. Usa [objstore.example.yml](../laboratorios/14-thanos-minio/objstore.example.yml) como referencia y permite el acceso por red al endpoint. Mantén el archivo privado fuera de Git.

Comprueba que hay dos pods Prometheus listos antes de continuar.

## Paso 2 · Instalar Query y Store Gateway

Usa el mismo kubeconfig. Con el nombre estándar del release, el script encuentra el Service de descubrimiento predeterminado. Si el Service es distinto, indícalo en `LAB14_DISCOVERY`.

```bash
laboratorios/14-thanos-minio/instalar-consulta.sh
```

Abre `http://127.0.0.1:19090`. El script aplica las políticas necesarias para MinIO incluido. Para un bucket externo, adapta los destinos de salida de Prometheus y Store Gateway.

En la pestaña Stores deben aparecer dos endpoints Prometheus y Store Gateway. La consulta `up{job="pagos-api"}` con deduplicación activada debe devolver dos series. Desactívala temporalmente para observar las series de ambas réplicas y vuelve a activarla al terminar.

## Paso 3 · Comprobar disponibilidad, deduplicación e historial

Los bloques TSDB reales suelen cerrarse después de unas dos horas. Verifica en MinIO un objeto `meta.json` y consulta ese rango a través de Store Gateway. Si el laboratorio dura menos, registra «bloque todavía no cerrado» y no cuentes esa consulta como verificación histórica.

Para comprobar continuidad, elimina un pod Prometheus y observa que Query entrega datos de la otra réplica mientras el pod se recupera. Ejecuta un único Compactor si practicas compactación o retención.

## Limpieza

Elimina Query, Store Gateway y las políticas del laboratorio. Restaura réplicas y valores anteriores de Helm. Para retirar MinIO local, elimina sus manifiestos y los Secrets `lab14-minio` y `lab14-objstore`. El bucket local se pierde al eliminar MinIO.

[Siguiente: OpenTelemetry Python y Java](15-otel-python-java.md) · [Índice](../README.md)

[Sidecar de Thanos](https://thanos.io/tip/components/sidecar.md) · [Query y deduplicación](https://thanos.io/tip/components/query.md).

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 13 · Argo CD](13-argocd.md) · [15 · OTel Python/Java ➡️](15-otel-python-java.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
