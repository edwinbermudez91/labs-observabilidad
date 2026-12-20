#!/usr/bin/env bash
# ==============================================================================
# Script de Instalación Automatizada para Prometheus y Node Exporter en Linux
# ==============================================================================
# Este script realiza la instalación de forma segura siguiendo las mejores
# prácticas de producción (usuarios dedicados sin login, permisos restringidos
# y administración a través de Systemd).
# ==============================================================================

set -euo pipefail

# Colores para la salida
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # Sin Color

log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# Verificar privilegios de root
if [[ "$(uname -s)" != Linux || ! -d /run/systemd/system ]]; then
    log_error "Se necesita Linux con systemd activo."
fi
for tool in curl tar sha256sum install systemctl useradd groupadd getent; do
    command -v "$tool" >/dev/null || log_error "Falta la herramienta $tool"
done

if [ "$EUID" -ne 0 ]; then
    log_error "Este script debe ejecutarse como root (use sudo)."
fi

# Variables de Versión
PROM_VERSION="2.52.0"
NODE_EXP_VERSION="1.8.1"

# Directorios de Trabajo
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# El binario verificado de promtool debe poder ejecutarse aunque /tmp use noexec.
mkdir -p /usr/local/bin
DOWNLOAD_DIR="$(mktemp -d /usr/local/bin/.prometheus-install.XXXXXX)"
trap 'rm -rf "$DOWNLOAD_DIR"' EXIT
PROM_CONFIG_DIR="/etc/prometheus"
PROM_DATA_DIR="/var/lib/prometheus"

# Ir al directorio temporal de descargas
cd "$DOWNLOAD_DIR"

# Detectar Arquitectura
ARCH=$(uname -m)
case "$ARCH" in
    x86_64) ARCH_SUFFIX="amd64" ;;
    aarch64|arm64) ARCH_SUFFIX="arm64" ;;
    *) log_error "Arquitectura no soportada: $ARCH. Solo se soporta x86_64 y arm64." ;;
esac

log_info "Detectada arquitectura: $ARCH ($ARCH_SUFFIX)"
log_info "Iniciando instalación de Prometheus v${PROM_VERSION} y Node Exporter v${NODE_EXP_VERSION}..."

# ------------------------------------------------------------------------------
# 1. Verificar descargas y preparar cuentas de servicio
# ------------------------------------------------------------------------------
log_info "Descargando Prometheus v${PROM_VERSION}..."
PROM_TAR="prometheus-${PROM_VERSION}.linux-${ARCH_SUFFIX}.tar.gz"
PROM_URL="https://github.com/prometheus/prometheus/releases/download/v${PROM_VERSION}/${PROM_TAR}"

# Verificar ambas descargas antes de extraer o reemplazar binarios.
NODE_EXP_TAR="node_exporter-${NODE_EXP_VERSION}.linux-${ARCH_SUFFIX}.tar.gz"
NODE_EXP_URL="https://github.com/prometheus/node_exporter/releases/download/v${NODE_EXP_VERSION}/${NODE_EXP_TAR}"
case "$ARCH_SUFFIX" in
    amd64)
        prom_sha=7f31c5d6474bbff3e514e627e0b7a7fbbd4e5cea3f315fd0b76cad50be4c1ba3
        node_sha=fbadb376afa7c883f87f70795700a8a200f7fd45412532cc1938a24d41078011 ;;
    arm64)
        prom_sha=b503c0f552e381d7d3f84dfd275166bf07c74f99c428ffed69447d4ab3259901
        node_sha=3b5c4765e429d73d0ec83fcd14af39087025e1f7073422fa24be8f4fa3d3bb96 ;;
esac
curl --proto "=https" -fsSL --retry 3 -O "$PROM_URL"
curl --proto "=https" -fsSL --retry 3 -O "$NODE_EXP_URL"
printf '%s  %s\n' "$prom_sha" "$PROM_TAR" "$node_sha" "$NODE_EXP_TAR" | sha256sum --check --strict

