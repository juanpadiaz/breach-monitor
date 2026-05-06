#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR v1.0.0 - INSTALADOR PARTE 2 (ALL-IN-ONE)
# Sistema de Monitoreo de Filtraciones de Credenciales
# Ubuntu 24.04+ LTS
# ═══════════════════════════════════════════════════════════════════════════════
# Este script contiene TODO embebido e instala:
#   - Entorno virtual Python y dependencias
#   - Comandos administrativos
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
    echo "║                   INSTALADOR PARTE 2 - v${VERSION}                              ║"
    echo "║                  Python, Comandos y Servicios                                 ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step() {
    echo -e "\n${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}▶ $1${NC}"
    echo -e "${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
}

check_root() {
    if [[ $EUID -ne 0 ]]; then
        log_error "Este script debe ejecutarse como root"
        exit 1
    fi
}

check_part1() {
    log_step "Verificando instalación Parte 1"
    
    if [[ ! -d "$DIR_OPT" ]] || [[ ! -f "$DIR_ETC/config.ini" ]]; then
        log_error "Parte 1 no instalada. Ejecute primero:"
        echo "  sudo bash breach_monitor_installer_part1.sh"
        exit 1
    fi
    
    if ! id "$APP_USER" &>/dev/null; then
        log_error "Usuario $APP_USER no existe"
        exit 1
    fi
    
    log_info "✓ Parte 1 verificada"
}

create_virtualenv() {
    log_step "Creando entorno virtual Python"
    
    [[ -d "$DIR_OPT/venv" ]] && rm -rf "$DIR_OPT/venv"
    python3 -m venv "$DIR_OPT/venv"
    "$DIR_OPT/venv/bin/pip" install --upgrade pip wheel setuptools
    
    log_info "✓ Entorno virtual creado"
}

install_python_deps() {
    log_step "Instalando dependencias Python"
    
    cat > "$DIR_OPT/requirements.txt" << 'EOF'
fastapi>=0.100.0
uvicorn[standard]>=0.22.0
python-multipart>=0.0.6
SQLAlchemy>=2.0.0
requests>=2.31.0
httpx>=0.24.0
APScheduler>=3.10.0
pydantic>=2.0.0
pydantic-settings>=2.0.0
email-validator>=2.0.0
python-dotenv>=1.0.0
cryptography>=41.0.0
click>=8.1.0
rich>=13.0.0
EOF
    
    "$DIR_OPT/venv/bin/pip" install -r "$DIR_OPT/requirements.txt"
    log_info "✓ Dependencias instaladas"
}

