#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR v1.0.0 - INSTALADOR PARTE 2
# Sistema de Monitoreo de Filtraciones de Credenciales
# Ubuntu 24.04+ LTS
# ═══════════════════════════════════════════════════════════════════════════════
# Este script instala:
#   - Entorno virtual Python
#   - Dependencias Python
#   - Comandos administrativos (breach-monitor-admin, breach-monitor-status)
#   - Servicios systemd
#   - Configuración de cron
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
    echo "║                   INSTALADOR PARTE 2 - v${VERSION}                              ║"
    echo "║                  Python, Comandos y Servicios                                 ║"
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

check_part1() {
    log_step "Verificando instalación Parte 1"
    
    if [[ ! -d "$DIR_OPT" ]]; then
        log_error "No se encontró $DIR_OPT"
        log_error "Debe ejecutar primero breach_monitor_installer_part1.sh"
        exit 1
    fi
    
    if [[ ! -f "$DIR_ETC/config.ini" ]]; then
        log_error "No se encontró $DIR_ETC/config.ini"
        log_error "Debe ejecutar primero breach_monitor_installer_part1.sh"
        exit 1
    fi
    
    if ! id "$APP_USER" &>/dev/null; then
        log_error "Usuario $APP_USER no existe"
        log_error "Debe ejecutar primero breach_monitor_installer_part1.sh"
        exit 1
    fi
    
    log_info "✓ Instalación Parte 1 verificada"
}

create_virtualenv() {
    log_step "Creando entorno virtual Python"
    
    if [[ -d "$DIR_OPT/venv" ]]; then
        log_warn "Entorno virtual existente, recreando..."
        rm -rf "$DIR_OPT/venv"
    fi
    
    python3 -m venv "$DIR_OPT/venv"
    
    # Actualizar pip
    "$DIR_OPT/venv/bin/pip" install --upgrade pip wheel setuptools
    
    log_info "✓ Entorno virtual creado en $DIR_OPT/venv"
}

create_requirements() {
    log_step "Generando requirements.txt"
    
    cat > "$DIR_OPT/requirements.txt" << 'EOF'
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR - DEPENDENCIAS PYTHON
# ═══════════════════════════════════════════════════════════════════════════════

# Framework web
fastapi>=0.100.0
uvicorn[standard]>=0.22.0
python-multipart>=0.0.6

# Base de datos
SQLAlchemy>=2.0.0
alembic>=1.11.0

# HTTP Client
requests>=2.31.0
httpx>=0.24.0

# Scheduler
APScheduler>=3.10.0

# Validación
pydantic>=2.0.0
pydantic-settings>=2.0.0
email-validator>=2.0.0

# Utilidades
python-dotenv>=1.0.0
PyYAML>=6.0

# Logging
structlog>=23.1.0

# Seguridad
cryptography>=41.0.0
passlib>=1.7.4
python-jose>=3.3.0

# CLI
click>=8.1.0
rich>=13.0.0
tabulate>=0.9.0
EOF
    
    log_info "✓ requirements.txt generado"
}

install_python_deps() {
    log_step "Instalando dependencias Python"
    
    log_info "Instalando paquetes desde requirements.txt..."
    "$DIR_OPT/venv/bin/pip" install -r "$DIR_OPT/requirements.txt"
    
    log_info "✓ Dependencias Python instaladas"
}

