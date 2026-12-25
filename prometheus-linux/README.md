# Guía de Instalación y Arquitectura de Prometheus en Servidores Linux

![Guía de Instalación y Arquitectura de Prometheus en Servidores Linux](../assets/titulos/guia-05-linux.svg)

<!-- NAV:TOP -->
> 🧭 **Navegación:** [🏠 Catálogo](../README.md#catalogo) · [⬅️ 04 · Gateway API](../documentacion/04-exposicion-gateway-api.md) · [06 · Métricas RED ➡️](../documentacion/06-instrumentacion-red-alertas.md) · [🩺 Diagnóstico](../documentacion/compatibilidad-y-diagnostico.md)

Este directorio contiene los recursos y scripts necesarios para desplegar **Prometheus** y **Node Exporter** en un entorno de servidor Linux (VM o Bare-Metal) de forma automatizada para el laboratorio.

---

## 1. Arquitectura de Prometheus en Linux

Para comprender el flujo de métricas, es fundamental analizar la arquitectura de Prometheus. A diferencia de otros sistemas de monitoreo clásicos que son basados en *push* (los agentes envían datos a un servidor central), Prometheus funciona mediante un modelo **basado en pull** (el servidor extrae las métricas directamente de los objetivos).

### Diagrama Arquitectónico (Regla Memorable: *Descubrir → Extraer → Guardar → Consultar/Alertar*)

> 🧠 **Cómo recordarlo en 10 segundos:** En Prometheus **nadie empuja métricas al servidor** (salvo jobs efímeros vía Pushgateway). **Prometheus siempre inicia la llamada `HTTP GET /metrics`** hacia cada objetivo.

```mermaid
flowchart LR
    classDef target fill:#e8f5e9,stroke:#2e7d32,stroke-width:2px,color:#1b5e20;
    classDef server fill:#fff3e0,stroke:#ef6c00,stroke-width:2px,color:#e65100;
    classDef alert fill:#ffebee,stroke:#c62828,stroke-width:2px,color:#b71c1c;
    classDef client fill:#e3f2fd,stroke:#1565c0,stroke-width:2px,color:#0d47a1;

    subgraph PromServer ["⚙️ Servidor Linux (systemd non-root)"]
        SD["1️⃣ Service Discovery - prometheus.yml"]:::server
        RET["2️⃣ Motor Pull - HTTP GET"]:::server
        TSDB[("3️⃣ Base TSDB - /var/lib/prometheus")]:::server
        API["4️⃣ API HTTP y PromQL - :9090"]:::server

        SD -->|"Lista de IPs:Puertos"| RET
        RET -->|"Escribe bloques 2h"| TSDB
        API <-->|"Lee series"| TSDB
    end

    subgraph Targets ["🎯 Objetivos Expuestos (/metrics)"]
        NE["🐧 Node Exporter - :9100/metrics"]:::target
        APP["📦 Apps y Exporters - :xxxx/metrics"]:::target
        PGW["⏱️ Pushgateway - :9091/metrics"]:::target
    end

    subgraph Salidas ["📊 Visualización y Respuesta"]
        GRAF["📈 Grafana - Dashboard ID 1860"]:::client
        AM["🚨 Alertmanager - :9093"]:::alert
        NOTIF["💬 Slack / Email / Webhook"]:::alert
    end

    RET -->|"HTTP GET :9100/metrics"| NE
    RET -->|"HTTP GET /metrics"| APP
    RET -->|"HTTP GET :9091/metrics"| PGW

    GRAF -->|"5️⃣ Consulta PromQL"| API
    API -->|"6️⃣ Dispara Alerta"| AM
    AM -->|"Notifica"| NOTIF

    %% Flechas con colores de alto contraste
    linkStyle 0 stroke:#22c55e,stroke-width:3px
    linkStyle 1 stroke:#3b82f6,stroke-width:3px
    linkStyle 2 stroke:#f59e0b,stroke-width:3px
    linkStyle 3 stroke:#a855f7,stroke-width:3px
    linkStyle 4 stroke:#06b6d4,stroke-width:3px
    linkStyle 5 stroke:#f97316,stroke-width:3px
    linkStyle 6 stroke:#ef4444,stroke-width:3px
    linkStyle 7 stroke:#ec4899,stroke-width:3px
    linkStyle 8 stroke:#22c55e,stroke-width:3px
```

### Componentes Core del Sistema

1. **Prometheus Server (El Motor Central)**:
   * **Retrieval (Extracción)**: Es el demonio encargado de realizar peticiones HTTP GET periódicas a los endpoints `/metrics` de los objetivos descubiertos.
   * **TSDB (Base de Datos de Series Temporales)**: Almacena los datos en disco en un formato altamente optimizado para consultas de series temporales. Organiza la información en bloques de 2 horas (por defecto) y utiliza compresión eficiente.
   * **HTTP Server / API**: Expone un puerto de escucha (normalmente `:9090`) y expone la API HTTP para realizar consultas en lenguaje **PromQL** desde la UI de Prometheus o desde Grafana.
2. **Service Discovery (Descubrimiento de Servicios)**:
   * Permite que Prometheus encuentre de forma dinámica qué IP y puertos raspar. En servidores Linux tradicionales, esto se puede realizar a través de archivos estáticos (`file_sd_config`), consultas de DNS, integraciones con APIs de nube (AWS EC2, Azure, GCP) o herramientas de service registry como Consul.
3. **Exporters (Exportadores)**:
   * Son agentes ligeros que traducen métricas nativas del sistema operativo, bases de datos o servicios al formato legible de Prometheus. 
   * **Node Exporter**: Es el exportador estándar para sistemas Linux. Recolecta estadísticas a nivel de kernel como uso de CPU, paginación de memoria, E/S de disco y estadísticas de red.
4. **Pushgateway**:
   * Es un componente intermedio diseñado para trabajos de corta duración (scripts cron o lotes por segundo). Dado que duran poco tiempo y no pueden ser raspados periódicamente, empujan sus métricas al Pushgateway y Prometheus las raspa desde ahí de forma normal.
5. **Alertmanager**:
   * Prometheus evalúa expresiones matemáticas de forma periódica (ej. *¿El disco está a más del 90%?*). Si la expresión se cumple, dispara una alerta al Alertmanager, el cual se encarga de agruparlas, eliminar duplicados, aplicar periodos de silencio y despachar las notificaciones a Slack, Teams, PagerDuty o Webhooks.

---

## 2. Instalación Paso a Paso en Linux

El script adjunto [install.sh](./install.sh) automatiza por completo este proceso en distribuciones basadas en **Debian/Ubuntu** y **RHEL/Rocky Linux/CentOS**, copiando automáticamente el archivo [prometheus.yml](./prometheus.yml) del repositorio y validando su sintaxis con `promtool check config` antes de arrancar `systemd`.

### Qué hace el Script de Instalación Automatizada
1. **Detección de Arquitectura**: Identifica si el procesador es `amd64` (x86_64) o `arm64` (aarch64) para descargar los binarios oficiales correspondientes de forma transparente.
2. **Seguridad del Sistema (Aislamiento de Procesos)**:
   * Crea dos usuarios del sistema independientes (`prometheus` y `node_exporter`).
   * Ambos usuarios se configuran sin consola de login (`/sbin/nologin`) y sin directorio home real para mitigar vectores de ataque.
3. **Despliegue de Estructuras**:
   * Ubica los ejecutables en `/usr/local/bin/`.
   * Crea carpetas de configuración segura en `/etc/prometheus`.
   * Crea el directorio de almacenamiento temporal y base de datos TSDB en `/var/lib/prometheus`.
4. **Permisos Restringidos**: Asigna los propietarios correctos a cada directorio para que el proceso no corra con permisos de administrador global (root).
5. **Configuración de Systemd**:
   * Genera los archivos `.service` configurando la resiliencia (reinicio automático ante fallos).
   * Aplica directivas de seguridad modernas del kernel en el servicio (como `ProtectHome` y `ProtectSystem`).

---

## 3. Instrucciones de Ejecución

### Requisitos Previos
* Acceso con permisos de administrador (`sudo` o `root`).
* Conexión a Internet activa en el servidor para descargar los binarios de GitHub.
* Linux con systemd activo, `curl`, `tar`, `sha256sum`, `install`, `getent`, `useradd` y `groupadd`.

### Paso 1: Clonar/Copiar el script a tu servidor
Puedes clonar el repositorio o copiar el archivo [install.sh](./install.sh) junto con [prometheus.yml](./prometheus.yml) a tu servidor Linux.

### Paso 2: Otorgar Permisos de Ejecución y Correr el Script
Ejecuta los siguientes comandos en tu terminal de Linux:

```bash
# Dar permisos de ejecución al script
chmod +x install.sh

# Ejecutar la instalación completa
sudo ./install.sh
```

### Paso 3: Verificar que los Servicios estén Corriendo
Puedes verificar que tanto Prometheus como Node Exporter están activos utilizando `systemctl`:

```bash
# Verificar estado de Prometheus
systemctl status prometheus

# Verificar estado de Node Exporter
systemctl status node_exporter
```

---

## 4. Operación y Mantenimiento

### Acceso y recarga

Ambos servicios escuchan en IPv4 local. Desde otro equipo usa un túnel SSH y abre `http://127.0.0.1:9090` en el navegador.

```bash
ssh -N -L 9090:127.0.0.1:9090 usuario@servidor
```

El instalador verifica las dos descargas mediante SHA-256, conserva la configuración existente y reinicia ambos servicios. Para actualizar versiones, renueva las cuatro sumas desde las publicaciones oficiales. Para recargar cambios posteriores sin reiniciar, ejecuta en el servidor:

```bash
sudo promtool check config /etc/prometheus/prometheus.yml && sudo systemctl reload prometheus
```

---

### Solución de Problemas y Visualización de Logs
Si notas comportamientos extraños o fallos en el arranque, utiliza `journalctl` para ver los registros internos de los demonios de Linux:

```bash
# Logs en tiempo real de Prometheus
sudo journalctl -u prometheus -f --no-hostname

# Logs en tiempo real de Node Exporter
sudo journalctl -u node_exporter -f --no-hostname
```

---

## 5. Integración con Grafana

Para completar tu pila de observabilidad, puedes agregar este servidor de Prometheus como origen de datos (Data Source) en Grafana:

1. Ve a **Connections** > **Data Sources** en tu panel de Grafana.
2. Haz clic en **Add data source** y selecciona **Prometheus**.
3. En la sección **Connection**, introduce la URL desde el proceso de Grafana (debe compartir host o disponer del túnel): `http://127.0.0.1:9090`.
4. Haz clic en **Save & test**.
5. **Importar Dashboard Recomendado**: Para visualizar el estado del hardware de este servidor Linux al instante, te sugerimos importar el Dashboard Oficial **Node Exporter Full** utilizando el ID `1860`.

<!-- NAV:BOTTOM -->
---

<div align="center">

[🏠 Catálogo](../README.md#catalogo) · [⬅️ 04 · Gateway API](../documentacion/04-exposicion-gateway-api.md) · [06 · Métricas RED ➡️](../documentacion/06-instrumentacion-red-alertas.md) · [🩺 Diagnóstico](../documentacion/compatibilidad-y-diagnostico.md)

</div>
