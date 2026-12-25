# 03. Instalación, Aprovisionamiento y Tableros en Grafana

![03. Instalación, Aprovisionamiento y Tableros en Grafana](../assets/titulos/guia-03-instalacion-grafana.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 02 · Prometheus](02-instalacion-prometheus.md) · [04 · Gateway API ➡️](04-exposicion-gateway-api.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

Esta guía se centra en **Grafana**, la capa de visualización interactiva y análisis de datos de nuestra pila de observabilidad. Explicaremos cómo funciona el aprovisionamiento automático "como código" (GitOps), la estructura del servidor y las directrices de seguridad para producción.

## Antes de empezar

Requiere el Lab 02 y acceso a Grafana del clúster. En Kind, configura `KUBECONFIG="$PWD/.lab-kind/kubeconfig"` en esta terminal. Ejecuta los comandos desde la raíz del repositorio.

---

## 1. Funcionamiento e Integración en la Pila

Grafana se instala como parte integrada del chart `kube-prometheus-stack` (como un sub-chart). Esto permite que el operador configure automáticamente a **Prometheus como origen de datos predeterminado** nada más arrancar, eliminando la necesidad de configuraciones manuales en la interfaz gráfica.

### Flujo GitOps de Tableros ("Dashboards as Code")

> 🧠 **Cómo recordarlo:** **Tú nunca editas dashboards a mano en la UI.** Creas un `ConfigMap` con la etiqueta `grafana_dashboard: "1"` y el contenedor **Sidecar** lo inyecta en caliente sin reiniciar Grafana.

```mermaid
flowchart LR
    classDef git fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;
    classDef pod fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef prom fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;

    CM["📄 1️⃣ ConfigMap en K8s - label grafana_dashboard=1"]:::git

    subgraph GrafPod ["📦 Pod de Grafana (UID 472 non-root)"]
        SC["🔍 2️⃣ Contenedor Sidecar (k8s-sidecar)"]:::pod
        VOL[("📂 /tmp/dashboards")]:::pod
        GF["📊 3️⃣ Contenedor Grafana (:3000)"]:::pod
    end

    PROM["🔥 4️⃣ Prometheus (:9090)"]:::prom

    CM -->|"Watch API Server"| SC
    SC -->|"Escribe JSON en caliente"| VOL
    VOL -->|"Hot-reload automático"| GF
    GF -->|"Consultas PromQL"| PROM

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
```

Comprueba primero el Service y abre el port-forward a Grafana:

```bash
kubectl -n monitoring get service prometheus-stack-grafana
kubectl -n monitoring port-forward service/prometheus-stack-grafana 13000:80
```

En otra terminal consulta la salud y abre el tablero en el navegador:

```bash
curl -fsS http://127.0.0.1:13000/api/health
```

La respuesta debe incluir `"database":"ok"`. Tras aplicar un ConfigMap etiquetado, el tablero debe aparecer en la carpeta de aprovisionamiento. Si falta, revisa logs del sidecar y nombre de carpeta. Detén el port-forward con Ctrl+C.

---

## 2. Aprovisionamiento "Como Código" (GitOps)

### Antes de empezar

Requiere el Lab 02 y acceso a Grafana del clúster. En Kind, configura `KUBECONFIG="$PWD/.lab-kind/kubeconfig"` en esta terminal. Ejecuta los comandos desde la raíz del repositorio.

Una mala práctica habitual es crear o importar dashboards directamente en la interfaz de Grafana. Si el pod de Grafana se elimina o el almacenamiento se corrompe, todos los cambios manuales se pierden.

Para evitar esto, implementamos un enfoque GitOps utilizando un **Sidecar de Kubernetes** (`kiwigrid/k8s-sidecar`):
1. El sidecar corre como un contenedor secundario dentro del Pod de Grafana.
2. Escucha continuamente el API de Kubernetes buscando `ConfigMaps` en el namespace `monitoring` que contengan la etiqueta:
   ```yaml
   labels:
     grafana_dashboard: "1"
   ```
3. Cuando detecta un ConfigMap con esa etiqueta, extrae el archivo JSON del dashboard y lo inyecta dinámicamente en el directorio de trabajo de Grafana (`/tmp/dashboards`).
4. Grafana recarga el tablero automáticamente **sin necesidad de reiniciar**.

### Ejemplo de ConfigMap para un Dashboard
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: mi-dashboard-personalizado
  namespace: monitoring
  labels:
    grafana_dashboard: "1"
data:
  mi-dashboard.json: |
    {
      "annotations": {},
      "editable": false,
      "title": "Laboratorio · Mi primer dashboard",
      "schemaVersion": 39,
      "version": 1,
      "panels": [
        {
          "id": 1,
          "type": "timeseries",
          "title": "Targets disponibles",
          "datasource": {"type": "prometheus", "uid": "prometheus"},
          "targets": [{"expr": "up", "legendFormat": "{{job}} / {{instance}}"}],
          "gridPos": {"h": 8, "w": 24, "x": 0, "y": 0}
        }
      ]
    }
```

Guarda el JSON completo en la clave del ConfigMap. Tras aplicar el manifiesto, busca **Laboratorio · Mi primer dashboard** en Grafana. Con el stack base, el panel `up` debe mostrar series. El UID del datasource puede variar entre instalaciones. Si el panel aparece vacío, comprueba el datasource Prometheus en **Connections → Data sources** y que existan targets en estado `UP`.

### Verificar el acceso local a Grafana

En una terminal con el kubeconfig del entorno:

```bash
kubectl -n monitoring port-forward svc/prometheus-stack-grafana 13000:80
```

Abre `http://127.0.0.1:13000`. En otra terminal puedes validar la respuesta:

```bash
curl -fsS http://127.0.0.1:13000/api/health
```

Se espera JSON con `"database":"ok"`. Detén el port-forward con Ctrl+C al terminar.

---

## 3. Mejores Prácticas de Seguridad en Grafana

Para garantizar que el despliegue en `labs.iximiuz` sea seguro, aplicamos los siguientes estándares:

### A. Ejecución No Privilegiada (Non-Root)
Grafana está configurado para ejecutarse bajo el identificador de usuario `472` (usuario `grafana` por defecto en su imagen oficial) y grupo `472`.
* **Security Context**:
  ```yaml
  securityContext:
    runAsUser: 472
    runAsGroup: 472
    fsGroup: 472
  ```
  Esto previene que si un atacante logra comprometer el contenedor de Grafana, tenga acceso de root al nodo subyacente.

### B. Gestión de Credenciales de Administrador
* Nunca se debe mantener la contraseña por defecto (`admin/admin` o `admin/prom-operator`).
* En nuestro archivo de configuración `values.yaml`, definiremos una referencia a un Secret de Kubernetes para inyectar de forma segura la contraseña del administrador, evitando texto plano en Git.

### C. Almacenamiento Persistente para Sesiones y Preferencias
Aunque los dashboards se carguen como código, los usuarios pueden crear alertas en Grafana, guardar configuraciones de perfil o añadir anotaciones.
* Habilitamos persistencia en el volumen `/var/lib/grafana` utilizando un reclamo de volumen persistente (`PVC`) de forma que estos datos de estado sobrevivan a las actualizaciones de la pila de monitoreo.

---

## 4. Tableros Estándar Incluidos por Defecto

Nuestra instalación de `kube-prometheus-stack` viene preconfigurada con un conjunto excelente de tableros listos para usar, que cubren:
* **Kubernetes / Compute Resources / Namespace (Workloads)**: Monitoreo de uso de CPU y memoria a nivel de contenedores y pods por namespace.
* **CoreDNS**: Salud y tiempos de respuesta de las resoluciones DNS internas.
* **Kubernetes / API Server**: Tiempos de latencia y volumen de peticiones al API de Kubernetes.
* **Nodes**: Métricas detalladas del hardware del nodo (gracias al node-exporter).

## Limpieza

Elimina solo el ConfigMap creado para tu dashboard. Mantén los manifiestos base que usan los laboratorios siguientes. Detén los procesos de port-forward con Ctrl+C.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 02 · Prometheus](02-instalacion-prometheus.md) · [04 · Gateway API ➡️](04-exposicion-gateway-api.md) · [🩺 Diagnóstico](compatibilidad-y-diagnostico.md)

</div>