create_admin_command() {
    log_step "Creando comando breach-monitor-admin"
    
    cat > /usr/local/bin/breach-monitor-admin << 'EOF'
#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR - Comando de Administración
# ═══════════════════════════════════════════════════════════════════════════════

set -e

APP_NAME="breach-monitor"
DIR_OPT="/opt/${APP_NAME}"
DIR_ETC="/etc/${APP_NAME}"
DIR_VAR="/var/lib/${APP_NAME}"
DIR_LOG="/var/log/${APP_NAME}"
VENV="$DIR_OPT/venv"
PYTHON="$VENV/bin/python"

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

show_help() {
    echo -e "${CYAN}Breach Monitor - Comando de Administración${NC}"
    echo ""
    echo "Uso: breach-monitor-admin <comando> [opciones]"
    echo ""
    echo "Comandos disponibles:"
    echo "  start           Iniciar servicios"
    echo "  stop            Detener servicios"
    echo "  restart         Reiniciar servicios"
    echo "  status          Ver estado de servicios"
    echo "  scan            Ejecutar escaneo manual"
    echo "  scan-email      Escanear un email específico"
    echo "  init-data       Cargar activos iniciales desde config"
    echo "  test-email      Enviar notificación de prueba"
    echo "  logs            Ver logs en tiempo real"
    echo "  config          Mostrar configuración actual"
    echo "  version         Mostrar versión"
    echo ""
    echo "Ejemplos:"
    echo "  breach-monitor-admin start"
    echo "  breach-monitor-admin scan"
    echo "  breach-monitor-admin scan-email admin@empresa.com"
    echo "  breach-monitor-admin logs"
}

cmd_start() {
    echo -e "${GREEN}Iniciando servicios Breach Monitor...${NC}"
    systemctl start breach-monitor
    systemctl start breach-monitor-api
    echo -e "${GREEN}✓ Servicios iniciados${NC}"
    cmd_status
}

cmd_stop() {
    echo -e "${YELLOW}Deteniendo servicios Breach Monitor...${NC}"
    systemctl stop breach-monitor 2>/dev/null || true
    systemctl stop breach-monitor-api 2>/dev/null || true
    echo -e "${GREEN}✓ Servicios detenidos${NC}"
}

cmd_restart() {
    echo -e "${YELLOW}Reiniciando servicios Breach Monitor...${NC}"
    systemctl restart breach-monitor
    systemctl restart breach-monitor-api
    echo -e "${GREEN}✓ Servicios reiniciados${NC}"
    cmd_status
}

cmd_status() {
    echo -e "\n${CYAN}═══ Estado de Servicios ═══${NC}\n"
    
    echo -e "${CYAN}Monitor Principal:${NC}"
    systemctl status breach-monitor --no-pager -l 2>/dev/null || echo "  No iniciado"
    
    echo -e "\n${CYAN}API REST:${NC}"
    systemctl status breach-monitor-api --no-pager -l 2>/dev/null || echo "  No iniciado"
    
    echo -e "\n${CYAN}═══ Estadísticas ═══${NC}\n"
    
    # Ejecutar script de status
    sudo -u breach-monitor $PYTHON -c "
import sys
sys.path.insert(0, '/opt/breach-monitor/lib')
sys.path.insert(0, '/opt/breach-monitor/modules')

from config import get_config
from database import get_db_manager, get_db_session, MonitoredAsset, BreachRecord, BreachSeverity
from datetime import datetime, timedelta

try:
    db = get_db_manager()
    db.init_db()
    session = get_db_session()
    
    total_assets = session.query(MonitoredAsset).filter_by(is_active=True).count()
    total_breaches = session.query(BreachRecord).count()
    critical = session.query(BreachRecord).filter_by(severity=BreachSeverity.CRITICAL).count()
    
    yesterday = datetime.utcnow() - timedelta(days=1)
    new_24h = session.query(BreachRecord).filter(BreachRecord.first_seen_at >= yesterday).count()
    
    print(f'  Activos monitoreados: {total_assets}')
    print(f'  Total filtraciones:   {total_breaches}')
    print(f'  Críticas:             {critical}')
    print(f'  Nuevas (24h):         {new_24h}')
    
    session.close()
except Exception as e:
    print(f'  Error obteniendo estadísticas: {e}')
"
}

cmd_scan() {
    echo -e "${CYAN}Ejecutando escaneo manual...${NC}"
    sudo -u breach-monitor $PYTHON "$DIR_VAR/scripts/breach_monitor.py" --single-scan
}

cmd_scan_email() {
    if [[ -z "$1" ]]; then
        echo -e "${RED}Error: Debe proporcionar un email${NC}"
        echo "Uso: breach-monitor-admin scan-email <email>"
        exit 1
    fi
    
    echo -e "${CYAN}Escaneando email: $1${NC}"
    sudo -u breach-monitor $PYTHON -c "
import sys
sys.path.insert(0, '/opt/breach-monitor/lib')
sys.path.insert(0, '/opt/breach-monitor/modules')

from scanner_service import get_scanner
from database import get_db_manager

db = get_db_manager()
db.init_db()

scanner = get_scanner()
result = scanner.quick_check('$1')

print(f\"Email: {result['email']}\")
print(f\"Comprometido: {'Sí' if result['is_pwned'] else 'No'}\")
print(f\"Total breaches: {result['total_breaches']}\")

if result['breaches']:
    print('\\nFiltraciones encontradas:')
    for b in result['breaches']:
        print(f\"  - {b['name']} ({b['source']}): {b['severity']}\")
"
}

cmd_init_data() {
    echo -e "${CYAN}Cargando activos desde configuración...${NC}"
    sudo -u breach-monitor $PYTHON -c "
import sys
sys.path.insert(0, '/opt/breach-monitor/lib')
sys.path.insert(0, '/opt/breach-monitor/modules')

from config import get_config
from database import get_db_manager, get_db_session, MonitoredAsset, AssetType

config = get_config()
db = get_db_manager()
db.init_db()
session = get_db_session()

added = 0

# Agregar dominios
for domain in config.monitored_assets.domains:
    existing = session.query(MonitoredAsset).filter_by(value=domain).first()
    if not existing:
        asset = MonitoredAsset(
            value=domain,
            type=AssetType.DOMAIN,
            is_active=True,
            tags=config.monitored_assets.default_tags
        )
        session.add(asset)
        added += 1
        print(f'  + Dominio: {domain}')

# Agregar emails
for email in config.monitored_assets.emails:
    existing = session.query(MonitoredAsset).filter_by(value=email).first()
    if not existing:
        asset = MonitoredAsset(
            value=email,
            type=AssetType.EMAIL,
            is_active=True,
            tags=config.monitored_assets.default_tags
        )
        session.add(asset)
        added += 1
        print(f'  + Email: {email}')

session.commit()
session.close()

print(f'\\n✓ {added} activos agregados')
"
}

cmd_test_email() {
    echo -e "${CYAN}Enviando notificación de prueba...${NC}"
    sudo -u breach-monitor $PYTHON "$DIR_VAR/scripts/breach_monitor.py" --test-notifications
}

cmd_logs() {
    echo -e "${CYAN}Mostrando logs (Ctrl+C para salir)...${NC}"
    tail -f "$DIR_LOG/breach-monitor.log"
}

cmd_config() {
    echo -e "${CYAN}═══ Configuración Actual ═══${NC}\n"
    cat "$DIR_ETC/config.ini"
}

cmd_version() {
    echo -e "${CYAN}Breach Monitor v1.0.0${NC}"
    echo "Sistema de Monitoreo de Filtraciones de Credenciales"
}

# Main
case "${1:-}" in
    start)      cmd_start ;;
    stop)       cmd_stop ;;
    restart)    cmd_restart ;;
    status)     cmd_status ;;
    scan)       cmd_scan ;;
    scan-email) cmd_scan_email "$2" ;;
    init-data)  cmd_init_data ;;
    test-email) cmd_test_email ;;
    logs)       cmd_logs ;;
    config)     cmd_config ;;
    version)    cmd_version ;;
    help|--help|-h|"")
        show_help ;;
    *)
        echo -e "${RED}Comando desconocido: $1${NC}"
        show_help
        exit 1
        ;;
