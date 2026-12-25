# 02. Instalación de Prometheus Operator y Mejores Prácticas

![02. Instalación de Prometheus Operator y Mejores Prácticas](../assets/titulos/guia-02-instalacion-prometheus.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 01 · Arquitectura](01-introduccion-y-arquitectura.md) · [03 · Grafana ➡️](03-instalacion-grafana.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

Esta guía instala Prometheus Operator y kube-prometheus-stack con Helm en el clúster de laboratorio ya seleccionado. El objetivo es reconocer sus componentes y comprobar almacenamiento, pods y reglas.

## Antes de empezar

Completa la preparación en Kind o selecciona un clúster Kubernetes de laboratorio. Requiere kubectl, Helm 3 y acceso a un StorageClass. No uses un clúster compartido o de producción. Ejecuta desde la raíz del repositorio. En una terminal nueva, configura KUBECONFIG y confirma el contexto antes de aplicar manifiestos.

---

## Arquitectura

```mermaid
flowchart LR
    A["Helm · kube-prometheus-stack"] --> B["Prometheus Operator"]
    B --> C["Prometheus StatefulSet"]
    B --> D["Alertmanager StatefulSet"]
    C --> E[("PVC · TSDB")]
    C -->|"consulta targets"| F["Exporters y Services"]
    C -->|"reglas"| D
    G["Grafana"] -->|"PromQL"| C

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
```

## 1. Requisitos previos

Antes de proceder, asegúrate de tener configurado tu acceso local al cluster:
* Herramientas instaladas: `kubectl` y `helm` (v3+).
* Contexto apuntando al cluster correcto:
  ```bash
  kubectl cluster-info --context labs.iximiuz
  ```

Para el Kind de este repositorio, el contexto esperado es `kind-labs-observabilidad`. El nombre `labs.iximiuz` solo corresponde a quien haya configurado ese clúster.

---

## 2. Definición del Namespace

El aislamiento lógico es el primer paso de seguridad. Crearemos el archivo `manifiestos/prometheus-operator/namespace.yaml` para declarar nuestro espacio de nombres. Dado que `prometheus-node-exporter` requiere acceso a métricas del host (`hostNetwork`, `hostPID` y `/proc`), configuramos `enforce: privileged` y mantenemos auditoría/advertencias en `baseline`:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: monitoring
  labels:
    kubernetes.io/metadata.name: monitoring
    pod-security.kubernetes.io/enforce: privileged
    pod-security.kubernetes.io/audit: baseline
    pod-security.kubernetes.io/warn: baseline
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

**Resultado esperado** — Helm confirma que se añadieron los repositorios sin error. `helm search repo prometheus-community/kube-prometheus-stack --versions | head` muestra el chart.

### Paso 2: Crear el Namespace y el Almacenamiento Local (`StorageClass` + `PVs`)
```bash
kubectl apply -f manifiestos/prometheus-operator/namespace.yaml
kubectl apply -f manifiestos/prometheus-operator/localhost-storage.yaml
```

**Resultado esperado** — namespace `monitoring` y recursos de almacenamiento creados. Revisa `kubectl get storageclass`. En un clúster sin clase predeterminada, configura almacenamiento apropiado antes de instalar. Los PV `localhost` están pensados para el entorno local descrito por el manifiesto.

### Paso 3: Aplicar la Instalación del Chart
Ejecuta la instalación de Helm apuntando a nuestro archivo de configuración optimizado:
```bash
helm upgrade --install prometheus-stack prometheus-community/kube-prometheus-stack --version 94.2.0 \
  --namespace monitoring \
  -f manifiestos/prometheus-operator/values.yaml
```

Espera a que termine el comando. La instalación de charts puede tardar varios minutos.

---

## 5. Ajustes de Rendimiento de la TSDB (La Regla del 80%)

> 🧠 **Cómo recordar el ciclo de almacenamiento de Prometheus:** `RAM (2h + WAL) → Compactación en Disco → Tope de Seguridad al 80% del PVC`.

```mermaid
flowchart LR
    classDef mem fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef disk fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef guard fill:#ffebee,stroke:#c62828,stroke-width:2px,color:#b71c1c;

    IN["📥 Scrape cada 30s"] --> HEAD["⚡ Head Block en RAM (2 horas) + WAL"]:::mem
    HEAD -->|"Compactación automática"| PVC[("💾 PVC Persistente: 20Gi")]:::disk
    PVC --> GUARD["🛡️ Límite TSDB: 16GB (80%) o 31 días"]:::guard

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
```

Cuando modifiques los parámetros del TSDB de Prometheus en el archivo `values.yaml`, ten en cuenta las siguientes mejores prácticas:

1. **Retención Basada en Tamaño (`retentionSize`)**:
   * *Regla de Oro*: Establece la retención basada en tamaño al **80%** de la capacidad total del volumen persistente configurado. Esto evita que Prometheus deje de funcionar si el volumen se llena por completo debido a un pico inesperado en la ingesta de métricas.
   * *Configuración aplicada en `values.yaml`*: Para nuestro PVC de `20Gi`, ajustamos `retentionSize: "16GB"` (y `retention: "31d"`).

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

**Resultado esperado** — los Pods del namespace quedan `Running` o `Completed`, los PVC muestran `Bound` y están presentes CRD como `prometheuses.monitoring.coreos.com` y `servicemonitors.monitoring.coreos.com`.

```bash
kubectl -n monitoring rollout status statefulset/prometheus-prometheus-stack-kube-prom-prometheus --timeout=300s
kubectl -n monitoring get prometheus
```

El nombre del StatefulSet puede variar con la versión del chart. Si no coincide, usa `kubectl get statefulset -n monitoring` y comprueba el objeto Prometheus. Un PVC `Pending` suele indicar un StorageClass inexistente o sin capacidad. Un pod `Pending` puede indicar CPU o memoria insuficientes.

## Limpieza

Si solo completaste esta práctica en un clúster de laboratorio y vas a retirarla, ejecuta `helm uninstall prometheus-stack -n monitoring`. Revisa los PVC antes de borrar datos. Para el entorno dedicado Kind completo, usa `make clean` desde la raíz.

[Siguiente: Grafana](03-instalacion-grafana.md) · [Índice](../README.md)

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 01 · Arquitectura](01-introduccion-y-arquitectura.md) · [03 · Grafana ➡️](03-instalacion-grafana.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
