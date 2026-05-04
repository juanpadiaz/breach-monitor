#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR v1.0.0 - INSTALADOR PARTE 1
# Sistema de Monitoreo de Filtraciones de Credenciales
# Ubuntu 24.04+ LTS
# ═══════════════════════════════════════════════════════════════════════════════
# Este script instala:
#   - Dependencias del sistema
#   - Crea usuario del sistema
#   - Crea estructura de directorios
#   - Genera configuración inicial
#   - Configura base de datos SQLite
# ═══════════════════════════════════════════════════════════════════════════════

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# Variables
VERSION="1.0.0"
APP_NAME="breach-monitor"
APP_USER="breach-monitor"
APP_GROUP="breach-monitor"

# Directorios
DIR_OPT="/opt/${APP_NAME}"
DIR_ETC="/etc/${APP_NAME}"
DIR_VAR="/var/lib/${APP_NAME}"
DIR_LOG="/var/log/${APP_NAME}"

# ═══════════════════════════════════════════════════════════════════════════════
# FUNCIONES
# ═══════════════════════════════════════════════════════════════════════════════

print_banner() {
    echo -e "${CYAN}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════╗"
    echo "║                                                                               ║"
    echo "║   ██████╗ ██████╗ ███████╗ █████╗  ██████╗██╗  ██╗                           ║"
    echo "║   ██╔══██╗██╔══██╗██╔════╝██╔══██╗██╔════╝██║  ██║                           ║"
    echo "║   ██████╔╝██████╔╝█████╗  ███████║██║     ███████║                           ║"
    echo "║   ██╔══██╗██╔══██╗██╔══╝  ██╔══██║██║     ██╔══██║                           ║"
    echo "║   ██████╔╝██║  ██║███████╗██║  ██║╚██████╗██║  ██║                           ║"
    echo "║   ╚═════╝ ╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝ ╚═════╝╚═╝  ╚═╝                           ║"
    echo "║                                                                               ║"
    echo "║   ███╗   ███╗ ██████╗ ███╗   ██╗██╗████████╗ ██████╗ ██████╗                 ║"
    echo "║   ████╗ ████║██╔═══██╗████╗  ██║██║╚══██╔══╝██╔═══██╗██╔══██╗                ║"
    echo "║   ██╔████╔██║██║   ██║██╔██╗ ██║██║   ██║   ██║   ██║██████╔╝                ║"
    echo "║   ██║╚██╔╝██║██║   ██║██║╚██╗██║██║   ██║   ██║   ██║██╔══██╗                ║"
    echo "║   ██║ ╚═╝ ██║╚██████╔╝██║ ╚████║██║   ██║   ╚██████╔╝██║  ██║                ║"
    echo "║   ╚═╝     ╚═╝ ╚═════╝ ╚═╝  ╚═══╝╚═╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝                ║"
    echo "║                                                                               ║"
    echo "║                   INSTALADOR PARTE 1 - v${VERSION}                              ║"
    echo "║               Sistema de Monitoreo de Filtraciones                            ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_step() {
    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}▶ $1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "Este script debe ejecutarse como root"
        echo "Uso: sudo bash $0"
        exit 1
    fi
}

check_os() {
    log_step "Verificando sistema operativo"
    
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        OS=$NAME
        VER=$VERSION_ID
        
        log_info "Sistema detectado: $OS $VER"
        
        if [[ "$ID" != "ubuntu" ]]; then
            log_warn "Este script está optimizado para Ubuntu"
            read -p "¿Desea continuar de todas formas? [s/N]: " cont
            if [[ ! "$cont" =~ ^[Ss]$ ]]; then
                exit 1
            fi
        fi
    else
        log_error "No se puede detectar el sistema operativo"
        exit 1
    fi
}

install_dependencies() {
    log_step "Instalando dependencias del sistema"
    
    log_info "Actualizando repositorios..."
    apt-get update -qq
    
    log_info "Instalando paquetes necesarios..."
    apt-get install -y \
        python3 \
        python3-pip \
        python3-venv \
        python3-dev \
        build-essential \
        libffi-dev \
        libssl-dev \
        curl \
        wget \
        git \
        jq \
        sqlite3 \
        cron \
        logrotate
    
    log_info "✓ Dependencias instaladas correctamente"
}

create_user() {
    log_step "Configurando usuario del sistema"
    
    if id "$APP_USER" &>/dev/null; then
        log_info "Usuario $APP_USER ya existe"
    else
        log_info "Creando usuario $APP_USER..."
        useradd -r -s /bin/false -d "$DIR_VAR" -c "Breach Monitor Service" "$APP_USER"
        log_info "✓ Usuario $APP_USER creado"
    fi
}

