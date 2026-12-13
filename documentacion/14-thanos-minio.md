# 14. Alta disponibilidad con Thanos y MinIO

Requiere un clúster dedicado con la pila base, Cilium, Helm y almacenamiento dinámico para las dos réplicas de Prometheus. MinIO usa un volumen efímero y credenciales generadas en Secrets de Kubernetes. El manifiesto fija por digest una [compilación comunitaria](https://github.com/intikhab49/minio-from-source).

```bash
laboratorios/14-thanos-minio/instalar-minio.sh
laboratorios/14-thanos-minio/actualizar-prometheus.sh
```

Para usar un MinIO existente, prepara un bucket `thanos` y registra la configuración con `crear-secret.sh /ruta/privada/objstore.yml`. Usa [objstore.example.yml](../laboratorios/14-thanos-minio/objstore.example.yml) como referencia y permite el acceso por red al endpoint.

Aplica Query y Store Gateway con el mismo kubeconfig. Con el nombre estándar del release, el script encuentra el Service de descubrimiento por defecto. Si tu Service tiene otro nombre, indícalo en `LAB14_DISCOVERY`.

```bash
laboratorios/14-thanos-minio/instalar-consulta.sh
```

Abre `http://127.0.0.1:19090`. El script aplica las políticas necesarias para el MinIO incluido. Para un bucket externo, adapta los destinos de salida de Prometheus y Store Gateway.

En la vista Stores de Query verifica las dos réplicas y Store Gateway. Compara `up{job="pagos-api"}` con y sin deduplicación. Las dos réplicas de Prometheus devuelven cuatro series sin deduplicar y dos con deduplicación. Los bloques que genera Prometheus normalmente requieren un ciclo de TSDB de aproximadamente dos horas. Verifica el objeto `meta.json` en MinIO y consulta ese rango con un Query conectado únicamente a Store Gateway. Para una prueba corta en Kind desechable se puede generar un bloque histórico sintético con `promtool tsdb create-blocks-from openmetrics` e introducirlo en el directorio TSDB conservando el propietario del proceso de Prometheus. Para comprobar continuidad, elimina un pod de Prometheus y observa que Query sirve datos de la otra réplica mientras el pod se recupera. Si quieres compactar o aplicar retención en el bucket, ejecuta un único Compactor con el mismo Secret.

Para limpiar, ejecuta `kubectl -n monitoring delete pod/lab14-query deployment/lab14-store service/lab14-store` y `kubectl delete -f laboratorios/14-thanos-minio/red.yaml`. Restaura las réplicas y los valores anteriores de Helm. Para retirar MinIO local, ejecuta `kubectl delete -f laboratorios/14-thanos-minio/minio.yaml` y elimina los Secrets `lab14-minio` y `lab14-objstore` en monitoring. El bucket local se pierde al eliminar el pod.

[Sidecar de Thanos](https://thanos.io/tip/components/sidecar.md/) · [Consulta y deduplicación](https://thanos.io/tip/components/query.md/).