esac
EOF
    
    chmod +x /usr/local/bin/breach-monitor-admin
    log_info "✓ Comando breach-monitor-admin instalado"
}

create_status_command() {
    log_step "Creando comando breach-monitor-status"
    
    cat > /usr/local/bin/breach-monitor-status << 'EOF'
#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR - Comando de Estado Rápido
# ═══════════════════════════════════════════════════════════════════════════════

exec /usr/local/bin/breach-monitor-admin status
EOF
    
    chmod +x /usr/local/bin/breach-monitor-status
    log_info "✓ Comando breach-monitor-status instalado"
}

create_systemd_services() {
    log_step "Creando servicios systemd"
    
    # Servicio principal (monitor)
    cat > /etc/systemd/system/breach-monitor.service << EOF
[Unit]
Description=Breach Monitor - Data Breach Monitoring Service
After=network.target

[Service]
Type=simple
User=${APP_USER}
Group=${APP_GROUP}
WorkingDirectory=${DIR_VAR}
Environment="PATH=${DIR_OPT}/venv/bin:/usr/local/bin:/usr/bin:/bin"
Environment="PYTHONPATH=${DIR_OPT}/lib:${DIR_OPT}/modules"
ExecStart=${DIR_OPT}/venv/bin/python ${DIR_VAR}/scripts/breach_monitor.py
Restart=on-failure
RestartSec=10
StandardOutput=append:${DIR_LOG}/breach-monitor.log
StandardError=append:${DIR_LOG}/breach-monitor-error.log

# Seguridad
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=${DIR_VAR} ${DIR_LOG}
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF
    
    # Servicio API
    cat > /etc/systemd/system/breach-monitor-api.service << EOF
[Unit]
Description=Breach Monitor - REST API Service
After=network.target breach-monitor.service

[Service]
Type=simple
User=${APP_USER}
Group=${APP_GROUP}
WorkingDirectory=${DIR_VAR}
Environment="PATH=${DIR_OPT}/venv/bin:/usr/local/bin:/usr/bin:/bin"
Environment="PYTHONPATH=${DIR_OPT}/lib:${DIR_OPT}/modules"
ExecStart=${DIR_OPT}/venv/bin/python ${DIR_VAR}/scripts/breach_api.py
Restart=on-failure
RestartSec=10
StandardOutput=append:${DIR_LOG}/api/breach-api.log
StandardError=append:${DIR_LOG}/api/breach-api-error.log

# Seguridad
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=${DIR_VAR} ${DIR_LOG}
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF
    
    # Recargar systemd
    systemctl daemon-reload
    
    # Habilitar servicios
    systemctl enable breach-monitor
    systemctl enable breach-monitor-api
    
    log_info "✓ Servicios systemd creados y habilitados"
}