create_directories() {
    log_step "Creando estructura de directorios"
    
    # /opt/breach-monitor
    log_info "Creando $DIR_OPT..."
    mkdir -p "$DIR_OPT"/{lib,modules,venv}
    
    # /etc/breach-monitor
    log_info "Creando $DIR_ETC..."
    mkdir -p "$DIR_ETC"
    
    # /var/lib/breach-monitor
    log_info "Creando $DIR_VAR..."
    mkdir -p "$DIR_VAR"/{scripts,data,templates}
    
    # /var/log/breach-monitor
    log_info "Creando $DIR_LOG..."
    mkdir -p "$DIR_LOG"/{scans,alerts,api}
    
    log_info "✓ Directorios creados"
}

install_application_files() {
    log_step "Instalando archivos de la aplicación"
    
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    
    # Copiar archivos de lib
    if [[ -d "$SCRIPT_DIR/opt/breach-monitor/lib" ]]; then
        log_info "Copiando módulos lib..."
        cp -r "$SCRIPT_DIR/opt/breach-monitor/lib/"* "$DIR_OPT/lib/"
    fi
    
    # Copiar archivos de modules
    if [[ -d "$SCRIPT_DIR/opt/breach-monitor/modules" ]]; then
        log_info "Copiando módulos..."
        cp -r "$SCRIPT_DIR/opt/breach-monitor/modules/"* "$DIR_OPT/modules/"
    fi
    
    # Copiar scripts
    if [[ -d "$SCRIPT_DIR/var/lib/breach-monitor/scripts" ]]; then
        log_info "Copiando scripts..."
        cp -r "$SCRIPT_DIR/var/lib/breach-monitor/scripts/"* "$DIR_VAR/scripts/"
    fi
    
    # Copiar configuración
    if [[ -f "$SCRIPT_DIR/etc/breach-monitor/config.ini" ]]; then
        log_info "Copiando configuración base..."
        cp "$SCRIPT_DIR/etc/breach-monitor/config.ini" "$DIR_ETC/config.ini.example"
    fi
    
    log_info "✓ Archivos de aplicación instalados"
}

