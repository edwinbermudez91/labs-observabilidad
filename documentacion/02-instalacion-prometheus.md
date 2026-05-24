# 02. Instalación de Prometheus Operator y Mejores Prácticas

Esta guía detalla la instalación del **kube-prometheus-stack** en el cluster `labs.iximuiz` utilizando Helm. Nos enfocaremos en aplicar configuraciones de nivel de producción que cubren persistencia, afinidad, límites de recursos y almacenamiento óptimo para la base de datos de series temporales (TSDB) de Prometheus.

---

## 1. Requisitos Previos

Antes de proceder, asegúrate de tener configurado tu acceso local al cluster:
* Herramientas instaladas: `kubectl` y `helm` (v3+).
* Contexto apuntando al cluster correcto:
  ```bash
  kubectl cluster-info --context labs.iximuiz
  ```

---

## 2. Definición del Namespace

El aislamiento lógico es el primer paso de seguridad. Crearemos el archivo `manifiestos/prometheus-operator/namespace.yaml` para declarar nuestro espacio de nombres:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: monitoring
  labels:
    kubernetes.io/metadata.name: monitoring
    security.kubernetes.io/enforce: restricted # Habilita perfiles de seguridad estrictos
```

---

## 3. Estrategia de Configuración de `values.yaml` (Best Practices)

Para un despliegue de nivel empresarial, nunca debemos utilizar los valores por defecto del Helm Chart. A continuación se detallan las decisiones de diseño aplicadas en nuestro archivo de configuración:

### A. Gestión de Memoria y CPU (Evitar OOMKills)
Prometheus consume memoria de forma directamente proporcional al número de métricas activas (series temporales) y a la tasa de ingestión. Si se queda sin memoria, el kernel de Linux matará el pod (`OOMKilled`).
* **Límites estrictos**: Definiremos límites realistas y peticiones (`requests`) garantizadas para que el planificador de Kubernetes coloque a Prometheus en nodos con suficientes recursos.
* **Retención de memoria**: Configuramos `--storage.tsdb.retention.time` y `--storage.tsdb.retention.size` para evitar llenar el disco.

### B. Persistencia del Almacenamiento (TSDB)
Por defecto, el Chart despliega Prometheus con almacenamiento efímero (`emptyDir`), lo que significa que si el pod se reinicia, **se pierden todas las métricas históricas**.
* **StatefulSets con PVC**: Configuramos plantillas de reclamo de volumen (`volumeClaimTemplates`) para aprovisionar dinámicamente discos persistentes (utilizando un StorageClass rápido, como `local-path`, `gp3` o el StorageClass por defecto del cluster).

### C. Desactivación de Ingress por Defecto
Dado que expondremos el servicio mediante **Gateway API** con **Cilium**, desactivamos las configuraciones de Ingress nativas del Chart para evitar conflictos y recursos redundantes.

---

## 4. Despliegue Paso a Paso

Sigue estos pasos en tu terminal para ejecutar la instalación:

### Paso 1: Añadir y Actualizar el Repositorio de Helm
```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
```

### Paso 2: Crear el Namespace
```bash
kubectl apply -f manifiestos/prometheus-operator/namespace.yaml
```

### Paso 3: Aplicar la Instalación del Chart
Ejecuta la instalación de Helm apuntando a nuestro archivo de configuración optimizado:
```bash
helm install prometheus-stack prometheus-community/kube-prometheus-stack \
  --namespace monitoring \
  -f manifiestos/prometheus-operator/values.yaml
```

---

## 5. Ajustes de Rendimiento de la TSDB (Prometheus Internals)

Cuando modifiques los parámetros del TSDB de Prometheus en el archivo `values.yaml`, ten en cuenta las siguientes mejores prácticas:

1. **Retención Basada en Tamaño (`retention.size`)**:
   * *Regla de Oro*: Establece la retención basada en tamaño al **80%** de la capacidad total del volumen persistente configurado. Esto evita que Prometheus deje de funcionar si el volumen se llena por completo debido a un pico inesperado en la ingesta de métricas.
   * *Configuración*: Si el PVC es de `50Gi`, ajusta la retención a `40GiB`.

2. **Bloques de Compactación (Compaction)**:
   * Prometheus escribe datos en memoria en bloques de 2 horas. Luego, los escribe en disco. No cambies los intervalos de compactación a menos que seas un usuario experto, ya que alterar esto puede incrementar drásticamente el consumo de E/S de disco.

3. **Scrape Interval vs Evaluation Interval**:
   * **Scrape Interval**: Frecuencia con la que Prometheus consulta métricas (por defecto `30s`). Para entornos de producción grandes, `30s` o `60s` es ideal para no saturar la red ni la base de datos.
   * **Evaluation Interval**: Frecuencia con la que Prometheus evalúa las reglas de alertas (por defecto `30s`). Mantén este valor idéntico o ligeramente superior al `scrapeInterval`.

---

## 6. Comandos de Verificación del Estado

Una vez instalado, ejecuta los siguientes comandos para verificar que la pila está saludable:

```bash
# Verificar que todos los pods en el namespace 'monitoring' estén Running
kubectl get pods -n monitoring

# Listar los StatefulSets creados (Prometheus y Alertmanager)
kubectl get statefulset -n monitoring

# Comprobar que los PVC (Reclamaciones de Volúmenes) se hayan enlazado correctamente (Bound)
kubectl get pvc -n monitoring

# Verificar que los CRDs de Prometheus se hayan registrado correctamente en el cluster
kubectl get crd | grep coreos
```
