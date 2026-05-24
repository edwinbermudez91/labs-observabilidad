# 01. Introducción y Arquitectura de Componentes de Observabilidad

El diseño de un sistema de monitoreo robusto en Kubernetes requiere comprender el rol y comportamiento de cada componente de software. Esta guía detalla la arquitectura de **kube-prometheus-stack** en combinación con **Cilium CNI** y **Gateway API**, explicando cómo interactúa cada engranaje para proporcionar observabilidad de nivel empresarial.

---

## 1. El Concepto de Monitoreo Basado en Pull

A diferencia de los sistemas tradicionales basados en empuje (push) donde los agentes envían métricas a un servidor centralizado, Prometheus funciona principalmente bajo un modelo de **extracción (pull)**:
* **Pull (Extracción)**: Prometheus inicia periódicamente peticiones HTTP GET contra puertos específicos expuestos por las aplicaciones (los "endpoints de métricas").
* **Beneficios en Kubernetes**:
  * **Sin sobrecarga en apps**: Si la base de datos de Prometheus se satura, el servidor disminuye el ritmo de consultas o se detiene, pero las aplicaciones del cluster no se ven afectadas ni acumulan métricas en memoria.
  * **Descubrimiento de Servicios Activo**: Prometheus consulta continuamente al Servidor de API (API Server) de Kubernetes para detectar dinámicamente nuevos Pods o Services creados, autoconfigurando el raspado (scraping) sin reinicios.
  * **Validación de salud integrada**: Si Prometheus no puede realizar la consulta HTTP, inmediatamente sabe que el servicio está caído o saturado (monitoreo y salud en una sola acción).

---

## 2. El Rol del Prometheus Operator

En entornos de Kubernetes complejos, configurar Prometheus de forma manual (mediante ConfigMaps extensos y despliegues estáticos) es insostenible y propenso a errores. El **Prometheus Operator** resuelve esto introduciendo el concepto de **Custom Resource Definitions (CRDs)**, transformando la infraestructura de monitoreo en código declarativo nativo.

El Operator gestiona los siguientes recursos clave:

### A. El Recurso `Prometheus`
Define un despliegue de servidores Prometheus administrados como un `StatefulSet`. El Operator lee esta especificación para aprovisionar los pods de Prometheus, montar los volúmenes persistentes y configurar la retención de datos.

### B. El Recurso `ServiceMonitor`
Define de forma declarativa cómo se debe monitorear un grupo de Kubernetes `Services`. 
* En lugar de configurar direcciones IP o nombres DNS manualmente en Prometheus, creas un `ServiceMonitor` indicando qué etiquetas (`labels`) del servicio buscar y en qué puerto consultar las métricas.
* El Operator detecta automáticamente este recurso, valida su formato y reconfigura Prometheus en caliente (sin tiempo de inactividad) para que comience a raspar el nuevo servicio.

### C. El Recurso `PodMonitor`
Es idéntico a `ServiceMonitor`, pero realiza el descubrimiento de objetivos a nivel de `Pods` directamente, saltándose la capa del Service. Es útil para demonios o trabajos por lotes que no están expuestos detrás de un balanceador de carga interno.

### D. El Recurso `PrometheusRule`
Define reglas de alertas (Alerting Rules) y reglas de grabación (Recording Rules).
* **Alerting Rules**: Expresiones PromQL que, de cumplirse (por ejemplo, `container_memory_working_set_bytes > 90%`), indican a Prometheus que genere una alerta y la envíe al Alertmanager.
* **Recording Rules**: Permiten pre-calcular consultas PromQL costosas y guardar el resultado como una nueva serie temporal, mejorando drásticamente el rendimiento de los dashboards de Grafana.

---

## 3. Desglose detallado de Componentes

La siguiente tabla resume los componentes de software esenciales que componen nuestra arquitectura de observabilidad:

| Componente | Rol Principal | Mecanismo de Funcionamiento |
| :--- | :--- | :--- |
| **Prometheus Server** | Motor Central / TSDB | Extrae métricas vía HTTP, procesa consultas PromQL, evalúa reglas de alerta y almacena datos en su base de datos de series temporales. |
| **Alertmanager** | Gestión de Ciclo de Alertas | Recibe alertas de Prometheus, las agrupa, elimina duplicados, aplica políticas de silencio (silencing) y las envía a integraciones (Slack, PagerDuty, Webhooks). |
| **kube-state-metrics** | Métricas del Estado del Cluster | Escucha al Kubernetes API Server y genera métricas sobre el estado de los recursos (ej. cuántos pods están corriendo, recursos solicitados en Deployments, réplicas deseadas). No recolecta métricas de SO. |
| **node-exporter** | Métricas a Nivel de Nodo | Ejecutado como un `DaemonSet` en cada nodo del cluster. Expone métricas de bajo nivel del kernel de Linux (uso de CPU por núcleo, E/S de disco, estadísticas de red, memoria RAM). |
| **Grafana** | Visualización Interactiva | Consulta datos a Prometheus vía API HTTP y renderiza tableros (dashboards) enriquecidos con gráficos de series temporales, alertas visuales y mapas térmicos. |

---

## 4. Flujo de Datos e Integración de Red con Cilium

El flujo de vida de una métrica en el cluster `labs.iximuiz` sigue esta secuencia:

```text
[ Aplicación / Exportador ] 
       │ (Expone /metrics en puerto TCP)
       ▲
       │ (1. Pull HTTP mediante eBPF)
[ Prometheus Server ] ──(2. Evalúa reglas PromQL)──► [ Genera Alerta ]
       │                                                      │
       │ (4. Consulta de Datos PromQL)                        │ (3. Envía Alerta activa)
       ▼                                                      ▼
[ Grafana Server ]                                     [ Alertmanager ]
       ▲                                                      │
       │ (5. Visualiza Dashboard)                             │ (6. Notifica canal)
  [ Usuario ]                                                 ▼
                                                      [ Slack / Opsgenie ]
```

### La Ventaja de Cilium CNI en la Ingesta de Métricas
Dado que Prometheus realiza cientos o miles de peticiones HTTP por segundo en clusters medianos/grandes, el CNI tradicional (como Calico o Flannel) genera un consumo elevado de CPU en el kernel debido al procesamiento de iptables y NAT.

Con **Cilium**:
1. **Rendimiento eBPF**: La redirección del tráfico omitiendo la pila de red tradicional (iptables bypass) reduce drásticamente la latencia de las consultas HTTP de Prometheus.
2. **Políticas Basadas en Identidad**: CiliumNetworkPolicy permite restringir que únicamente los Pods con la etiqueta `app: prometheus` puedan realizar peticiones a los puertos `/metrics` de otros pods, garantizando seguridad sin afectar el rendimiento de red.
