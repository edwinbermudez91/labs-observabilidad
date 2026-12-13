# 14. Alta disponibilidad con Thanos y MinIO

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
```

## Paso 1 · Iniciar MinIO y preparar Prometheus

```bash
laboratorios/14-thanos-minio/instalar-minio.sh
laboratorios/14-thanos-minio/actualizar-prometheus.sh
```

Para usar un MinIO existente, prepara un bucket `thanos` y registra la configuración con `crear-secret.sh /ruta/privada/objstore.yml`. Usa [objstore.example.yml](../laboratorios/14-thanos-minio/objstore.example.yml) como referencia y permite el acceso por red al endpoint. Mantén el archivo privado fuera de Git.

Comprueba que hay dos pods Prometheus listos antes de continuar.

## Paso 2 · Instalar Query y Store Gateway

Usa el mismo kubeconfig. Con el nombre estándar del release, el script encuentra el Service de descubrimiento predeterminado. Si el Service es distinto, indícalo en `LAB14_DISCOVERY`.

```bash
laboratorios/14-thanos-minio/instalar-consulta.sh
```

Abre `http://127.0.0.1:19090`. El script aplica las políticas necesarias para MinIO incluido. Para un bucket externo, adapta los destinos de salida de Prometheus y Store Gateway.

## Paso 3 · Comprobar disponibilidad, deduplicación e historial

En la vista Stores de Query verifica las dos réplicas y Store Gateway. Compara `up{job="pagos-api"}` con y sin deduplicación. En la pila base, las dos réplicas devuelven cuatro series sin deduplicar y dos con deduplicación. Los bloques TSDB reales suelen cerrarse después de unas dos horas. Verifica el objeto `meta.json` en MinIO y consulta ese rango a través de Store Gateway.

Para comprobar continuidad, elimina un pod Prometheus y observa que Query entrega datos de la otra réplica mientras el pod se recupera. Ejecuta un único Compactor si practicas compactación o retención.

## Limpieza

Elimina Query, Store Gateway y las políticas del laboratorio. Restaura réplicas y valores anteriores de Helm. Para retirar MinIO local, elimina sus manifiestos y los Secrets `lab14-minio` y `lab14-objstore`. El bucket local se pierde al eliminar MinIO.

[Siguiente: OpenTelemetry Python y Java](15-otel-python-java.md) · [Índice](../README.md)

[Sidecar de Thanos](https://thanos.io/tip/components/sidecar.md) · [Query y deduplicación](https://thanos.io/tip/components/query.md).
