#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR v1.0.0 - INSTALADOR PARTE 1 (ALL-IN-ONE)
# Sistema de Monitoreo de Filtraciones de Credenciales
# Ubuntu 24.04+ LTS
# ═══════════════════════════════════════════════════════════════════════════════
# Este script contiene TODOS los archivos embebidos e instala:
#   - Dependencias del sistema
#   - Usuario del sistema
#   - Estructura de directorios
#   - Todos los scripts Python
#   - Configuración inicial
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
# FUNCIONES DE UTILIDAD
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
        echo "Uso: sudo bash $0"
        exit 1
    fi
}

check_os() {
    log_step "Verificando sistema operativo"
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        log_info "Sistema detectado: $NAME $VERSION_ID"
        if [[ "$ID" != "ubuntu" ]]; then
            log_warn "Este script está optimizado para Ubuntu"
            read -p "¿Desea continuar? [s/N]: " cont
            [[ ! "$cont" =~ ^[Ss]$ ]] && exit 1
        fi
    fi
}

install_dependencies() {
    log_step "Instalando dependencias del sistema"
    apt-get update -qq
    apt-get install -y python3 python3-pip python3-venv python3-dev \
        build-essential libffi-dev libssl-dev curl wget git jq sqlite3 cron logrotate
    log_info "✓ Dependencias instaladas"
}

create_user() {
    log_step "Configurando usuario del sistema"
    if id "$APP_USER" &>/dev/null; then
        log_info "Usuario $APP_USER ya existe"
    else
        useradd -r -s /bin/false -d "$DIR_VAR" -c "Breach Monitor Service" "$APP_USER"
        log_info "✓ Usuario $APP_USER creado"
    fi
}