configure_interactive() {
    log_step "Configuración interactiva"
    
    echo -e "\n${CYAN}Vamos a configurar Breach Monitor.${NC}"
    echo -e "Presione Enter para usar los valores por defecto.\n"
    
    # ─────────────────────────────────────────────────────────────────────────────
    # API KEYS
    # ─────────────────────────────────────────────────────────────────────────────
    echo -e "\n${YELLOW}═══ CONFIGURACIÓN DE FUENTES DE DATOS ═══${NC}\n"
    
    # HIBP
    echo -e "${CYAN}Have I Been Pwned (HIBP)${NC}"
    echo "  La fuente principal de datos de filtraciones."
    echo "  Obtener API Key: https://haveibeenpwned.com/API/Key"
    echo "  Costo: \$3.50 USD/mes"
    read -p "  API Key de HIBP [dejar vacío para omitir]: " HIBP_API_KEY
    
    # LeakCheck
    echo -e "\n${CYAN}LeakCheck (Opcional)${NC}"
    echo "  Fuente adicional de filtraciones."
    echo "  Obtener en: https://leakcheck.io/"
    read -p "  API Key de LeakCheck [dejar vacío para omitir]: " LEAKCHECK_API_KEY
    
    # IntelX
    echo -e "\n${CYAN}Intelligence X (Opcional)${NC}"
    echo "  Fuente de inteligencia avanzada."
    echo "  Obtener en: https://intelx.io/"
    read -p "  API Key de IntelX [dejar vacío para omitir]: " INTELX_API_KEY
    
    # DeHashed
    echo -e "\n${CYAN}DeHashed (Opcional)${NC}"
    echo "  Base de datos de credenciales filtradas."
    echo "  Obtener en: https://dehashed.com/"
    read -p "  API Key de DeHashed [dejar vacío para omitir]: " DEHASHED_API_KEY
    if [[ -n "$DEHASHED_API_KEY" ]]; then
        read -p "  Email de cuenta DeHashed: " DEHASHED_EMAIL
    fi
    
    # ─────────────────────────────────────────────────────────────────────────────
    # SCHEDULER
    # ─────────────────────────────────────────────────────────────────────────────
    echo -e "\n${YELLOW}═══ CONFIGURACIÓN DE ESCANEOS ═══${NC}\n"
    
    read -p "Hora del escaneo diario (formato HH:MM) [06:00]: " SCAN_TIME
    SCAN_TIME=${SCAN_TIME:-06:00}
    
    echo -e "\nCron adicional (opcional):"
    echo "  Formato: minuto hora día mes día_semana"
    echo "  Ejemplo: 0 */6 * * * (cada 6 horas)"
    read -p "  Cron adicional [dejar vacío para omitir]: " ADDITIONAL_CRON
    
    # ─────────────────────────────────────────────────────────────────────────────
    # EMAIL
    # ─────────────────────────────────────────────────────────────────────────────
    echo -e "\n${YELLOW}═══ CONFIGURACIÓN DE NOTIFICACIONES ═══${NC}\n"
    
    read -p "¿Habilitar notificaciones por email? [S/n]: " ENABLE_EMAIL
    ENABLE_EMAIL=${ENABLE_EMAIL:-S}
    
    if [[ "$ENABLE_EMAIL" =~ ^[Ss]$ ]]; then
        read -p "Servidor SMTP [smtp.gmail.com]: " SMTP_SERVER
        SMTP_SERVER=${SMTP_SERVER:-smtp.gmail.com}
        
        read -p "Puerto SMTP [587]: " SMTP_PORT
        SMTP_PORT=${SMTP_PORT:-587}
        
        read -p "Usuario SMTP (email): " SMTP_USER
        read -s -p "Contraseña SMTP: " SMTP_PASS
        echo ""
        
        read -p "Email remitente [breach-monitor@localhost]: " SENDER_EMAIL
        SENDER_EMAIL=${SENDER_EMAIL:-breach-monitor@localhost}
        
        read -p "Destinatarios (separados por coma): " RECIPIENTS
    fi
    
    # ─────────────────────────────────────────────────────────────────────────────
    # API
    # ─────────────────────────────────────────────────────────────────────────────
    echo -e "\n${YELLOW}═══ CONFIGURACIÓN DE API REST ═══${NC}\n"
    
    read -p "Puerto de la API [8080]: " API_PORT
    API_PORT=${API_PORT:-8080}
    
    echo "API Key para proteger la API (dejar vacío para acceso sin autenticación)"
    read -p "API Key: " API_KEY
    
    # ─────────────────────────────────────────────────────────────────────────────
    # ACTIVOS INICIALES
    # ─────────────────────────────────────────────────────────────────────────────
    echo -e "\n${YELLOW}═══ ACTIVOS A MONITOREAR ═══${NC}\n"
    
    echo "Ingrese los dominios a monitorear (separados por coma)"
    echo "Ejemplo: empresa.com, empresa.mx"
    read -p "Dominios: " DOMAINS
    
    echo -e "\nIngrese emails específicos a monitorear (separados por coma)"
    echo "Ejemplo: admin@empresa.com, ceo@empresa.com"
    read -p "Emails: " EMAILS
}

generate_config() {
    log_step "Generando archivo de configuración"
    
    # Generar config.ini
    cat > "$DIR_ETC/config.ini" << EOF
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR v${VERSION} - CONFIGURACIÓN
# Generado: $(date '+%Y-%m-%d %H:%M:%S')
# ═══════════════════════════════════════════════════════════════════════════════

[database]
type = sqlite
sqlite_path = ${DIR_VAR}/data/breach_monitor.db

[sources]
# Have I Been Pwned
hibp_enabled = $([ -n "$HIBP_API_KEY" ] && echo "true" || echo "false")
hibp_api_key = ${HIBP_API_KEY:-}
hibp_api_url = https://haveibeenpwned.com/api/v3
hibp_rate_limit_delay = 6.5

# LeakCheck
leakcheck_enabled = $([ -n "$LEAKCHECK_API_KEY" ] && echo "true" || echo "false")
leakcheck_api_key = ${LEAKCHECK_API_KEY:-}
leakcheck_api_url = https://leakcheck.io/api/v2

# Intelligence X
intelx_enabled = $([ -n "$INTELX_API_KEY" ] && echo "true" || echo "false")
intelx_api_key = ${INTELX_API_KEY:-}
intelx_api_url = https://2.intelx.io

# DeHashed
dehashed_enabled = $([ -n "$DEHASHED_API_KEY" ] && echo "true" || echo "false")
dehashed_api_key = ${DEHASHED_API_KEY:-}
dehashed_email = ${DEHASHED_EMAIL:-}
dehashed_api_url = https://api.dehashed.com

[scheduler]
enabled = true
daily_scan_time = ${SCAN_TIME}
additional_cron = ${ADDITIONAL_CRON:-}
quick_scan_enabled = false
quick_scan_hours = 4
max_retries = 3
retry_delay_minutes = 15

[email]
enabled = $([ "$ENABLE_EMAIL" =~ ^[Ss]$ ] && echo "true" || echo "false")
smtp_server = ${SMTP_SERVER:-smtp.gmail.com}
smtp_port = ${SMTP_PORT:-587}
smtp_use_tls = true
smtp_use_ssl = false
smtp_username = ${SMTP_USER:-}
smtp_password = ${SMTP_PASS:-}
sender_email = ${SENDER_EMAIL:-breach-monitor@localhost}
sender_name = Breach Monitor
recipients = ${RECIPIENTS:-}
critical_recipients = 

[alerts]
immediate_critical = true
daily_summary = true
daily_summary_time = 08:00
min_severity = medium
auto_severity = true

[api]
enabled = true
host = 0.0.0.0
port = ${API_PORT}
api_key = ${API_KEY:-}
cors_origins = *
rate_limit = 100
docs_enabled = true

[logging]
level = INFO
log_dir = ${DIR_LOG}
max_size_mb = 50
backup_count = 10
separate_logs = true

[security]
system_user = ${APP_USER}
encrypt_sensitive_data = false
data_retention_days = 365
anonymize_logs = true

[monitored_assets]
domains = ${DOMAINS:-}
emails = ${EMAILS:-}
default_tags = production

[advanced]
http_timeout = 30
api_retries = 3
default_rate_limit_delay = 1.0
debug = false
workers = 4
EOF
    
    log_info "✓ Configuración generada en $DIR_ETC/config.ini"
}