configure_cron() {
    log_step "Configurando cron jobs"
    
    # Leer configuración
    SCAN_TIME=$(grep "^daily_scan_time" "$DIR_ETC/config.ini" | cut -d'=' -f2 | tr -d ' ')
    ADDITIONAL_CRON=$(grep "^additional_cron" "$DIR_ETC/config.ini" | cut -d'=' -f2 | tr -d ' ')
    SUMMARY_TIME=$(grep "^daily_summary_time" "$DIR_ETC/config.ini" | cut -d'=' -f2 | tr -d ' ')
    
    # Parsear hora
    SCAN_HOUR=$(echo "$SCAN_TIME" | cut -d':' -f1)
    SCAN_MIN=$(echo "$SCAN_TIME" | cut -d':' -f2)
    
    SUMMARY_HOUR=$(echo "$SUMMARY_TIME" | cut -d':' -f1)
    SUMMARY_MIN=$(echo "$SUMMARY_TIME" | cut -d':' -f2)
    
    # Crear crontab para el usuario
    CRON_FILE="/var/spool/cron/crontabs/${APP_USER}"
    
    cat > "$CRON_FILE" << EOF
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR - CRON JOBS
# Generado automáticamente - No editar manualmente
# ═══════════════════════════════════════════════════════════════════════════════

SHELL=/bin/bash
PATH=${DIR_OPT}/venv/bin:/usr/local/bin:/usr/bin:/bin
PYTHONPATH=${DIR_OPT}/lib:${DIR_OPT}/modules

# Escaneo diario a las ${SCAN_TIME}
${SCAN_MIN} ${SCAN_HOUR} * * * ${DIR_OPT}/venv/bin/python ${DIR_VAR}/scripts/breach_monitor.py --single-scan >> ${DIR_LOG}/scans/cron-scan.log 2>&1
EOF
    
    # Agregar cron adicional si existe
    if [[ -n "$ADDITIONAL_CRON" && "$ADDITIONAL_CRON" != "=" ]]; then
        echo "" >> "$CRON_FILE"
        echo "# Escaneo adicional configurado" >> "$CRON_FILE"
        echo "${ADDITIONAL_CRON} ${DIR_OPT}/venv/bin/python ${DIR_VAR}/scripts/breach_monitor.py --single-scan >> ${DIR_LOG}/scans/cron-scan.log 2>&1" >> "$CRON_FILE"
    fi
    
    # Permisos del crontab
    chmod 600 "$CRON_FILE"
    chown "$APP_USER:crontab" "$CRON_FILE"
    
    # Reiniciar cron
    systemctl restart cron
    
    log_info "✓ Cron jobs configurados"
    log_info "  Escaneo diario: ${SCAN_TIME}"
    if [[ -n "$ADDITIONAL_CRON" && "$ADDITIONAL_CRON" != "=" ]]; then
        log_info "  Escaneo adicional: ${ADDITIONAL_CRON}"
    fi
}