log_info "Creando usuarios y grupos del sistema..."

if ! id "prometheus" &>/dev/null; then
    getent group prometheus >/dev/null || groupadd --system prometheus
    useradd -M -s /sbin/nologin --system -g prometheus prometheus
    log_success "Grupo y usuario 'prometheus' creados."
else
    log_info "El usuario 'prometheus' ya existe."
fi

if ! id "node_exporter" &>/dev/null; then
    getent group node_exporter >/dev/null || groupadd --system node_exporter
    useradd -M -s /sbin/nologin --system -g node_exporter node_exporter
    log_success "Grupo y usuario 'node_exporter' creados."
else
    log_info "El usuario 'node_exporter' ya existe."
fi

# ------------------------------------------------------------------------------
# 2. Instalar Prometheus
# ------------------------------------------------------------------------------
log_info "Extrayendo archivos de Prometheus..."
tar -xzf "$PROM_TAR"
PROM_DIR="prometheus-${PROM_VERSION}.linux-${ARCH_SUFFIX}"

log_info "Comprobando la configuración antes de reemplazar los binarios..."
if [[ -f "$PROM_CONFIG_DIR/prometheus.yml" ]]; then
    "$PROM_DIR/promtool" check config "$PROM_CONFIG_DIR/prometheus.yml"
elif [[ -f "$SCRIPT_DIR/prometheus.yml" ]]; then
    "$PROM_DIR/promtool" check config "$SCRIPT_DIR/prometheus.yml"
fi
log_info "Instalando binarios de Prometheus en /usr/local/bin..."
install -o root -g root -m 0755 "$PROM_DIR/prometheus" "$PROM_DIR/promtool" /usr/local/bin/

log_info "Creando estructura de directorios para Prometheus..."
mkdir -p "$PROM_CONFIG_DIR"
mkdir -p "$PROM_DATA_DIR"

log_info "Copiando consolas y bibliotecas web a $PROM_CONFIG_DIR..."
cp -R "$PROM_DIR/consoles" "$PROM_CONFIG_DIR"
cp -R "$PROM_DIR/console_libraries" "$PROM_CONFIG_DIR"

# ------------------------------------------------------------------------------
# 3. Crear archivo de configuración básico si no existe
# ------------------------------------------------------------------------------
if [ ! -f "$PROM_CONFIG_DIR/prometheus.yml" ]; then
    if [ -f "$SCRIPT_DIR/prometheus.yml" ]; then
        log_info "Copiando configuración del repositorio ($SCRIPT_DIR/prometheus.yml) a $PROM_CONFIG_DIR/prometheus.yml..."
        cp "$SCRIPT_DIR/prometheus.yml" "$PROM_CONFIG_DIR/prometheus.yml"
    else
        log_info "Creando archivo de configuración inicial en $PROM_CONFIG_DIR/prometheus.yml..."
        cat <<EOF > "$PROM_CONFIG_DIR/prometheus.yml"
# Configuración global de Prometheus
global:
  scrape_interval: 15s     # Intervalo por defecto para raspar métricas
  evaluation_interval: 15s # Intervalo para evaluar reglas de alerta y registro

# Configuraciones de scraping (recolección)
scrape_configs:
  # Monitorearse a sí mismo
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  # Monitorear el servidor Linux local (Node Exporter)
  - job_name: 'node_exporter'
    static_configs:
      - targets: ['localhost:9100']
EOF
    fi
else
    log_warning "El archivo $PROM_CONFIG_DIR/prometheus.yml ya existe. Omitiendo creación para no sobrescribir."
fi

log_info "Validando sintaxis de $PROM_CONFIG_DIR/prometheus.yml con promtool..."
/usr/local/bin/promtool check config "$PROM_CONFIG_DIR/prometheus.yml" || log_error "Configuración inválida en prometheus.yml"