set_permissions() {
    log_step "Configurando permisos"
    
    # Propietario
    chown -R "$APP_USER:$APP_GROUP" "$DIR_OPT"
    chown -R "$APP_USER:$APP_GROUP" "$DIR_VAR"
    chown -R "$APP_USER:$APP_GROUP" "$DIR_LOG"
    chown -R root:"$APP_GROUP" "$DIR_ETC"
    
    # Permisos de directorios
    chmod 755 "$DIR_OPT"
    chmod 755 "$DIR_VAR"
    chmod 755 "$DIR_LOG"
    chmod 750 "$DIR_ETC"
    
    # Permisos de archivos de configuración
    chmod 640 "$DIR_ETC/config.ini"
    
    # Permisos de scripts
    find "$DIR_VAR/scripts" -type f -name "*.py" -exec chmod 755 {} \;
    find "$DIR_OPT" -type f -name "*.py" -exec chmod 644 {} \;
    
    log_info "✓ Permisos configurados"
}

configure_logrotate() {
    log_step "Configurando rotación de logs"
    
    cat > /etc/logrotate.d/breach-monitor << EOF
${DIR_LOG}/*.log {
    daily
    missingok
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 ${APP_USER} ${APP_GROUP}
    sharedscripts
    postrotate
        systemctl reload breach-monitor > /dev/null 2>&1 || true
    endscript
}

${DIR_LOG}/*/*.log {
    daily
    missingok
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 ${APP_USER} ${APP_GROUP}
}
EOF
    
    log_info "✓ Logrotate configurado"
}

print_summary() {
    echo -e "\n${GREEN}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════╗"
    echo "║                                                                               ║"
    echo "║              ✅ INSTALACIÓN PARTE 1 COMPLETADA                               ║"
    echo "║                                                                               ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo -e "${CYAN}Resumen de la instalación:${NC}"
    echo "  • Directorios creados:"
    echo "    - Aplicación:    $DIR_OPT"
    echo "    - Configuración: $DIR_ETC"
    echo "    - Datos:         $DIR_VAR"
    echo "    - Logs:          $DIR_LOG"
    echo ""
    echo "  • Usuario del sistema: $APP_USER"
    echo "  • Configuración: $DIR_ETC/config.ini"
    echo ""
    
    echo -e "${YELLOW}═══ SIGUIENTE PASO ═══${NC}"
    echo ""
    echo "  Ejecute el instalador Parte 2 para completar la instalación:"
    echo ""
    echo -e "    ${GREEN}sudo bash breach_monitor_installer_part2.sh${NC}"
    echo ""
    echo "  La Parte 2 instalará:"
    echo "    - Entorno virtual Python"
    echo "    - Dependencias Python"
    echo "    - Comandos administrativos"
    echo "    - Servicios systemd"
    echo "    - Configuración de cron"
    echo ""
}

# ═══════════════════════════════════════════════════════════════════════════════
# MAIN
# ═══════════════════════════════════════════════════════════════════════════════

main() {
    print_banner
    check_root
    check_os
    install_dependencies
    create_user
    create_directories
    install_application_files
    configure_interactive
    generate_config
    set_permissions
    configure_logrotate
    print_summary
}

main "$@"