set_final_permissions() {
    log_step "Configurando permisos finales"
    
    # Propietario del venv
    chown -R "$APP_USER:$APP_GROUP" "$DIR_OPT/venv"
    
    # Asegurar que los scripts son ejecutables
    chmod +x "$DIR_VAR/scripts/"*.py
    
    log_info "✓ Permisos finales configurados"
}

initialize_database() {
    log_step "Inicializando base de datos"
    
    sudo -u "$APP_USER" "$DIR_OPT/venv/bin/python" -c "
import sys
sys.path.insert(0, '/opt/breach-monitor/lib')
from database import get_db_manager

db = get_db_manager()
db.init_db()
print('Base de datos inicializada correctamente')
"
    
    log_info "✓ Base de datos inicializada"
}

print_summary() {
    # Leer puerto de la API
    API_PORT=$(grep "^port" "$DIR_ETC/config.ini" | head -1 | cut -d'=' -f2 | tr -d ' ')
    API_PORT=${API_PORT:-8080}
    
    echo -e "\n${GREEN}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════╗"
    echo "║                                                                               ║"
    echo "║              ✅ INSTALACIÓN COMPLETADA EXITOSAMENTE                          ║"
    echo "║                                                                               ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo -e "${CYAN}═══ Resumen de Instalación ═══${NC}"
    echo ""
    echo "  Versión:        v${VERSION}"
    echo "  Usuario:        ${APP_USER}"
    echo "  Configuración:  ${DIR_ETC}/config.ini"
    echo "  Logs:           ${DIR_LOG}/"
    echo "  Base de datos:  ${DIR_VAR}/data/breach_monitor.db"
    echo ""
    
    echo -e "${CYAN}═══ Servicios Instalados ═══${NC}"
    echo ""
    echo "  • breach-monitor      - Monitor principal con scheduler"
    echo "  • breach-monitor-api  - API REST (puerto ${API_PORT})"
    echo ""
    
    echo -e "${CYAN}═══ Comandos Disponibles ═══${NC}"
    echo ""
    echo "  breach-monitor-admin start        # Iniciar servicios"
    echo "  breach-monitor-admin stop         # Detener servicios"
    echo "  breach-monitor-admin status       # Ver estado"
    echo "  breach-monitor-admin scan         # Escaneo manual"
    echo "  breach-monitor-admin init-data    # Cargar activos desde config"
    echo "  breach-monitor-admin test-email   # Probar notificaciones"
    echo "  breach-monitor-admin logs         # Ver logs"
    echo ""
    echo "  breach-monitor-status             # Atajo para ver estado"
    echo ""
    
    echo -e "${YELLOW}═══ Siguientes Pasos ═══${NC}"
    echo ""
    echo "  1. Cargar activos iniciales:"
    echo -e "     ${GREEN}sudo breach-monitor-admin init-data${NC}"
    echo ""
    echo "  2. Verificar configuración:"
    echo -e "     ${GREEN}sudo breach-monitor-admin config${NC}"
    echo ""
    echo "  3. Probar notificaciones (opcional):"
    echo -e "     ${GREEN}sudo breach-monitor-admin test-email${NC}"
    echo ""
    echo "  4. Iniciar servicios:"
    echo -e "     ${GREEN}sudo breach-monitor-admin start${NC}"
    echo ""
    echo "  5. Ver estado:"
    echo -e "     ${GREEN}sudo breach-monitor-status${NC}"
    echo ""
    echo "  6. Acceder a la API:"
    echo -e "     ${GREEN}http://localhost:${API_PORT}/docs${NC}"
    echo ""
    
    echo -e "${CYAN}═══ Logs ═══${NC}"
    echo ""
    echo "  Ver logs del monitor:"
    echo "    tail -f ${DIR_LOG}/breach-monitor.log"
    echo ""
    echo "  Ver logs de la API:"
    echo "    tail -f ${DIR_LOG}/api/breach-api.log"
    echo ""
}

# ═══════════════════════════════════════════════════════════════════════════════
# MAIN
# ═══════════════════════════════════════════════════════════════════════════════

main() {
    print_banner
    check_root
    check_part1
    create_virtualenv
    create_requirements
    install_python_deps
    create_admin_command
    create_status_command
    create_systemd_services
    configure_cron
    set_final_permissions
    initialize_database
    print_summary
}

main "$@"
