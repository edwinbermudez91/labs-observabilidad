# 14. Alta disponibilidad con Thanos y MinIO

Requiere un clúster dedicado con la pila base, Cilium, Helm y almacenamiento dinámico para las dos réplicas de Prometheus. MinIO usa un volumen efímero y credenciales generadas en Secrets de Kubernetes.

```bash
laboratorios/14-thanos-minio/instalar-minio.sh
laboratorios/14-thanos-minio/actualizar-prometheus.sh
```

Para usar un MinIO existente, prepara un bucket `thanos` y registra la configuración con `crear-secret.sh /ruta/privada/objstore.yml`. Usa [objstore.example.yml](../laboratorios/14-thanos-minio/objstore.example.yml) como referencia y permite el acceso por red al endpoint.

Con el release actualizado, identifica el Service Thanos Discovery y guarda su nombre en `LAB14_DISCOVERY`. Aplica Query y Store Gateway con el mismo kubeconfig:

```bash
laboratorios/14-thanos-minio/instalar-consulta.sh
```

Abre `http://127.0.0.1:19090`. Da acceso por política a los pods de Query y Store a los servicios necesarios si usas el bloqueo por defecto del repositorio.

En la vista Stores de Query verifica las dos réplicas y Store Gateway. Compara `up` con y sin deduplicación. Los bloques iniciales requieren un ciclo de TSDB de aproximadamente dos horas. Verifica que MinIO reciba un bloque y consulta ese rango con Store Gateway. Para comprobar continuidad, elimina un pod de Prometheus y observa que Query sirve datos de la otra réplica mientras el pod se recupera. Si quieres compactar o aplicar retención en el bucket, ejecuta un único Compactor con el mismo Secret.

Para limpiar, ejecuta `kubectl -n monitoring delete pod/lab14-query deployment/lab14-store service/lab14-store` y restaura las réplicas y los valores anteriores de Helm. Para retirar MinIO local, ejecuta `kubectl delete -f laboratorios/14-thanos-minio/minio.yaml` y elimina los Secrets `lab14-minio` y `lab14-objstore` en monitoring. El bucket local se pierde al eliminar el pod.

[Sidecar de Thanos](https://thanos.io/tip/components/sidecar.md/) · [Consulta y deduplicación](https://thanos.io/tip/components/query.md/).