# Ajustar permisos de directorios
log_info "Ajustando permisos y propietarios de directorios..."
chown -R root:prometheus "$PROM_CONFIG_DIR"
chmod 640 "$PROM_CONFIG_DIR/prometheus.yml"
chown -R prometheus:prometheus "$PROM_DATA_DIR"
chmod 750 "$PROM_CONFIG_DIR"
chmod 750 "$PROM_DATA_DIR"

# ------------------------------------------------------------------------------
# 4. Descargar e instalar Node Exporter
# ------------------------------------------------------------------------------
log_info "Extrayendo archivos de Node Exporter..."
tar -xzf "$NODE_EXP_TAR"
NODE_EXP_DIR="node_exporter-${NODE_EXP_VERSION}.linux-${ARCH_SUFFIX}"

log_info "Instalando binario de Node Exporter en /usr/local/bin..."
install -o root -g root -m 0755 "$NODE_EXP_DIR/node_exporter" /usr/local/bin/

# ------------------------------------------------------------------------------
# 5. Crear Servicios en Systemd
# ------------------------------------------------------------------------------
log_info "Creando servicio systemd para Prometheus..."
cat <<EOF > /etc/systemd/system/prometheus.service
[Unit]
Description=Prometheus Time Series Database
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \\
  --config.file=${PROM_CONFIG_DIR}/prometheus.yml \\
  --storage.tsdb.path=${PROM_DATA_DIR}/ \\
  --web.console.templates=${PROM_CONFIG_DIR}/consoles \\
  --web.console.libraries=${PROM_CONFIG_DIR}/console_libraries \\
  --web.listen-address=127.0.0.1:9090
ExecReload=/bin/kill -HUP \$MAINPID

Restart=always
RestartSec=5s

# Restricciones de Seguridad del Proceso
ProtectHome=true
ProtectSystem=full
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
EOF

log_info "Creando servicio systemd para Node Exporter..."
cat <<EOF > /etc/systemd/system/node_exporter.service
[Unit]
Description=Prometheus Node Exporter
Wants=network-online.target
After=network-online.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter --web.listen-address=127.0.0.1:9100

Restart=always
RestartSec=5s

# Restricciones de Seguridad del Proceso
ProtectHome=true
ProtectSystem=full
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
EOF

# Recargar systemd
log_info "Recargando Systemd Daemon..."
systemctl daemon-reload

# Habilitar e iniciar servicios
log_info "Habilitando e iniciando servicios..."
systemctl enable prometheus.service node_exporter.service
systemctl restart node_exporter.service prometheus.service

# ------------------------------------------------------------------------------
# 6. Verificación de Estado
# ------------------------------------------------------------------------------
# El estado active puede ser transitorio mientras se inicializa la TSDB.
for intento in {1..30}; do
    if curl -fsS -o /dev/null --max-time 2 http://127.0.0.1:9090/-/ready 2>/dev/null &&
       curl -fsS -o /dev/null --max-time 2 http://127.0.0.1:9100/metrics 2>/dev/null; then
        break
    fi
    if [[ "$intento" == 30 ]]; then
        log_error "Servicios sin respuesta. Consulte journalctl -u prometheus -u node_exporter"
    fi
    sleep 1
done
systemctl is-active --quiet prometheus.service
systemctl is-active --quiet node_exporter.service
log_success "Prometheus y Node Exporter están disponibles en 127.0.0.1."

echo -e "\nAccesos Rápidos:"
echo -e "  - ${GREEN}Prometheus Web UI:${NC} http://127.0.0.1:9090"
echo -e "  - ${GREEN}Métricas de Node Exporter:${NC} http://127.0.0.1:9100/metrics"
echo -e "\nComandos útiles:"
echo -e "  - Ver logs de Prometheus:    ${YELLOW}journalctl -u prometheus -f${NC}"
echo -e "  - Ver logs de Node Exporter: ${YELLOW}journalctl -u node_exporter -f${NC}"
echo -e "  - Recargar configuración:    ${YELLOW}systemctl reload prometheus${NC}"
echo -e "----------------------------------------------------------------------\n"