create_directories() {
    log_step "Creando estructura de directorios"
    mkdir -p "$DIR_OPT"/{lib,modules,venv}
    mkdir -p "$DIR_ETC"
    mkdir -p "$DIR_VAR"/{scripts,data,templates}
    mkdir -p "$DIR_LOG"/{scans,alerts,api}
    log_info "✓ Directorios creados"
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - LIBRERÍA CONFIG.PY
# ═══════════════════════════════════════════════════════════════════════════════

create_config_py() {
    log_info "Creando lib/config.py..."
    cat > "$DIR_OPT/lib/config.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Configuration Module
Lee configuración desde /etc/breach-monitor/config.ini
"""

import os
import configparser
from pathlib import Path
from typing import List, Optional, Dict, Any
from dataclasses import dataclass, field

CONFIG_PATH = "/etc/breach-monitor/config.ini"
DEFAULT_CONFIG_PATH = "/opt/breach-monitor/config.ini.default"

@dataclass
class DatabaseConfig:
    type: str = "sqlite"
    sqlite_path: str = "/var/lib/breach-monitor/data/breach_monitor.db"
    host: str = "localhost"
    port: int = 5432
    database: str = "breach_monitor"
    user: str = "breach_monitor_user"
    password: str = ""
    
    def get_url(self) -> str:
        if self.type == "sqlite":
            return f"sqlite:///{self.sqlite_path}"
        elif self.type == "postgresql":
            return f"postgresql://{self.user}:{self.password}@{self.host}:{self.port}/{self.database}"
        raise ValueError(f"Tipo de BD no soportado: {self.type}")

@dataclass
class SourceConfig:
    enabled: bool = False
    api_key: str = ""
    api_url: str = ""
    rate_limit_delay: float = 1.0
    extra: Dict[str, str] = field(default_factory=dict)

@dataclass
class SourcesConfig:
    hibp: SourceConfig = field(default_factory=lambda: SourceConfig(enabled=True, api_url="https://haveibeenpwned.com/api/v3", rate_limit_delay=6.5))
    leakcheck: SourceConfig = field(default_factory=SourceConfig)
    intelx: SourceConfig = field(default_factory=SourceConfig)
    dehashed: SourceConfig = field(default_factory=SourceConfig)

@dataclass
class SchedulerConfig:
    enabled: bool = True
    daily_scan_time: str = "06:00"
    additional_cron: str = ""
    quick_scan_enabled: bool = False
    quick_scan_hours: int = 4
    max_retries: int = 3
    retry_delay_minutes: int = 15

@dataclass
class EmailConfig:
    enabled: bool = True
    smtp_server: str = "smtp.gmail.com"
    smtp_port: int = 587
    smtp_use_tls: bool = True
    smtp_use_ssl: bool = False
    smtp_username: str = ""
    smtp_password: str = ""
    sender_email: str = "breach-monitor@localhost"
    sender_name: str = "Breach Monitor"
    recipients: List[str] = field(default_factory=list)
    critical_recipients: List[str] = field(default_factory=list)

@dataclass
class AlertsConfig:
    immediate_critical: bool = True
    daily_summary: bool = True
    daily_summary_time: str = "08:00"
    min_severity: str = "medium"
    auto_severity: bool = True

@dataclass
class ApiConfig:
    enabled: bool = True
    host: str = "0.0.0.0"
    port: int = 8080
    api_key: str = ""
    cors_origins: List[str] = field(default_factory=lambda: ["*"])
    rate_limit: int = 100
    docs_enabled: bool = True

@dataclass
class LoggingConfig:
    level: str = "INFO"
    log_dir: str = "/var/log/breach-monitor"
    max_size_mb: int = 50
    backup_count: int = 10
    separate_logs: bool = True

@dataclass
class SecurityConfig:
    system_user: str = "breach-monitor"
    encrypt_sensitive_data: bool = False
    encryption_key: str = ""
    data_retention_days: int = 365
    anonymize_logs: bool = True

@dataclass
class MonitoredAssetsConfig:
    domains: List[str] = field(default_factory=list)
    emails: List[str] = field(default_factory=list)
    default_tags: List[str] = field(default_factory=lambda: ["production"])

@dataclass
class AdvancedConfig:
    http_timeout: int = 30
    api_retries: int = 3
    default_rate_limit_delay: float = 1.0
    debug: bool = False
    workers: int = 4

class Config:
    def __init__(self, config_path: str = CONFIG_PATH):
        self.config_path = config_path
        self.parser = configparser.ConfigParser()
        self._load_config()
        self.database = self._parse_database()
        self.sources = self._parse_sources()
        self.scheduler = self._parse_scheduler()
        self.email = self._parse_email()
        self.alerts = self._parse_alerts()
        self.api = self._parse_api()
        self.logging = self._parse_logging()
        self.security = self._parse_security()
        self.monitored_assets = self._parse_monitored_assets()
        self.advanced = self._parse_advanced()
    
    def _load_config(self):
        if os.path.exists(self.config_path):
            self.parser.read(self.config_path)
        elif os.path.exists(DEFAULT_CONFIG_PATH):
            self.parser.read(DEFAULT_CONFIG_PATH)
        else:
            raise FileNotFoundError(f"Config no encontrado: {self.config_path}")
    
    def _get(self, section: str, key: str, fallback: Any = None) -> str:
        return self.parser.get(section, key, fallback=fallback or "")
    
    def _getint(self, section: str, key: str, fallback: int = 0) -> int:
        return self.parser.getint(section, key, fallback=fallback)
    
    def _getfloat(self, section: str, key: str, fallback: float = 0.0) -> float:
        return self.parser.getfloat(section, key, fallback=fallback)
    
    def _getboolean(self, section: str, key: str, fallback: bool = False) -> bool:
        return self.parser.getboolean(section, key, fallback=fallback)
    
    def _getlist(self, section: str, key: str, fallback: List[str] = None) -> List[str]:
        value = self._get(section, key, "")
        if not value:
            return fallback or []
        return [item.strip() for item in value.split(",") if item.strip()]
    
    def _parse_database(self) -> DatabaseConfig:
        return DatabaseConfig(
            type=self._get("database", "type", "sqlite"),
            sqlite_path=self._get("database", "sqlite_path", "/var/lib/breach-monitor/data/breach_monitor.db"),
            host=self._get("database", "host", "localhost"),
            port=self._getint("database", "port", 5432),
            database=self._get("database", "database", "breach_monitor"),
            user=self._get("database", "user", "breach_monitor_user"),
            password=self._get("database", "password", "")
        )
    
    def _parse_sources(self) -> SourcesConfig:
        return SourcesConfig(
            hibp=SourceConfig(
                enabled=self._getboolean("sources", "hibp_enabled", True),
                api_key=self._get("sources", "hibp_api_key", ""),
                api_url=self._get("sources", "hibp_api_url", "https://haveibeenpwned.com/api/v3"),
                rate_limit_delay=self._getfloat("sources", "hibp_rate_limit_delay", 6.5)
            ),
            leakcheck=SourceConfig(
                enabled=self._getboolean("sources", "leakcheck_enabled", False),
                api_key=self._get("sources", "leakcheck_api_key", ""),
                api_url=self._get("sources", "leakcheck_api_url", "https://leakcheck.io/api/v2")
            ),
            intelx=SourceConfig(
                enabled=self._getboolean("sources", "intelx_enabled", False),
                api_key=self._get("sources", "intelx_api_key", ""),
                api_url=self._get("sources", "intelx_api_url", "https://2.intelx.io")
            ),
            dehashed=SourceConfig(
                enabled=self._getboolean("sources", "dehashed_enabled", False),
                api_key=self._get("sources", "dehashed_api_key", ""),
                api_url=self._get("sources", "dehashed_api_url", "https://api.dehashed.com"),
                extra={"email": self._get("sources", "dehashed_email", "")}
            )
        )
    
    def _parse_scheduler(self) -> SchedulerConfig:
        return SchedulerConfig(
            enabled=self._getboolean("scheduler", "enabled", True),
            daily_scan_time=self._get("scheduler", "daily_scan_time", "06:00"),
            additional_cron=self._get("scheduler", "additional_cron", ""),
            quick_scan_enabled=self._getboolean("scheduler", "quick_scan_enabled", False),
            quick_scan_hours=self._getint("scheduler", "quick_scan_hours", 4),
            max_retries=self._getint("scheduler", "max_retries", 3),
            retry_delay_minutes=self._getint("scheduler", "retry_delay_minutes", 15)
        )
    
    def _parse_email(self) -> EmailConfig:
        return EmailConfig(
            enabled=self._getboolean("email", "enabled", True),
            smtp_server=self._get("email", "smtp_server", "smtp.gmail.com"),
            smtp_port=self._getint("email", "smtp_port", 587),
            smtp_use_tls=self._getboolean("email", "smtp_use_tls", True),
            smtp_use_ssl=self._getboolean("email", "smtp_use_ssl", False),
            smtp_username=self._get("email", "smtp_username", ""),
            smtp_password=self._get("email", "smtp_password", ""),
            sender_email=self._get("email", "sender_email", "breach-monitor@localhost"),
            sender_name=self._get("email", "sender_name", "Breach Monitor"),
            recipients=self._getlist("email", "recipients"),
            critical_recipients=self._getlist("email", "critical_recipients")
        )
    
    def _parse_alerts(self) -> AlertsConfig:
        return AlertsConfig(
            immediate_critical=self._getboolean("alerts", "immediate_critical", True),
            daily_summary=self._getboolean("alerts", "daily_summary", True),
            daily_summary_time=self._get("alerts", "daily_summary_time", "08:00"),
            min_severity=self._get("alerts", "min_severity", "medium"),
            auto_severity=self._getboolean("alerts", "auto_severity", True)
        )
    
    def _parse_api(self) -> ApiConfig:
        return ApiConfig(
            enabled=self._getboolean("api", "enabled", True),
            host=self._get("api", "host", "0.0.0.0"),
            port=self._getint("api", "port", 8080),
            api_key=self._get("api", "api_key", ""),
            cors_origins=self._getlist("api", "cors_origins", ["*"]),
            rate_limit=self._getint("api", "rate_limit", 100),
            docs_enabled=self._getboolean("api", "docs_enabled", True)
        )
    
    def _parse_logging(self) -> LoggingConfig:
        return LoggingConfig(
            level=self._get("logging", "level", "INFO"),
            log_dir=self._get("logging", "log_dir", "/var/log/breach-monitor"),
            max_size_mb=self._getint("logging", "max_size_mb", 50),
            backup_count=self._getint("logging", "backup_count", 10),
            separate_logs=self._getboolean("logging", "separate_logs", True)
        )
    
    def _parse_security(self) -> SecurityConfig:
        return SecurityConfig(
            system_user=self._get("security", "system_user", "breach-monitor"),
            encrypt_sensitive_data=self._getboolean("security", "encrypt_sensitive_data", False),
            encryption_key=self._get("security", "encryption_key", ""),
            data_retention_days=self._getint("security", "data_retention_days", 365),
            anonymize_logs=self._getboolean("security", "anonymize_logs", True)
        )
    
    def _parse_monitored_assets(self) -> MonitoredAssetsConfig:
        return MonitoredAssetsConfig(
            domains=self._getlist("monitored_assets", "domains"),
            emails=self._getlist("monitored_assets", "emails"),
            default_tags=self._getlist("monitored_assets", "default_tags", ["production"])
        )
    
    def _parse_advanced(self) -> AdvancedConfig:
        return AdvancedConfig(
            http_timeout=self._getint("advanced", "http_timeout", 30),
            api_retries=self._getint("advanced", "api_retries", 3),
            default_rate_limit_delay=self._getfloat("advanced", "default_rate_limit_delay", 1.0),
            debug=self._getboolean("advanced", "debug", False),
            workers=self._getint("advanced", "workers", 4)
        )
    
    def validate(self) -> List[str]:
        errors = []
        sources_with_keys = []
        if self.sources.hibp.enabled and self.sources.hibp.api_key:
            sources_with_keys.append("HIBP")
        if self.sources.leakcheck.enabled and self.sources.leakcheck.api_key:
            sources_with_keys.append("LeakCheck")
        if not sources_with_keys:
            errors.append("ADVERTENCIA: No hay fuentes configuradas con API key")
        if self.email.enabled:
            if not self.email.smtp_username:
                errors.append("Email habilitado pero falta smtp_username")
            if not self.email.recipients:
                errors.append("Email habilitado pero no hay destinatarios")
        return errors

_config: Optional[Config] = None

def get_config(config_path: str = CONFIG_PATH) -> Config:
    global _config
    if _config is None:
        _config = Config(config_path)
    return _config

def reload_config(config_path: str = CONFIG_PATH) -> Config:
    global _config
    _config = Config(config_path)
    return _config
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - LIBRERÍA DATABASE.PY
# ═══════════════════════════════════════════════════════════════════════════════

create_database_py() {
    log_info "Creando lib/database.py..."
    cat > "$DIR_OPT/lib/database.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Database Models
Modelos SQLAlchemy para persistencia de datos
"""

import os
import sys
from datetime import datetime
from enum import Enum as PyEnum
from typing import Optional, List

from sqlalchemy import (
    create_engine, Column, Integer, String, Text, DateTime, 
    Boolean, Float, ForeignKey, Enum, JSON, Index
)
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import relationship, sessionmaker, Session

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from config import get_config

Base = declarative_base()

class AssetType(PyEnum):
    EMAIL = "email"
    DOMAIN = "domain"
    USERNAME = "username"
    PHONE = "phone"
    IP = "ip"

class BreachSeverity(PyEnum):
    CRITICAL = "critical"
    HIGH = "high"
    MEDIUM = "medium"
    LOW = "low"
    INFO = "info"

class AlertStatus(PyEnum):
    NEW = "new"
    ACKNOWLEDGED = "acknowledged"
    RESOLVED = "resolved"
    FALSE_POSITIVE = "false_positive"

class ScanStatus(PyEnum):
    PENDING = "pending"
    RUNNING = "running"
    COMPLETED = "completed"
    FAILED = "failed"
    PARTIAL = "partial"

class MonitoredAsset(Base):
    __tablename__ = "monitored_assets"
    id = Column(Integer, primary_key=True, autoincrement=True)
    value = Column(String(255), nullable=False, unique=True, index=True)
    type = Column(Enum(AssetType), nullable=False, default=AssetType.EMAIL)
    is_active = Column(Boolean, default=True)
    tags = Column(JSON, default=list)
    notes = Column(Text, nullable=True)
    auto_discovered = Column(Boolean, default=False)
    discovered_from_id = Column(Integer, ForeignKey("monitored_assets.id"), nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    updated_at = Column(DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)
    last_scanned_at = Column(DateTime, nullable=True)
    breaches = relationship("BreachRecord", back_populates="asset", cascade="all, delete-orphan")
    discovered_assets = relationship("MonitoredAsset", backref="discovered_from", remote_side=[id])

class BreachSource(Base):
    __tablename__ = "breach_sources"
    id = Column(Integer, primary_key=True, autoincrement=True)
    name = Column(String(50), nullable=False, unique=True)
    display_name = Column(String(100), nullable=False)
    api_url = Column(String(255), nullable=True)
    is_active = Column(Boolean, default=True)
    last_check_at = Column(DateTime, nullable=True)
    total_queries = Column(Integer, default=0)
    config = Column(JSON, default=dict)
    breaches = relationship("BreachRecord", back_populates="source")

class BreachRecord(Base):
    __tablename__ = "breach_records"
    id = Column(Integer, primary_key=True, autoincrement=True)
    asset_id = Column(Integer, ForeignKey("monitored_assets.id"), nullable=False, index=True)
    source_id = Column(Integer, ForeignKey("breach_sources.id"), nullable=False, index=True)
    breach_name = Column(String(255), nullable=False, index=True)
    breach_date = Column(DateTime, nullable=True)
    breach_description = Column(Text, nullable=True)
    data_classes = Column(JSON, default=list)
    compromised_data = Column(JSON, default=dict)
    record_count = Column(Integer, nullable=True)
    severity = Column(Enum(BreachSeverity), default=BreachSeverity.MEDIUM)
    status = Column(Enum(AlertStatus), default=AlertStatus.NEW)
    is_verified = Column(Boolean, default=False)
    is_sensitive = Column(Boolean, default=False)
    is_spam_list = Column(Boolean, default=False)
    first_seen_at = Column(DateTime, default=datetime.utcnow)
    last_seen_at = Column(DateTime, default=datetime.utcnow)
    acknowledged_at = Column(DateTime, nullable=True)
    acknowledged_by = Column(String(100), nullable=True)
    resolved_at = Column(DateTime, nullable=True)
    breach_metadata = Column(JSON, default=dict)
    asset = relationship("MonitoredAsset", back_populates="breaches")
    source = relationship("BreachSource", back_populates="breaches")
    __table_args__ = (Index("idx_breach_asset_source_name", "asset_id", "source_id", "breach_name", unique=True),)

class ScanLog(Base):
    __tablename__ = "scan_logs"
    id = Column(Integer, primary_key=True, autoincrement=True)
    scan_type = Column(String(50), nullable=False)
    status = Column(Enum(ScanStatus), default=ScanStatus.PENDING)
    assets_scanned = Column(Integer, default=0)
    breaches_found = Column(Integer, default=0)
    new_breaches = Column(Integer, default=0)
    errors_count = Column(Integer, default=0)
    started_at = Column(DateTime, default=datetime.utcnow)
    completed_at = Column(DateTime, nullable=True)
    duration_seconds = Column(Float, nullable=True)
    triggered_by = Column(String(50), default="scheduler")
    error_details = Column(JSON, default=list)
    scan_summary = Column(JSON, default=dict)

class NotificationLog(Base):
    __tablename__ = "notification_logs"
    id = Column(Integer, primary_key=True, autoincrement=True)
    notification_type = Column(String(50), nullable=False)
    channel = Column(String(50), default="email")
    recipients = Column(JSON, default=list)
    subject = Column(String(255), nullable=True)
    breach_ids = Column(JSON, default=list)
    status = Column(String(50), default="pending")
    error_message = Column(Text, nullable=True)
    created_at = Column(DateTime, default=datetime.utcnow)
    sent_at = Column(DateTime, nullable=True)

class ApiKey(Base):
    __tablename__ = "api_keys"
    id = Column(Integer, primary_key=True, autoincrement=True)
    key_hash = Column(String(64), nullable=False, unique=True, index=True)
    name = Column(String(100), nullable=False)
    description = Column(Text, nullable=True)
    permissions = Column(JSON, default=list)
    is_active = Column(Boolean, default=True)
    last_used_at = Column(DateTime, nullable=True)
    request_count = Column(Integer, default=0)
    created_at = Column(DateTime, default=datetime.utcnow)
    expires_at = Column(DateTime, nullable=True)

class DatabaseManager:
    def __init__(self, config=None):
        self.config = config or get_config()
        self.engine = None
        self.SessionLocal = None
    
    def init_db(self):
        db_url = self.config.database.get_url()
        if self.config.database.type == "sqlite":
            db_dir = os.path.dirname(self.config.database.sqlite_path)
            os.makedirs(db_dir, exist_ok=True)
        self.engine = create_engine(db_url, echo=self.config.advanced.debug, pool_pre_ping=True)
        Base.metadata.create_all(self.engine)
        self.SessionLocal = sessionmaker(bind=self.engine)
        self._init_default_data()
        return self.engine
    
    def get_session(self) -> Session:
        if self.SessionLocal is None:
            self.init_db()
        return self.SessionLocal()
    
    def _init_default_data(self):
        session = self.get_session()
        try:
            default_sources = [
                {"name": "hibp", "display_name": "Have I Been Pwned", "api_url": "https://haveibeenpwned.com/api/v3", "is_active": True},
                {"name": "leakcheck", "display_name": "LeakCheck", "api_url": "https://leakcheck.io/api/v2", "is_active": False},
                {"name": "intelx", "display_name": "Intelligence X", "api_url": "https://2.intelx.io", "is_active": False},
                {"name": "dehashed", "display_name": "DeHashed", "api_url": "https://api.dehashed.com", "is_active": False}
            ]
            for source_data in default_sources:
                existing = session.query(BreachSource).filter_by(name=source_data["name"]).first()
                if not existing:
                    session.add(BreachSource(**source_data))
            session.commit()
        except Exception as e:
            session.rollback()
            raise e
        finally:
            session.close()

_db_manager: Optional[DatabaseManager] = None

def get_db_manager() -> DatabaseManager:
    global _db_manager
    if _db_manager is None:
        _db_manager = DatabaseManager()
    return _db_manager

def get_db_session() -> Session:
    return get_db_manager().get_session()
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - MÓDULO HIBP SERVICE
# ═══════════════════════════════════════════════════════════════════════════════

create_hibp_service_py() {
    log_info "Creando modules/hibp_service.py..."
    cat > "$DIR_OPT/modules/hibp_service.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Have I Been Pwned Service
Cliente para la API de HIBP v3
"""

import time
import hashlib
import logging
from dataclasses import dataclass, field
from datetime import datetime
from typing import List, Optional, Dict, Any
import requests

logger = logging.getLogger(__name__)

@dataclass
class BreachInfo:
    name: str
    title: str
    domain: str
    breach_date: Optional[datetime]
    added_date: Optional[datetime]
    modified_date: Optional[datetime]
    pwn_count: int
    description: str
    data_classes: List[str]
    is_verified: bool
    is_fabricated: bool
    is_sensitive: bool
    is_retired: bool
    is_spam_list: bool
    is_malware: bool
    is_subscription_free: bool
    logo_path: Optional[str] = None

@dataclass
class PasteInfo:
    source: str
    id: str
    title: Optional[str]
    date: Optional[datetime]
    email_count: int

@dataclass
class HIBPResult:
    email: str
    breaches: List[BreachInfo] = field(default_factory=list)
    pastes: List[PasteInfo] = field(default_factory=list)
    error: Optional[str] = None
    
    @property
    def is_pwned(self) -> bool:
        return len(self.breaches) > 0 or len(self.pastes) > 0
    
    @property
    def total_breaches(self) -> int:
        return len(self.breaches)

class HIBPService:
    BASE_URL = "https://haveibeenpwned.com/api/v3"
    PASSWORD_API_URL = "https://api.pwnedpasswords.com"
    
    def __init__(self, api_key: str, rate_limit_delay: float = 6.5):
        self.api_key = api_key
        self.rate_limit_delay = rate_limit_delay
        self.last_request_time = 0
        self.session = requests.Session()
        self.session.headers.update({
            "hibp-api-key": api_key,
            "User-Agent": "BreachMonitor/1.0",
            "Accept": "application/json"
        })
    
    def _rate_limit(self):
        elapsed = time.time() - self.last_request_time
        if elapsed < self.rate_limit_delay:
            time.sleep(self.rate_limit_delay - elapsed)
        self.last_request_time = time.time()
    
    def _make_request(self, url: str, params: Dict = None) -> Optional[Any]:
        self._rate_limit()
        try:
            response = self.session.get(url, params=params, timeout=30)
            if response.status_code == 200:
                return response.json()
            elif response.status_code == 404:
                return None
            elif response.status_code == 401:
                logger.error("API key de HIBP inválida")
                raise ValueError("API key de HIBP inválida")
            elif response.status_code == 429:
                logger.warning("Rate limit excedido, esperando...")
                retry_after = int(response.headers.get("Retry-After", 60))
                time.sleep(retry_after)
                return self._make_request(url, params)
            else:
                logger.error(f"Error HIBP API: {response.status_code}")
                return None
        except requests.RequestException as e:
            logger.error(f"Error de conexión: {e}")
            return None
    
    def _parse_breach(self, data: Dict) -> BreachInfo:
        return BreachInfo(
            name=data.get("Name", ""),
            title=data.get("Title", ""),
            domain=data.get("Domain", ""),
            breach_date=self._parse_date(data.get("BreachDate")),
            added_date=self._parse_datetime(data.get("AddedDate")),
            modified_date=self._parse_datetime(data.get("ModifiedDate")),
            pwn_count=data.get("PwnCount", 0),
            description=data.get("Description", ""),
            data_classes=data.get("DataClasses", []),
            is_verified=data.get("IsVerified", False),
            is_fabricated=data.get("IsFabricated", False),
            is_sensitive=data.get("IsSensitive", False),
            is_retired=data.get("IsRetired", False),
            is_spam_list=data.get("IsSpamList", False),
            is_malware=data.get("IsMalware", False),
            is_subscription_free=data.get("IsSubscriptionFree", False),
            logo_path=data.get("LogoPath")
        )
    
    def _parse_paste(self, data: Dict) -> PasteInfo:
        return PasteInfo(
            source=data.get("Source", ""),
            id=data.get("Id", ""),
            title=data.get("Title"),
            date=self._parse_datetime(data.get("Date")),
            email_count=data.get("EmailCount", 0)
        )
    
    @staticmethod
    def _parse_date(date_str: Optional[str]) -> Optional[datetime]:
        if not date_str:
            return None
        try:
            return datetime.strptime(date_str, "%Y-%m-%d")
        except ValueError:
            return None
    
    @staticmethod
    def _parse_datetime(dt_str: Optional[str]) -> Optional[datetime]:
        if not dt_str:
            return None
        try:
            if "T" in dt_str:
                return datetime.fromisoformat(dt_str.replace("Z", "+00:00"))
            return datetime.strptime(dt_str, "%Y-%m-%d")
        except ValueError:
            return None
    
    def check_email(self, email: str, include_unverified: bool = True) -> HIBPResult:
        result = HIBPResult(email=email)
        url = f"{self.BASE_URL}/breachedaccount/{email}"
        params = {"truncateResponse": "false"}
        if not include_unverified:
            params["includeUnverified"] = "false"
        try:
            data = self._make_request(url, params)
            if data:
                result.breaches = [self._parse_breach(b) for b in data]
                logger.info(f"Email {email}: {len(result.breaches)} breaches")
        except Exception as e:
            result.error = str(e)
            logger.error(f"Error verificando {email}: {e}")
        return result
    
    def check_email_with_pastes(self, email: str) -> HIBPResult:
        result = self.check_email(email)
        url = f"{self.BASE_URL}/pasteaccount/{email}"
        try:
            data = self._make_request(url)
            if data:
                result.pastes = [self._parse_paste(p) for p in data]
        except Exception as e:
            if not result.error:
                result.error = str(e)
        return result
    
    def get_domain_breaches(self, domain: str) -> List[str]:
        url = f"{self.BASE_URL}/breacheddomain/{domain}"
        try:
            data = self._make_request(url)
            if data:
                return list(data.keys())
            return []
        except Exception as e:
            logger.error(f"Error dominio {domain}: {e}")
            return []
    
    def check_password(self, password: str) -> int:
        sha1_hash = hashlib.sha1(password.encode('utf-8')).hexdigest().upper()
        prefix = sha1_hash[:5]
        suffix = sha1_hash[5:]
        url = f"{self.PASSWORD_API_URL}/range/{prefix}"
        try:
            response = requests.get(url, timeout=10)
            if response.status_code == 200:
                for line in response.text.splitlines():
                    parts = line.split(":")
                    if len(parts) == 2 and parts[0] == suffix:
                        return int(parts[1])
                return 0
            return 0
        except Exception as e:
            logger.error(f"Error verificando contraseña: {e}")
            return 0

def create_hibp_service(api_key: str = None, rate_limit_delay: float = 6.5) -> Optional[HIBPService]:
    if not api_key:
        logger.warning("No se proporcionó API key de HIBP")
        return None
    return HIBPService(api_key, rate_limit_delay)
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - MÓDULO BREACH SOURCES
# ═══════════════════════════════════════════════════════════════════════════════

create_breach_sources_py() {
    log_info "Creando modules/breach_sources.py..."
    cat > "$DIR_OPT/modules/breach_sources.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Additional Breach Sources
Clientes para LeakCheck, Intelligence X y DeHashed
"""

import time
import logging
import base64
from dataclasses import dataclass, field
from datetime import datetime
from typing import List, Optional, Dict, Any
from abc import ABC, abstractmethod
import requests

logger = logging.getLogger(__name__)

@dataclass
class BreachResult:
    source: str
    email: str
    breach_name: str
    breach_date: Optional[datetime] = None
    data_classes: List[str] = field(default_factory=list)
    description: str = ""
    severity: str = "medium"
    is_verified: bool = False
    is_sensitive: bool = False
    metadata: Dict[str, Any] = field(default_factory=dict)
    
    def to_dict(self) -> Dict:
        return {
            "source": self.source, "email": self.email, "breach_name": self.breach_name,
            "breach_date": self.breach_date.isoformat() if self.breach_date else None,
            "data_classes": self.data_classes, "description": self.description,
            "severity": self.severity, "is_verified": self.is_verified,
            "is_sensitive": self.is_sensitive, "metadata": self.metadata
        }

class BaseBreachService(ABC):
    def __init__(self, api_key: str, rate_limit_delay: float = 1.0):
        self.api_key = api_key
        self.rate_limit_delay = rate_limit_delay
        self.last_request_time = 0
        self.session = requests.Session()
    
    def _rate_limit(self):
        elapsed = time.time() - self.last_request_time
        if elapsed < self.rate_limit_delay:
            time.sleep(self.rate_limit_delay - elapsed)
        self.last_request_time = time.time()
    
    @abstractmethod
    def check_email(self, email: str) -> List[BreachResult]: pass
    
    @abstractmethod
    def is_available(self) -> bool: pass
    
    @property
    @abstractmethod
    def source_name(self) -> str: pass

class LeakCheckService(BaseBreachService):
    BASE_URL = "https://leakcheck.io/api/v2"
    
    def __init__(self, api_key: str, rate_limit_delay: float = 1.0):
        super().__init__(api_key, rate_limit_delay)
        self.session.headers.update({"X-API-Key": api_key, "Accept": "application/json"})
    
    @property
    def source_name(self) -> str: return "leakcheck"
    
    def is_available(self) -> bool:
        try:
            response = self.session.get(f"{self.BASE_URL}/limits", timeout=10)
            return response.status_code == 200
        except: return False
    
    def check_email(self, email: str) -> List[BreachResult]:
        self._rate_limit()
        results = []
        try:
            url = f"{self.BASE_URL}/query/{email}"
            response = self.session.get(url, timeout=30)
            if response.status_code == 200:
                data = response.json()
                if data.get("success") and data.get("found"):
                    for source in data.get("sources", []):
                        data_classes, severity = [], "medium"
                        fields = source.get("fields", [])
                        if "password" in fields or "hash" in fields:
                            data_classes.append("Passwords")
                            severity = "critical" if "password" in fields else "high"
                        if "email" in fields: data_classes.append("Email addresses")
                        if "username" in fields: data_classes.append("Usernames")
                        results.append(BreachResult(
                            source=self.source_name, email=email,
                            breach_name=source.get("name", "Unknown"),
                            data_classes=data_classes, severity=severity,
                            is_verified=True, metadata={"fields": fields}
                        ))
        except Exception as e:
            logger.error(f"Error LeakCheck {email}: {e}")
        return results

class IntelXService(BaseBreachService):
    BASE_URL = "https://2.intelx.io"
    
    def __init__(self, api_key: str, rate_limit_delay: float = 1.0):
        super().__init__(api_key, rate_limit_delay)
        self.session.headers.update({"X-Key": api_key, "Accept": "application/json"})
    
    @property
    def source_name(self) -> str: return "intelx"
    
    def is_available(self) -> bool:
        try:
            response = self.session.get(f"{self.BASE_URL}/authenticate/info", timeout=10)
            return response.status_code == 200
        except: return False
    
    def check_email(self, email: str) -> List[BreachResult]:
        self._rate_limit()
        results = []
        try:
            search_data = {"term": email, "maxresults": 100, "media": 0, "target": 1, "timeout": 20}
            response = self.session.post(f"{self.BASE_URL}/phonebook/search", json=search_data, timeout=30)
            if response.status_code == 200:
                search_id = response.json().get("id")
                if search_id:
                    time.sleep(2)
                    result_response = self.session.get(f"{self.BASE_URL}/phonebook/search/result",
                                                       params={"id": search_id, "limit": 100}, timeout=30)
                    if result_response.status_code == 200:
                        for selector in result_response.json().get("selectors", []):
                            results.append(BreachResult(
                                source=self.source_name, email=email,
                                breach_name=f"IntelX-{selector.get('selectortypeh', 'Unknown')}",
                                data_classes=["Email addresses"], severity="medium", is_verified=True
                            ))
        except Exception as e:
            logger.error(f"Error IntelX {email}: {e}")
        return results

class DehashedService(BaseBreachService):
    BASE_URL = "https://api.dehashed.com"
    
    def __init__(self, api_key: str, email: str, rate_limit_delay: float = 1.0):
        super().__init__(api_key, rate_limit_delay)
        self.email = email
        auth_bytes = base64.b64encode(f"{email}:{api_key}".encode()).decode()
        self.session.headers.update({"Authorization": f"Basic {auth_bytes}", "Accept": "application/json"})
    
    @property
    def source_name(self) -> str: return "dehashed"
    
    def is_available(self) -> bool:
        try:
            response = self.session.get(f"{self.BASE_URL}/search", params={"query": "test@test.com", "size": 1}, timeout=10)
            return response.status_code in [200, 400]
        except: return False
    
    def check_email(self, email: str) -> List[BreachResult]:
        self._rate_limit()
        results = []
        try:
            response = self.session.get(f"{self.BASE_URL}/search", params={"query": f"email:{email}", "size": 100}, timeout=30)
            if response.status_code == 200:
                data = response.json()
                if data.get("total", 0) > 0:
                    breaches_by_db = {}
                    for entry in data.get("entries", []):
                        db_name = entry.get("database_name", "Unknown")
                        if db_name not in breaches_by_db:
                            breaches_by_db[db_name] = {"count": 0, "data_classes": set(), "has_password": False}
                        breaches_by_db[db_name]["count"] += 1
                        if entry.get("password") or entry.get("hashed_password"):
                            breaches_by_db[db_name]["data_classes"].add("Passwords")
                            breaches_by_db[db_name]["has_password"] = True
                        if entry.get("email"): breaches_by_db[db_name]["data_classes"].add("Email addresses")
                    for db_name, info in breaches_by_db.items():
                        results.append(BreachResult(
                            source=self.source_name, email=email, breach_name=db_name,
                            data_classes=list(info["data_classes"]),
                            severity="critical" if info["has_password"] else "medium",
                            is_verified=True, is_sensitive=info["has_password"]
                        ))
        except Exception as e:
            logger.error(f"Error DeHashed {email}: {e}")
        return results

class BreachAggregator:
    def __init__(self):
        self.services: Dict[str, BaseBreachService] = {}
    
    def add_service(self, service: BaseBreachService):
        self.services[service.source_name] = service
    
    def check_email(self, email: str, sources: List[str] = None) -> List[BreachResult]:
        all_results = []
        services_to_check = {name: svc for name, svc in self.services.items() if not sources or name in sources}
        for name, service in services_to_check.items():
            try:
                all_results.extend(service.check_email(email))
            except Exception as e:
                logger.error(f"Error en {name}: {e}")
        return all_results

def create_breach_aggregator(config) -> BreachAggregator:
    aggregator = BreachAggregator()
    if config.sources.leakcheck.enabled and config.sources.leakcheck.api_key:
        aggregator.add_service(LeakCheckService(config.sources.leakcheck.api_key))
    if config.sources.intelx.enabled and config.sources.intelx.api_key:
        aggregator.add_service(IntelXService(config.sources.intelx.api_key))
    if config.sources.dehashed.enabled and config.sources.dehashed.api_key:
        dehashed_email = config.sources.dehashed.extra.get("email", "")
        if dehashed_email:
            aggregator.add_service(DehashedService(config.sources.dehashed.api_key, dehashed_email))
    return aggregator
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - MÓDULO SCANNER SERVICE
# ═══════════════════════════════════════════════════════════════════════════════

create_scanner_service_py() {
    log_info "Creando modules/scanner_service.py..."
    cat > "$DIR_OPT/modules/scanner_service.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Scanner Service
Orquestador de escaneos de filtraciones
"""

import os
import sys
import logging
from datetime import datetime
from typing import List, Optional, Dict
from dataclasses import dataclass, field

sys.path.insert(0, "/opt/breach-monitor/lib")
sys.path.insert(0, "/opt/breach-monitor/modules")

from config import get_config
from database import (get_db_session, MonitoredAsset, BreachRecord, BreachSource,
                      ScanLog, AssetType, BreachSeverity, AlertStatus, ScanStatus)
from hibp_service import create_hibp_service
from breach_sources import create_breach_aggregator

logger = logging.getLogger(__name__)

@dataclass
class ScanResult:
    asset_id: int
    asset_value: str
    new_breaches: int = 0
    existing_breaches: int = 0
    errors: List[str] = field(default_factory=list)
    breaches_found: List[Dict] = field(default_factory=list)

class ScannerService:
    SEVERITY_DATA_CLASSES = {
        BreachSeverity.CRITICAL: ["Passwords", "Password hints", "Credit cards", "Bank accounts"],
        BreachSeverity.HIGH: ["Password hashes", "Financial data", "Social security numbers"],
        BreachSeverity.MEDIUM: ["Physical addresses", "Phone numbers", "Dates of birth", "Names"],
        BreachSeverity.LOW: ["Email addresses", "Usernames", "Social media profiles"]
    }
    
    def __init__(self, config=None):
        self.config = config or get_config()
        self.hibp_service = None
        self.aggregator = None
        self._init_services()
    
    def _init_services(self):
        if self.config.sources.hibp.enabled and self.config.sources.hibp.api_key:
            self.hibp_service = create_hibp_service(
                self.config.sources.hibp.api_key, self.config.sources.hibp.rate_limit_delay)
        self.aggregator = create_breach_aggregator(self.config)
    
    def determine_severity(self, data_classes: List[str]) -> BreachSeverity:
        for severity, classes in self.SEVERITY_DATA_CLASSES.items():
            for dc in data_classes:
                if dc.lower() in [c.lower() for c in classes]:
                    return severity
        return BreachSeverity.INFO
    
    def _get_or_create_source(self, session, source_name: str) -> BreachSource:
        source = session.query(BreachSource).filter_by(name=source_name).first()
        if not source:
            source = BreachSource(name=source_name, display_name=source_name.title(), is_active=True)
            session.add(source)
            session.flush()
        return source
    
    def _record_exists(self, session, asset_id: int, source_id: int, breach_name: str) -> bool:
        return session.query(BreachRecord).filter_by(
            asset_id=asset_id, source_id=source_id, breach_name=breach_name).first() is not None
    
    def _create_breach_record(self, session, asset, source, breach_name, breach_date,
                              data_classes, description, metadata) -> Optional[BreachRecord]:
        if self._record_exists(session, asset.id, source.id, breach_name):
            existing = session.query(BreachRecord).filter_by(
                asset_id=asset.id, source_id=source.id, breach_name=breach_name).first()
            if existing:
                existing.last_seen_at = datetime.utcnow()
            return None
        severity = self.determine_severity(data_classes)
        record = BreachRecord(
            asset_id=asset.id, source_id=source.id, breach_name=breach_name,
            breach_date=breach_date, breach_description=description, data_classes=data_classes,
            severity=severity, status=AlertStatus.NEW, is_verified=True,
            is_sensitive="Passwords" in data_classes, breach_metadata=metadata)
        session.add(record)
        return record
    
    def scan_email(self, email: str, asset: MonitoredAsset = None) -> ScanResult:
        result = ScanResult(asset_id=asset.id if asset else 0, asset_value=email)
        session = get_db_session()
        try:
            if not asset:
                asset = session.query(MonitoredAsset).filter_by(value=email).first()
                if not asset:
                    asset = MonitoredAsset(value=email, type=AssetType.EMAIL, is_active=True)
                    session.add(asset)
                    session.flush()
                result.asset_id = asset.id
            
            if self.hibp_service:
                try:
                    hibp_result = self.hibp_service.check_email_with_pastes(email)
                    source = self._get_or_create_source(session, "hibp")
                    for breach in hibp_result.breaches:
                        record = self._create_breach_record(
                            session, asset, source, breach.name, breach.breach_date,
                            breach.data_classes, breach.description,
                            {"title": breach.title, "domain": breach.domain, "pwn_count": breach.pwn_count})
                        if record:
                            result.new_breaches += 1
                            result.breaches_found.append({"name": breach.name, "source": "hibp", "severity": record.severity.value})
                        else:
                            result.existing_breaches += 1
                    source.last_check_at = datetime.utcnow()
                    source.total_queries += 1
                except Exception as e:
                    result.errors.append(f"HIBP: {str(e)}")
            
            if self.aggregator.services:
                try:
                    for agg_result in self.aggregator.check_email(email):
                        source = self._get_or_create_source(session, agg_result.source)
                        record = self._create_breach_record(
                            session, asset, source, agg_result.breach_name, agg_result.breach_date,
                            agg_result.data_classes, agg_result.description, agg_result.metadata)
                        if record:
                            result.new_breaches += 1
                        else:
                            result.existing_breaches += 1
                        source.last_check_at = datetime.utcnow()
                        source.total_queries += 1
                except Exception as e:
                    result.errors.append(f"Aggregator: {str(e)}")
            
            asset.last_scanned_at = datetime.utcnow()
            session.commit()
        except Exception as e:
            session.rollback()
            result.errors.append(f"General: {str(e)}")
        finally:
            session.close()
        return result
    
    def run_full_scan(self, triggered_by: str = "manual") -> ScanLog:
        session = get_db_session()
        scan_log = ScanLog(scan_type="full", status=ScanStatus.RUNNING, triggered_by=triggered_by)
        session.add(scan_log)
        session.commit()
        try:
            assets = session.query(MonitoredAsset).filter_by(is_active=True).all()
            scan_log.assets_scanned = len(assets)
            total_breaches, total_new, all_errors = 0, 0, []
            for asset in assets:
                if asset.type == AssetType.EMAIL:
                    result = self.scan_email(asset.value, asset)
                    total_breaches += result.new_breaches + result.existing_breaches
                    total_new += result.new_breaches
                    all_errors.extend(result.errors)
            scan_log.status = ScanStatus.COMPLETED
            scan_log.completed_at = datetime.utcnow()
            scan_log.breaches_found = total_breaches
            scan_log.new_breaches = total_new
            scan_log.errors_count = len(all_errors)
            scan_log.error_details = all_errors[:100]
            scan_log.duration_seconds = (datetime.utcnow() - scan_log.started_at).total_seconds()
            scan_log.scan_summary = {"total_assets": len(assets), "total_breaches": total_breaches,
                                     "new_breaches": total_new, "errors": len(all_errors)}
            session.commit()
        except Exception as e:
            scan_log.status = ScanStatus.FAILED
            scan_log.completed_at = datetime.utcnow()
            scan_log.error_details = [str(e)]
            session.commit()
        finally:
            session.close()
        return scan_log
    
    def quick_check(self, email: str) -> Dict:
        breaches = []
        if self.hibp_service:
            try:
                result = self.hibp_service.check_email(email)
                for breach in result.breaches:
                    breaches.append({
                        "source": "hibp", "name": breach.name, "title": breach.title,
                        "date": breach.breach_date.isoformat() if breach.breach_date else None,
                        "data_classes": breach.data_classes, "severity": self.determine_severity(breach.data_classes).value
                    })
            except Exception as e:
                logger.error(f"Quick check HIBP error: {e}")
        if self.aggregator.services:
            try:
                for result in self.aggregator.check_email(email):
                    breaches.append({
                        "source": result.source, "name": result.breach_name, "title": result.breach_name,
                        "date": result.breach_date.isoformat() if result.breach_date else None,
                        "data_classes": result.data_classes, "severity": result.severity
                    })
            except Exception as e:
                logger.error(f"Quick check aggregator error: {e}")
        return {"email": email, "is_pwned": len(breaches) > 0, "total_breaches": len(breaches),
                "breaches": breaches, "checked_at": datetime.utcnow().isoformat()}

_scanner: Optional[ScannerService] = None

def get_scanner() -> ScannerService:
    global _scanner
    if _scanner is None:
        _scanner = ScannerService()
    return _scanner
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - MÓDULO NOTIFICATION SERVICE
# ═══════════════════════════════════════════════════════════════════════════════

create_notification_service_py() {
    log_info "Creando modules/notification_service.py..."
    cat > "$DIR_OPT/modules/notification_service.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Notification Service
Servicio de notificaciones por email
"""

import os
import sys
import logging
import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from datetime import datetime, timedelta
from typing import List, Optional, Dict

sys.path.insert(0, "/opt/breach-monitor/lib")
sys.path.insert(0, "/opt/breach-monitor/modules")

from config import get_config
from database import (get_db_session, BreachRecord, MonitoredAsset, NotificationLog, BreachSeverity, AlertStatus)

logger = logging.getLogger(__name__)

ALERT_TEMPLATE = """
<!DOCTYPE html>
<html>
<head><meta charset="utf-8"><style>
body {{ font-family: Arial, sans-serif; background: #f5f5f5; padding: 20px; }}
.container {{ max-width: 600px; margin: 0 auto; background: white; border-radius: 8px; overflow: hidden; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }}
.header {{ background: linear-gradient(135deg, #dc3545 0%, #c82333 100%); color: white; padding: 30px; text-align: center; }}
.content {{ padding: 30px; }}
.severity {{ display: inline-block; padding: 4px 12px; border-radius: 4px; font-weight: bold; font-size: 12px; }}
.severity-critical {{ background: #dc3545; color: white; }}
.severity-high {{ background: #fd7e14; color: white; }}
.severity-medium {{ background: #ffc107; color: #333; }}
.breach-card {{ background: #f8f9fa; border-left: 4px solid #dc3545; padding: 15px; margin: 15px 0; }}
.footer {{ background: #f8f9fa; padding: 20px; text-align: center; color: #666; font-size: 12px; }}
</style></head>
<body><div class="container">
<div class="header"><h1>🚨 Alerta de Filtración</h1><div>{subtitle}</div></div>
<div class="content">{breaches_html}
<p style="padding: 15px; background: #fff3cd; border-radius: 4px; color: #856404;">
<strong>⚠️ Acción Recomendada:</strong> Revise las filtraciones y tome medidas.</p>
</div>
<div class="footer">Breach Monitor - {timestamp}</div>
</div></body></html>
"""

class NotificationService:
    def __init__(self, config=None):
        self.config = config or get_config()
    
    def _create_smtp_connection(self):
        email_config = self.config.email
        if email_config.smtp_use_ssl:
            server = smtplib.SMTP_SSL(email_config.smtp_server, email_config.smtp_port)
        else:
            server = smtplib.SMTP(email_config.smtp_server, email_config.smtp_port)
            if email_config.smtp_use_tls:
                server.starttls()
        if email_config.smtp_username and email_config.smtp_password:
            server.login(email_config.smtp_username, email_config.smtp_password)
        return server
    
    def _send_email(self, recipients: List[str], subject: str, html_body: str, notification_type: str = "alert") -> bool:
        if not self.config.email.enabled or not recipients:
            return False
        session = get_db_session()
        notification_log = NotificationLog(notification_type=notification_type, channel="email",
                                           recipients=recipients, subject=subject, status="pending")
        session.add(notification_log)
        session.commit()
        try:
            msg = MIMEMultipart("alternative")
            msg["Subject"] = subject
            msg["From"] = f"{self.config.email.sender_name} <{self.config.email.sender_email}>"
            msg["To"] = ", ".join(recipients)
            msg.attach(MIMEText(html_body, "html", "utf-8"))
            server = self._create_smtp_connection()
            server.sendmail(self.config.email.sender_email, recipients, msg.as_string())
            server.quit()
            notification_log.status = "sent"
            notification_log.sent_at = datetime.utcnow()
            session.commit()
            logger.info(f"Email enviado a {len(recipients)} destinatarios")
            return True
        except Exception as e:
            notification_log.status = "failed"
            notification_log.error_message = str(e)
            session.commit()
            logger.error(f"Error enviando email: {e}")
            return False
        finally:
            session.close()
    
    def send_breach_alert(self, breaches: List[BreachRecord]) -> bool:
        if not breaches:
            return False
        critical_count = sum(1 for b in breaches if b.severity == BreachSeverity.CRITICAL)
        recipients = list(self.config.email.recipients)
        if critical_count > 0:
            recipients.extend(self.config.email.critical_recipients)
        recipients = list(set(recipients))
        
        session = get_db_session()
        breaches_html = ""
        for breach in breaches:
            asset = session.query(MonitoredAsset).get(breach.asset_id)
            breaches_html += f'''<div class="breach-card">
<span class="severity severity-{breach.severity.value}">{breach.severity.value.upper()}</span>
<strong>{breach.breach_name}</strong><br>
Activo: {asset.value if asset else "N/A"}<br>
Datos: {", ".join(breach.data_classes or [])}
</div>'''
        session.close()
        
        html_body = ALERT_TEMPLATE.format(
            subtitle=f"Se detectaron {len(breaches)} nuevas filtraciones",
            breaches_html=breaches_html, timestamp=datetime.now().strftime("%Y-%m-%d %H:%M:%S"))
        
        subject = f"🚨 [{'CRÍTICO' if critical_count else 'ALERTA'}] {len(breaches)} filtraciones detectadas"
        return self._send_email(recipients, subject, html_body, "breach_alert")
    
    def send_daily_summary(self) -> bool:
        session = get_db_session()
        try:
            yesterday = datetime.utcnow() - timedelta(days=1)
            total_assets = session.query(MonitoredAsset).filter_by(is_active=True).count()
            new_breaches = session.query(BreachRecord).filter(BreachRecord.first_seen_at >= yesterday).count()
            critical = session.query(BreachRecord).filter(
                BreachRecord.first_seen_at >= yesterday, BreachRecord.severity == BreachSeverity.CRITICAL).count()
            
            html_body = f"""<html><body style="font-family: Arial;">
            <h2>📊 Resumen Diario - Breach Monitor</h2>
            <p>Activos monitoreados: {total_assets}</p>
            <p>Nuevas filtraciones: {new_breaches}</p>
            <p>Críticas: {critical}</p>
            <p><small>{datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</small></p>
            </body></html>"""
            return self._send_email(self.config.email.recipients,
                                    f"📊 Resumen Diario - {new_breaches} nuevas filtraciones", html_body, "daily_summary")
        finally:
            session.close()
    
    def send_test_notification(self) -> bool:
        html_body = f"""<html><body style="font-family: Arial; padding: 20px;">
        <div style="background: #28a745; color: white; padding: 20px; border-radius: 8px; text-align: center;">
        <h2>✅ Prueba de Notificación Exitosa</h2></div>
        <p>Las notificaciones están configuradas correctamente.</p>
        <p><small>Breach Monitor - {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}</small></p>
        </body></html>"""
        return self._send_email(self.config.email.recipients, "✅ [TEST] Breach Monitor - Prueba", html_body, "test")

_notification_service: Optional[NotificationService] = None

def get_notification_service() -> NotificationService:
    global _notification_service
    if _notification_service is None:
        _notification_service = NotificationService()
    return _notification_service
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - SCRIPT PRINCIPAL BREACH_MONITOR.PY
# ═══════════════════════════════════════════════════════════════════════════════

create_breach_monitor_py() {
    log_info "Creando scripts/breach_monitor.py..."
    cat > "$DIR_VAR/scripts/breach_monitor.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Main Monitor Script
Script principal de monitoreo con scheduler
"""

import os
import sys
import signal
import logging
import argparse
from datetime import datetime, timedelta
from logging.handlers import RotatingFileHandler

sys.path.insert(0, "/opt/breach-monitor/lib")
sys.path.insert(0, "/opt/breach-monitor/modules")

from config import get_config, CONFIG_PATH
from database import get_db_manager, get_db_session, BreachRecord, AlertStatus, BreachSeverity
from scanner_service import get_scanner
from notification_service import get_notification_service

from apscheduler.schedulers.blocking import BlockingScheduler
from apscheduler.triggers.cron import CronTrigger

class BreachMonitor:
    def __init__(self):
        self.config = get_config()
        self.scheduler = BlockingScheduler()
        self.scanner = None
        self.notifier = None
        self.running = False
        self._setup_logging()
        self._init_components()
        signal.signal(signal.SIGTERM, self._handle_shutdown)
        signal.signal(signal.SIGINT, self._handle_shutdown)
    
    def _setup_logging(self):
        log_dir = self.config.logging.log_dir
        os.makedirs(log_dir, exist_ok=True)
        formatter = logging.Formatter('%(asctime)s - %(name)s - %(levelname)s - %(message)s')
        file_handler = RotatingFileHandler(
            os.path.join(log_dir, "breach-monitor.log"),
            maxBytes=self.config.logging.max_size_mb * 1024 * 1024,
            backupCount=self.config.logging.backup_count)
        file_handler.setFormatter(formatter)
        console_handler = logging.StreamHandler()
        console_handler.setFormatter(formatter)
        root_logger = logging.getLogger()
        root_logger.setLevel(getattr(logging, self.config.logging.level))
        root_logger.addHandler(file_handler)
        root_logger.addHandler(console_handler)
        self.logger = logging.getLogger(__name__)
    
    def _init_components(self):
        self.logger.info("Inicializando componentes...")
        db = get_db_manager()
        db.init_db()
        self.scanner = get_scanner()
        self.notifier = get_notification_service()
        self.logger.info("Componentes inicializados")
    
    def _handle_shutdown(self, signum, frame):
        self.logger.info(f"Señal {signum} recibida, apagando...")
        self.running = False
        if self.scheduler.running:
            self.scheduler.shutdown(wait=False)
    
    def _run_scheduled_scan(self):
        self.logger.info("Iniciando escaneo programado...")
        try:
            scan_log = self.scanner.run_full_scan(triggered_by="scheduler")
            self.logger.info(f"Escaneo completado: {scan_log.new_breaches} nuevas filtraciones")
            if scan_log.new_breaches > 0:
                self._notify_new_breaches()
        except Exception as e:
            self.logger.error(f"Error en escaneo: {e}")
    
    def _notify_new_breaches(self):
        session = get_db_session()
        try:
            since = datetime.utcnow() - timedelta(hours=24)
            new_breaches = session.query(BreachRecord).filter(
                BreachRecord.status == AlertStatus.NEW, BreachRecord.first_seen_at >= since).all()
            if new_breaches:
                min_sev = self.config.alerts.min_severity
                sev_order = ["info", "low", "medium", "high", "critical"]
                min_idx = sev_order.index(min_sev)
                filtered = [b for b in new_breaches if sev_order.index(b.severity.value) >= min_idx]
                if filtered:
                    self.notifier.send_breach_alert(filtered)
        finally:
            session.close()
    
    def _setup_scheduler(self):
        if not self.config.scheduler.enabled:
            return
        scan_time = self.config.scheduler.daily_scan_time
        hour, minute = map(int, scan_time.split(":"))
        self.scheduler.add_job(self._run_scheduled_scan, CronTrigger(hour=hour, minute=minute),
                               id="daily_scan", name="Escaneo diario", replace_existing=True)
        self.logger.info(f"Escaneo diario programado: {scan_time}")
        
        if self.config.alerts.daily_summary:
            summary_time = self.config.alerts.daily_summary_time
            s_hour, s_minute = map(int, summary_time.split(":"))
            self.scheduler.add_job(lambda: self.notifier.send_daily_summary(),
                                   CronTrigger(hour=s_hour, minute=s_minute),
                                   id="daily_summary", name="Resumen diario", replace_existing=True)
    
    def run_single_scan(self):
        self.logger.info("Ejecutando escaneo único...")
        self._run_scheduled_scan()
    
    def run(self):
        self.logger.info("=" * 60)
        self.logger.info("Breach Monitor v1.0.0 iniciando...")
        self.logger.info("=" * 60)
        self._setup_scheduler()
        self.running = True
        try:
            self.scheduler.start()
        except (KeyboardInterrupt, SystemExit):
            self.logger.info("Monitor detenido")

def main():
    parser = argparse.ArgumentParser(description="Breach Monitor")
    parser.add_argument("--config", "-c", default=CONFIG_PATH)
    parser.add_argument("--single-scan", "-s", action="store_true")
    parser.add_argument("--test-notifications", "-t", action="store_true")
    args = parser.parse_args()
    
    if args.config != CONFIG_PATH:
        from config import reload_config
        reload_config(args.config)
    
    monitor = BreachMonitor()
    
    if args.test_notifications:
        print("📧 Enviando notificación de prueba...")
        print("✅ OK" if monitor.notifier.send_test_notification() else "❌ Error")
        return
    
    if args.single_scan:
        monitor.run_single_scan()
    else:
        monitor.run()

if __name__ == "__main__":
    main()
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# ARCHIVOS EMBEBIDOS - SCRIPT API BREACH_API.PY
# ═══════════════════════════════════════════════════════════════════════════════

create_breach_api_py() {
    log_info "Creando scripts/breach_api.py..."
    cat > "$DIR_VAR/scripts/breach_api.py" << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - REST API
API REST para consulta y gestión
"""

import os
import sys
import logging
from datetime import datetime, timedelta
from typing import List, Optional
from contextlib import asynccontextmanager

sys.path.insert(0, "/opt/breach-monitor/lib")
sys.path.insert(0, "/opt/breach-monitor/modules")

from fastapi import FastAPI, HTTPException, Depends, Query, BackgroundTasks, Security
from fastapi.middleware.cors import CORSMiddleware
from fastapi.security import APIKeyHeader
from pydantic import BaseModel, EmailStr, Field
import uvicorn

from config import get_config
from database import (get_db_manager, get_db_session, MonitoredAsset, BreachRecord, BreachSource,
                      ScanLog, AssetType, BreachSeverity, AlertStatus, ScanStatus)
from scanner_service import get_scanner
from notification_service import get_notification_service

logger = logging.getLogger(__name__)
config = get_config()

class AssetCreate(BaseModel):
    value: str
    type: str = "email"
    tags: List[str] = []

class AssetResponse(BaseModel):
    id: int
    value: str
    type: str
    is_active: bool
    tags: List[str]
    created_at: datetime
    last_scanned_at: Optional[datetime]
    breach_count: int = 0
    class Config:
        from_attributes = True

class BreachResponse(BaseModel):
    id: int
    asset_value: str
    source_name: str
    breach_name: str
    breach_date: Optional[datetime]
    severity: str
    status: str
    data_classes: List[str]
    first_seen_at: datetime
    class Config:
        from_attributes = True

class QuickScanRequest(BaseModel):
    email: EmailStr

class QuickScanResponse(BaseModel):
    email: str
    is_pwned: bool
    total_breaches: int
    breaches: List[dict]
    checked_at: str

class DashboardStats(BaseModel):
    total_assets: int
    active_assets: int
    total_breaches: int
    new_breaches_24h: int
    critical_breaches: int
    severity_breakdown: dict
    sources_status: List[dict]

@asynccontextmanager
async def lifespan(app: FastAPI):
    logger.info("Iniciando API...")
    db = get_db_manager()
    db.init_db()
    yield
    logger.info("Apagando API...")

app = FastAPI(title="Breach Monitor API", version="1.0.0", lifespan=lifespan,
              docs_url="/docs" if config.api.docs_enabled else None)

app.add_middleware(CORSMiddleware, allow_origins=config.api.cors_origins,
                   allow_credentials=True, allow_methods=["*"], allow_headers=["*"])

api_key_header = APIKeyHeader(name="X-API-Key", auto_error=False)

async def verify_api_key(api_key: str = Security(api_key_header)):
    if config.api.api_key and (not api_key or api_key != config.api.api_key):
        raise HTTPException(status_code=401, detail="API key inválida")
    return api_key

@app.get("/api/v1/health")
async def health():
    return {"status": "healthy", "version": "1.0.0"}

@app.get("/api/v1/assets", response_model=List[AssetResponse])
async def list_assets(page: int = 1, limit: int = 20, _: str = Depends(verify_api_key)):
    session = get_db_session()
    try:
        assets = session.query(MonitoredAsset).offset((page-1)*limit).limit(limit).all()
        return [AssetResponse(id=a.id, value=a.value, type=a.type.value, is_active=a.is_active,
                              tags=a.tags or [], created_at=a.created_at, last_scanned_at=a.last_scanned_at,
                              breach_count=session.query(BreachRecord).filter_by(asset_id=a.id).count())
                for a in assets]
    finally:
        session.close()

@app.post("/api/v1/assets", response_model=AssetResponse)
async def create_asset(asset: AssetCreate, _: str = Depends(verify_api_key)):
    session = get_db_session()
    try:
        if session.query(MonitoredAsset).filter_by(value=asset.value).first():
            raise HTTPException(400, "El activo ya existe")
        new_asset = MonitoredAsset(value=asset.value, type=AssetType(asset.type), tags=asset.tags, is_active=True)
        session.add(new_asset)
        session.commit()
        session.refresh(new_asset)
        return AssetResponse(id=new_asset.id, value=new_asset.value, type=new_asset.type.value,
                             is_active=new_asset.is_active, tags=new_asset.tags or [],
                             created_at=new_asset.created_at, last_scanned_at=new_asset.last_scanned_at, breach_count=0)
    finally:
        session.close()

@app.delete("/api/v1/assets/{asset_id}")
async def delete_asset(asset_id: int, _: str = Depends(verify_api_key)):
    session = get_db_session()
    try:
        asset = session.query(MonitoredAsset).get(asset_id)
        if not asset:
            raise HTTPException(404, "Activo no encontrado")
        session.delete(asset)
        session.commit()
        return {"message": "Eliminado", "id": asset_id}
    finally:
        session.close()

@app.get("/api/v1/breaches", response_model=List[BreachResponse])
async def list_breaches(days: int = 30, page: int = 1, limit: int = 20, _: str = Depends(verify_api_key)):
    session = get_db_session()
    try:
        since = datetime.utcnow() - timedelta(days=days)
        breaches = session.query(BreachRecord).filter(BreachRecord.first_seen_at >= since)\
                          .order_by(BreachRecord.first_seen_at.desc()).offset((page-1)*limit).limit(limit).all()
        return [BreachResponse(id=b.id, asset_value=session.query(MonitoredAsset).get(b.asset_id).value if session.query(MonitoredAsset).get(b.asset_id) else "N/A",
                               source_name=session.query(BreachSource).get(b.source_id).display_name if session.query(BreachSource).get(b.source_id) else "N/A",
                               breach_name=b.breach_name, breach_date=b.breach_date, severity=b.severity.value,
                               status=b.status.value, data_classes=b.data_classes or [], first_seen_at=b.first_seen_at)
                for b in breaches]
    finally:
        session.close()

@app.post("/api/v1/scan")
async def trigger_scan(background_tasks: BackgroundTasks, _: str = Depends(verify_api_key)):
    def run_scan():
        scanner = get_scanner()
        scanner.run_full_scan(triggered_by="api")
    background_tasks.add_task(run_scan)
    return {"message": "Escaneo iniciado"}

@app.post("/api/v1/scan/quick", response_model=QuickScanResponse)
async def quick_scan(request: QuickScanRequest, _: str = Depends(verify_api_key)):
    scanner = get_scanner()
    result = scanner.quick_check(request.email)
    return QuickScanResponse(**result)

@app.get("/api/v1/stats/dashboard", response_model=DashboardStats)
async def get_stats(_: str = Depends(verify_api_key)):
    session = get_db_session()
    try:
        yesterday = datetime.utcnow() - timedelta(days=1)
        total_assets = session.query(MonitoredAsset).count()
        active_assets = session.query(MonitoredAsset).filter_by(is_active=True).count()
        total_breaches = session.query(BreachRecord).count()
        new_24h = session.query(BreachRecord).filter(BreachRecord.first_seen_at >= yesterday).count()
        critical = session.query(BreachRecord).filter_by(severity=BreachSeverity.CRITICAL).count()
        severity_breakdown = {s.value: session.query(BreachRecord).filter_by(severity=s).count() for s in BreachSeverity}
        sources = session.query(BreachSource).all()
        sources_status = [{"name": s.display_name, "is_active": s.is_active, "total_queries": s.total_queries} for s in sources]
        return DashboardStats(total_assets=total_assets, active_assets=active_assets, total_breaches=total_breaches,
                              new_breaches_24h=new_24h, critical_breaches=critical,
                              severity_breakdown=severity_breakdown, sources_status=sources_status)
    finally:
        session.close()

@app.post("/api/v1/notifications/test")
async def test_notification(_: str = Depends(verify_api_key)):
    notifier = get_notification_service()
    if notifier.send_test_notification():
        return {"message": "Notificación enviada"}
    raise HTTPException(500, "Error enviando notificación")

def main():
    logging.basicConfig(level=getattr(logging, config.logging.level))
    uvicorn.run(app, host=config.api.host, port=config.api.port, log_level=config.logging.level.lower())

if __name__ == "__main__":
    main()
ENDOFFILE
}

# ═══════════════════════════════════════════════════════════════════════════════
# CONFIGURACIÓN INTERACTIVA
# ═══════════════════════════════════════════════════════════════════════════════

configure_interactive() {
    log_step "Configuración interactiva"
    
    echo -e "\n${CYAN}Configuración de Breach Monitor${NC}\n"
    
    # API KEYS
    echo -e "${YELLOW}═══ FUENTES DE DATOS ═══${NC}\n"
    
    echo -e "${CYAN}Have I Been Pwned (HIBP)${NC} - Fuente principal"
    echo "  API Key: https://haveibeenpwned.com/API/Key (\$3.50/mes)"
    read -p "  API Key HIBP [Enter para omitir]: " HIBP_API_KEY
    
    echo -e "\n${CYAN}LeakCheck${NC} (opcional) - https://leakcheck.io/"
    read -p "  API Key LeakCheck [Enter para omitir]: " LEAKCHECK_API_KEY
    
    echo -e "\n${CYAN}Intelligence X${NC} (opcional) - https://intelx.io/"
    read -p "  API Key IntelX [Enter para omitir]: " INTELX_API_KEY
    
    echo -e "\n${CYAN}DeHashed${NC} (opcional) - https://dehashed.com/"
    read -p "  API Key DeHashed [Enter para omitir]: " DEHASHED_API_KEY
    [[ -n "$DEHASHED_API_KEY" ]] && read -p "  Email cuenta DeHashed: " DEHASHED_EMAIL
    
    # SCHEDULER
    echo -e "\n${YELLOW}═══ PROGRAMACIÓN ═══${NC}\n"
    read -p "Hora del escaneo diario (HH:MM) [06:00]: " SCAN_TIME
    SCAN_TIME=${SCAN_TIME:-06:00}
    
    # EMAIL
    echo -e "\n${YELLOW}═══ NOTIFICACIONES EMAIL ═══${NC}\n"
    read -p "¿Habilitar notificaciones? [S/n]: " ENABLE_EMAIL
    ENABLE_EMAIL=${ENABLE_EMAIL:-S}
    
    if [[ "$ENABLE_EMAIL" =~ ^[Ss]$ ]]; then
        read -p "Servidor SMTP [smtp.gmail.com]: " SMTP_SERVER
        SMTP_SERVER=${SMTP_SERVER:-smtp.gmail.com}
        read -p "Puerto SMTP [587]: " SMTP_PORT
        SMTP_PORT=${SMTP_PORT:-587}
        read -p "Usuario SMTP: " SMTP_USER
        read -s -p "Contraseña SMTP: " SMTP_PASS
        echo ""
        read -p "Email remitente [breach-monitor@localhost]: " SENDER_EMAIL
        SENDER_EMAIL=${SENDER_EMAIL:-breach-monitor@localhost}
        read -p "Destinatarios (separados por coma): " RECIPIENTS
    fi
    
    # API
    echo -e "\n${YELLOW}═══ API REST ═══${NC}\n"
    read -p "Puerto API [8080]: " API_PORT
    API_PORT=${API_PORT:-8080}
    read -p "API Key (protección, vacío = sin auth): " API_KEY
    
    # ACTIVOS
    echo -e "\n${YELLOW}═══ ACTIVOS A MONITOREAR ═══${NC}\n"
    read -p "Dominios (separados por coma): " DOMAINS
    read -p "Emails (separados por coma): " EMAILS
}

generate_config() {
    log_step "Generando configuración"
    
    cat > "$DIR_ETC/config.ini" << EOF
# BREACH MONITOR v${VERSION} - Configuración
# Generado: $(date '+%Y-%m-%d %H:%M:%S')

[database]
type = sqlite
sqlite_path = ${DIR_VAR}/data/breach_monitor.db

[sources]
hibp_enabled = $([ -n "$HIBP_API_KEY" ] && echo "true" || echo "false")
hibp_api_key = ${HIBP_API_KEY:-}
hibp_api_url = https://haveibeenpwned.com/api/v3
hibp_rate_limit_delay = 6.5
leakcheck_enabled = $([ -n "$LEAKCHECK_API_KEY" ] && echo "true" || echo "false")
leakcheck_api_key = ${LEAKCHECK_API_KEY:-}
leakcheck_api_url = https://leakcheck.io/api/v2
intelx_enabled = $([ -n "$INTELX_API_KEY" ] && echo "true" || echo "false")
intelx_api_key = ${INTELX_API_KEY:-}
intelx_api_url = https://2.intelx.io
dehashed_enabled = $([ -n "$DEHASHED_API_KEY" ] && echo "true" || echo "false")
dehashed_api_key = ${DEHASHED_API_KEY:-}
dehashed_email = ${DEHASHED_EMAIL:-}
dehashed_api_url = https://api.dehashed.com

[scheduler]
enabled = true
daily_scan_time = ${SCAN_TIME}
additional_cron = 
max_retries = 3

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

[security]
system_user = ${APP_USER}
data_retention_days = 365
anonymize_logs = true

[monitored_assets]
domains = ${DOMAINS:-}
emails = ${EMAILS:-}
default_tags = production

[advanced]
http_timeout = 30
api_retries = 3
debug = false
workers = 4
EOF
    
    log_info "✓ Configuración generada"
}

set_permissions() {
    log_step "Configurando permisos"
    
    chown -R "$APP_USER:$APP_GROUP" "$DIR_OPT" "$DIR_VAR" "$DIR_LOG"
    chown -R root:"$APP_GROUP" "$DIR_ETC"
    chmod 755 "$DIR_OPT" "$DIR_VAR" "$DIR_LOG"
    chmod 750 "$DIR_ETC"
    chmod 640 "$DIR_ETC/config.ini"
    chmod 755 "$DIR_VAR/scripts/"*.py 2>/dev/null || true
    chmod 644 "$DIR_OPT/lib/"*.py 2>/dev/null || true
    chmod 644 "$DIR_OPT/modules/"*.py 2>/dev/null || true
    
    log_info "✓ Permisos configurados"
}

configure_logrotate() {
    cat > /etc/logrotate.d/breach-monitor << EOF
${DIR_LOG}/*.log {
    daily
    missingok
    rotate 14
    compress
    notifempty
    create 0640 ${APP_USER} ${APP_GROUP}
}
EOF
    log_info "✓ Logrotate configurado"
}

print_summary() {
    echo -e "\n${GREEN}"
    echo "╔═══════════════════════════════════════════════════════════════════════════════╗"
    echo "║                 ✅ INSTALACIÓN PARTE 1 COMPLETADA                            ║"
    echo "╚═══════════════════════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
    
    echo "Archivos instalados:"
    echo "  • Configuración: $DIR_ETC/config.ini"
    echo "  • Librerías:     $DIR_OPT/lib/"
    echo "  • Módulos:       $DIR_OPT/modules/"
    echo "  • Scripts:       $DIR_VAR/scripts/"
    echo "  • Logs:          $DIR_LOG/"
    echo ""
    echo -e "${YELLOW}SIGUIENTE PASO:${NC}"
    echo ""
    echo -e "  ${GREEN}sudo bash breach_monitor_installer_part2.sh${NC}"
    echo ""
    echo "  La Parte 2 instalará:"
    echo "    • Entorno virtual Python y dependencias"
    echo "    • Comandos administrativos"
    echo "    • Servicios systemd"
    echo "    • Configuración de cron"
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
    
    # Crear todos los archivos embebidos
    log_step "Instalando archivos de aplicación"
    create_config_py
    create_database_py
    create_hibp_service_py
    create_breach_sources_py
    create_scanner_service_py
    create_notification_service_py
    create_breach_monitor_py
    create_breach_api_py
    log_info "✓ Todos los archivos instalados"
    
    configure_interactive
    generate_config
    set_permissions
    configure_logrotate
    print_summary
}

main "$@"