create_admin_command() {
    log_step "Creando comando breach-monitor-admin"
    
    cat > /usr/local/bin/breach-monitor-admin << 'ENDOFFILE'
#!/bin/bash
# BREACH MONITOR - Comando de Administración

set -e

APP_NAME="breach-monitor"
DIR_OPT="/opt/${APP_NAME}"
DIR_ETC="/etc/${APP_NAME}"
DIR_VAR="/var/lib/${APP_NAME}"
DIR_LOG="/var/log/${APP_NAME}"
PYTHON="$DIR_OPT/venv/bin/python"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

show_help() {
    echo -e "${CYAN}Breach Monitor - Administración${NC}"
    echo ""
    echo "Uso: breach-monitor-admin <comando>"
    echo ""
    echo "Comandos:"
    echo "  start         Iniciar servicios"
    echo "  stop          Detener servicios"
    echo "  restart       Reiniciar servicios"
    echo "  status        Ver estado"
    echo "  scan          Ejecutar escaneo"
    echo "  scan-email    Escanear email específico"
    echo "  init-data     Cargar activos desde config"
    echo "  test-email    Probar notificaciones"
    echo "  logs          Ver logs"
    echo "  config        Mostrar configuración"
    echo "  version       Ver versión"
}

cmd_start() {
    echo -e "${GREEN}Iniciando servicios...${NC}"
    systemctl start breach-monitor
    systemctl start breach-monitor-api
    cmd_status
}

cmd_stop() {
    echo -e "${YELLOW}Deteniendo servicios...${NC}"
    systemctl stop breach-monitor 2>/dev/null || true
    systemctl stop breach-monitor-api 2>/dev/null || true
    echo -e "${GREEN}✓ Servicios detenidos${NC}"
}

cmd_restart() {
    systemctl restart breach-monitor
    systemctl restart breach-monitor-api
    cmd_status
}

cmd_status() {
    echo -e "\n${CYAN}═══ Estado de Servicios ═══${NC}\n"
    echo -e "${CYAN}Monitor:${NC}"
    systemctl status breach-monitor --no-pager -l 2>/dev/null || echo "  No iniciado"
    echo -e "\n${CYAN}API:${NC}"
    systemctl status breach-monitor-api --no-pager -l 2>/dev/null || echo "  No iniciado"
    
    echo -e "\n${CYAN}═══ Estadísticas ═══${NC}\n"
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
    total = session.query(MonitoredAsset).filter_by(is_active=True).count()
    breaches = session.query(BreachRecord).count()
    critical = session.query(BreachRecord).filter_by(severity=BreachSeverity.CRITICAL).count()
    yesterday = datetime.utcnow() - timedelta(days=1)
    new_24h = session.query(BreachRecord).filter(BreachRecord.first_seen_at >= yesterday).count()
    print(f'  Activos:     {total}')
    print(f'  Breaches:    {breaches}')
    print(f'  Críticos:    {critical}')
    print(f'  Nuevos 24h:  {new_24h}')
    session.close()
except Exception as e:
    print(f'  Error: {e}')
" 2>/dev/null || echo "  No disponible"
}

cmd_scan() {
    echo -e "${CYAN}Ejecutando escaneo...${NC}"
    sudo -u breach-monitor $PYTHON "$DIR_VAR/scripts/breach_monitor.py" --single-scan
}

cmd_scan_email() {
    [[ -z "$1" ]] && { echo -e "${RED}Uso: breach-monitor-admin scan-email <email>${NC}"; exit 1; }
    echo -e "${CYAN}Escaneando: $1${NC}"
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
print(f\"Breaches: {result['total_breaches']}\")
if result['breaches']:
    print('Filtraciones:')
    for b in result['breaches']:
        print(f\"  - {b['name']} ({b['source']}): {b['severity']}\")
"
}

cmd_init_data() {
    echo -e "${CYAN}Cargando activos desde config...${NC}"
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
for domain in config.monitored_assets.domains:
    if not session.query(MonitoredAsset).filter_by(value=domain).first():
        session.add(MonitoredAsset(value=domain, type=AssetType.DOMAIN, is_active=True, tags=config.monitored_assets.default_tags))
        added += 1
        print(f'  + Dominio: {domain}')
for email in config.monitored_assets.emails:
    if not session.query(MonitoredAsset).filter_by(value=email).first():
        session.add(MonitoredAsset(value=email, type=AssetType.EMAIL, is_active=True, tags=config.monitored_assets.default_tags))
        added += 1
        print(f'  + Email: {email}')
session.commit()
session.close()
print(f'\\n✓ {added} activos agregados')
"
}

cmd_test_email() {
    echo -e "${CYAN}Enviando prueba...${NC}"
    sudo -u breach-monitor $PYTHON "$DIR_VAR/scripts/breach_monitor.py" --test-notifications
}

cmd_logs() {
    tail -f "$DIR_LOG/breach-monitor.log"
}

cmd_config() {
    cat "$DIR_ETC/config.ini"
}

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
    version)    echo "Breach Monitor v1.0.0" ;;
    *)          show_help ;;
esac
ENDOFFILE
    
    chmod +x /usr/local/bin/breach-monitor-admin
    
    # Atajo de status
    cat > /usr/local/bin/breach-monitor-status << 'EOF'
#!/bin/bash
exec /usr/local/bin/breach-monitor-admin status
EOF
    chmod +x /usr/local/bin/breach-monitor-status
    
    log_info "✓ Comandos instalados"
}

