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
if [ "$EUID" -ne 0 ]; then
    log_error "Este script debe ejecutarse como root (use sudo)."
fi

# Variables de Versión
PROM_VERSION="2.52.0"
NODE_EXP_VERSION="1.8.1"

# Directorios de Trabajo
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOWNLOAD_DIR="$(mktemp -d /tmp/prometheus-install.XXXXXX)"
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
# 1. Crear usuarios y grupos de sistema (sin shell de login y con home falso)
# ------------------------------------------------------------------------------
log_info "Creando usuarios y grupos del sistema..."

if ! id "prometheus" &>/dev/null; then
    groupadd --system prometheus
    useradd -s /sbin/nologin --system -g prometheus prometheus
    log_success "Grupo y usuario 'prometheus' creados."
else
    log_info "El usuario 'prometheus' ya existe."
fi

if ! id "node_exporter" &>/dev/null; then
    groupadd --system node_exporter
    useradd -s /sbin/nologin --system -g node_exporter node_exporter
    log_success "Grupo y usuario 'node_exporter' creados."
else
    log_info "El usuario 'node_exporter' ya existe."
fi

# ------------------------------------------------------------------------------
# 2. Descargar e instalar Prometheus
# ------------------------------------------------------------------------------
log_info "Descargando Prometheus v${PROM_VERSION}..."
PROM_TAR="prometheus-${PROM_VERSION}.linux-${ARCH_SUFFIX}.tar.gz"
PROM_URL="https://github.com/prometheus/prometheus/releases/download/v${PROM_VERSION}/${PROM_TAR}"

if [ ! -f "$PROM_TAR" ]; then
    curl -sSL -O "$PROM_URL" || log_error "Error al descargar Prometheus desde $PROM_URL"
fi

log_info "Extrayendo archivos de Prometheus..."
tar -xzf "$PROM_TAR"
PROM_DIR="prometheus-${PROM_VERSION}.linux-${ARCH_SUFFIX}"

log_info "Instalando binarios de Prometheus en /usr/local/bin..."
cp "$PROM_DIR/prometheus" /usr/local/bin/
cp "$PROM_DIR/promtool" /usr/local/bin/
chown prometheus:prometheus /usr/local/bin/prometheus
chown prometheus:prometheus /usr/local/bin/promtool

log_info "Creando estructura de directorios para Prometheus..."
mkdir -p "$PROM_CONFIG_DIR"
mkdir -p "$PROM_DATA_DIR"

log_info "Copiando consolas y bibliotecas web a $PROM_CONFIG_DIR..."
cp -r "$PROM_DIR/consoles" "$PROM_CONFIG_DIR"
cp -r "$PROM_DIR/console_libraries" "$PROM_CONFIG_DIR"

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
chown -R prometheus:prometheus "$PROM_CONFIG_DIR"
chown -R prometheus:prometheus "$PROM_DATA_DIR"
chmod 755 "$PROM_CONFIG_DIR"
chmod 750 "$PROM_DATA_DIR"

# ------------------------------------------------------------------------------
# 4. Descargar e instalar Node Exporter
# ------------------------------------------------------------------------------
log_info "Descargando Node Exporter v${NODE_EXP_VERSION}..."
NODE_EXP_TAR="node_exporter-${NODE_EXP_VERSION}.linux-${ARCH_SUFFIX}.tar.gz"
NODE_EXP_URL="https://github.com/prometheus/node_exporter/releases/download/v${NODE_EXP_VERSION}/${NODE_EXP_TAR}"

if [ ! -f "$NODE_EXP_TAR" ]; then
    curl -sSL -O "$NODE_EXP_URL" || log_error "Error al descargar Node Exporter desde $NODE_EXP_URL"
fi

log_info "Extrayendo archivos de Node Exporter..."
tar -xzf "$NODE_EXP_TAR"
NODE_EXP_DIR="node_exporter-${NODE_EXP_VERSION}.linux-${ARCH_SUFFIX}"

log_info "Instalando binario de Node Exporter en /usr/local/bin..."
cp "$NODE_EXP_DIR/node_exporter" /usr/local/bin/
chown node_exporter:node_exporter /usr/local/bin/node_exporter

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
  --web.listen-address=0.0.0.0:9090 \\
  --web.enable-lifecycle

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
ExecStart=/usr/local/bin/node_exporter --web.listen-address=0.0.0.0:9100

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
systemctl enable --now prometheus.service
systemctl enable --now node_exporter.service

# ------------------------------------------------------------------------------
# 6. Verificación de Estado
# ------------------------------------------------------------------------------
echo -e "\n----------------------------------------------------------------------"
log_success "¡Instalación completada con éxito!"
echo -e "----------------------------------------------------------------------"

if systemctl is-active --quiet prometheus; then
    log_success "Prometheus está CORRIENDO correctamente."
else
    log_error "Prometheus falló al iniciar. Revise logs con: journalctl -u prometheus"
fi

if systemctl is-active --quiet node_exporter; then
    log_success "Node Exporter está CORRIENDO correctamente."
else
    log_error "Node Exporter falló al iniciar. Revise logs con: journalctl -u node_exporter"
fi

echo -e "\nAccesos Rápidos:"
echo -e "  - ${GREEN}Prometheus Web UI:${NC} http://<TU-IP-SERVIDOR>:9090"
echo -e "  - ${GREEN}Métricas de Node Exporter:${NC} http://<TU-IP-SERVIDOR>:9100/metrics"
echo -e "\nComandos útiles:"
echo -e "  - Ver logs de Prometheus:    ${YELLOW}journalctl -u prometheus -f${NC}"
echo -e "  - Ver logs de Node Exporter: ${YELLOW}journalctl -u node_exporter -f${NC}"
echo -e "  - Recargar configuración:    ${YELLOW}curl -X POST http://localhost:9090/-/reload${NC}"
echo -e "----------------------------------------------------------------------\n"
