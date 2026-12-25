# Compatibilidad y diagnóstico

![Compatibilidad y diagnóstico](../assets/titulos/guia-compatibilidad-y-diagnostico.svg)

> 🧭 [🏠 Catálogo de laboratorios](../README.md#catalogo) · [Preparar el entorno](00-preparacion-entorno.md) · [Proyectos integradores](../README.md#proyectos-integradores)

La columna de recursos indica una reserva recomendada para el entorno de práctica. Los recursos de los labs acumulativos se comparten. Kind se probó con 8 GB asignados a Docker.

## Alcance de las rutas de ejecución

- `make install` despliega la base de integración para los labs 01–10, con el Lab 05 separado en Linux.
- El Lab 11 tiene una prueba HTTPS automatizada contra Kind en el workflow.
- Los labs 12 y 17 usan Docker local.
- Los labs 13–16 y 18 requieren pasos opcionales y herramientas indicados en sus guías.
- El Lab 14 necesita clúster, almacenamiento dinámico y acceso compatible a almacenamiento de objetos. MinIO incluido usa volumen efímero.

Las versiones de la tabla son referencias de laboratorio, no certificación universal de compatibilidad. Las salidas cambian según el entorno. Confirma el resultado observable en el propio clúster antes de concluir.

| Labs | Versiones de referencia | CPU / RAM recomendadas | Disco |
|---|---|---|---|
| 01–04, 06, 10 | Kubernetes 1.34, Gateway API 1.5.1, Cilium 1.20.5, kube-prometheus-stack 94.2.0 | 4 CPU / 8 GiB para la pila | 27 GiB en PVC para la pila |
| 05 | Prometheus 2.52.0 y Node Exporter 1.8.1, systemd, amd64 o arm64 | 2 CPU / 2 GiB | 10 GiB iniciales |
| 07–08 | Loki 7.7.0, Alloy 1.16.1, Tempo 3.2.2, Collector 0.114.0 | Dentro de la reserva de Kind | 10 GiB adicionales en PVC |
| 09 | Cilium 1.20.5 y Tetragon 1.8.0 | Dentro de la reserva de Kind | Almacenamiento de logs del nodo |
| 11 | La pila base y cert-manager 1.21.3 | 2 CPU / 3 GiB adicionales | 2 GiB de margen |
| 12 | Docker, Alertmanager 0.28.1, curl | Herramientas en contenedores | Imágenes Docker |
| 13 | La pila base, Argo CD y un repositorio Git accesible | 2 CPU / 3 GiB adicionales | 2 GiB de margen |
| 14 | Clúster Kubernetes dedicado, Helm, Cilium, Thanos y MinIO | 2 CPU / 3 GiB adicionales | PVC de Prometheus más 10 GiB |
| 15 | Lab 08, Python 3.12, JDK 21, agente OTel Java 2.26.1 | Local más stack del Lab 08 | Dependencias Python y agente Java |
| 16 | Kind con los labs 06–10 | Incluido en la reserva de Kind | Incluido en almacenamiento de Kind |
| 17 | Docker y Python local | Servidor local | Entorno virtual local |
| 18 | Kubernetes, Prometheus, kubelet y kube-state-metrics | 2 CPU / 3 GiB adicionales | Depende del almacenamiento dinámico |

| Componente | Qué comprobar |
|---|---|
| Prometheus | Si faltan destinos, comprueba el ServiceMonitor, EndpointSlices, labels y conectividad. Consulta `/api/v1/targets`. |
| Grafana | Revisa los logs de los sidecars y las etiquetas de ConfigMaps si faltan tableros o fuentes de datos. |
| Gateway | Consulta las condiciones Accepted, ResolvedRefs y Programmed. En Kind, comprueba el pool de IP y las cabeceras Host. |
| Linux | Usa `journalctl -u prometheus -u node_exporter` y comprueba ambos puertos desde loopback. |
| Loki y Alloy | Revisa los logs de Alloy, el RBAC de lectura de pods y la consulta `{namespace="demo-app"}`. |
| Collector y Tempo | Revisa fallos de exportación, endpoints OTLP y que el puerto 3200 responda a la búsqueda por ID. |
| Cilium y Tetragon | Revisa el estado del agente, Relay y ServiceMonitor. En Tetragon consulta el contenedor export-stdout. |
| SLO y Alertmanager | Comprueba volumen de tráfico, salud de reglas y estados pending/firing antes de revisar la entrega. |
| Labs avanzados | Usa las secciones de verificación y limpieza de cada guía. |