create_systemd_services() {
    log_step "Creando servicios systemd"
    
    # Servicio monitor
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
NoNewPrivileges=true
ProtectSystem=strict
ProtectHome=true
ReadWritePaths=${DIR_VAR} ${DIR_LOG}
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF
    
    systemctl daemon-reload
    systemctl enable breach-monitor
    systemctl enable breach-monitor-api
    
    log_info "✓ Servicios systemd creados"
}

configure_cron() {
    log_step "Configurando cron"
    
    SCAN_TIME=$(grep "^daily_scan_time" "$DIR_ETC/config.ini" | cut -d'=' -f2 | tr -d ' ')
    SCAN_HOUR=$(echo "$SCAN_TIME" | cut -d':' -f1)
    SCAN_MIN=$(echo "$SCAN_TIME" | cut -d':' -f2)
    
    # Crear archivo temporal con el crontab
    CRON_TMP="/tmp/breach-monitor-cron.tmp"
    
    cat > "$CRON_TMP" << EOF
# BREACH MONITOR - CRON JOBS
SHELL=/bin/bash
PATH=${DIR_OPT}/venv/bin:/usr/local/bin:/usr/bin:/bin
PYTHONPATH=${DIR_OPT}/lib:${DIR_OPT}/modules

# Escaneo diario a las ${SCAN_TIME}
${SCAN_MIN} ${SCAN_HOUR} * * * ${DIR_OPT}/venv/bin/python ${DIR_VAR}/scripts/breach_monitor.py --single-scan >> ${DIR_LOG}/scans/cron.log 2>&1
EOF
    
    # Instalar crontab usando el comando crontab
    crontab -u "$APP_USER" "$CRON_TMP"
    rm -f "$CRON_TMP"
    
    log_info "✓ Cron configurado (${SCAN_TIME})"
}

set_final_permissions() {
    log_step "Permisos finales"
    chown -R "$APP_USER:$APP_GROUP" "$DIR_OPT/venv"
    chmod +x "$DIR_VAR/scripts/"*.py 2>/dev/null || true
    log_info "✓ Permisos configurados"
}

initialize_database() {
    log_step "Inicializando base de datos"
    sudo -u "$APP_USER" "$DIR_OPT/venv/bin/python" -c "
import sys
sys.path.insert(0, '/opt/breach-monitor/lib')
from database import get_db_manager
db = get_db_manager()
db.init_db()
print('Base de datos inicializada')
"
    log_info "✓ Base de datos lista"
}

print_summary() {
    API_PORT=$(grep "^port" "$DIR_ETC/config.ini" | head -1 | cut -d'=' -f2 | tr -d ' ')
    API_PORT=${API_PORT:-8080}
    
    echo -e "\n${GREEN}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════╗"
    echo "║              ✅ INSTALACIÓN COMPLETADA EXITOSAMENTE                          ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo -e "${CYAN}═══ Resumen ═══${NC}"
    echo "  Versión:        v${VERSION}"
    echo "  Usuario:        ${APP_USER}"
    echo "  Configuración:  ${DIR_ETC}/config.ini"
    echo "  API:            http://localhost:${API_PORT}/docs"
    echo ""
    
    echo -e "${CYAN}═══ Comandos ═══${NC}"
    echo "  breach-monitor-admin start      # Iniciar"
    echo "  breach-monitor-admin stop       # Detener"
    echo "  breach-monitor-admin status     # Estado"
    echo "  breach-monitor-admin scan       # Escanear"
    echo "  breach-monitor-admin init-data  # Cargar activos"
    echo "  breach-monitor-admin test-email # Probar email"
    echo "  breach-monitor-status           # Atajo estado"
    echo ""
    
    echo -e "${YELLOW}═══ Siguiente Paso ═══${NC}"
    echo ""
    echo "  1. Cargar activos: ${GREEN}sudo breach-monitor-admin init-data${NC}"
    echo "  2. Iniciar:        ${GREEN}sudo breach-monitor-admin start${NC}"
    echo "  3. Ver estado:     ${GREEN}sudo breach-monitor-status${NC}"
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
    install_python_deps
    create_admin_command
    create_systemd_services
    configure_cron
    set_final_permissions
    initialize_database
    print_summary
}

main "$@"
