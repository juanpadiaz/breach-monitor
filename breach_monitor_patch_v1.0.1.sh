#!/bin/bash
# ═══════════════════════════════════════════════════════════════════════════════
# BREACH MONITOR - PARCHE DE CORRECCIÓN v1.0.1
# Corrige: Error de sesión SQLAlchemy y permisos
# ═══════════════════════════════════════════════════════════════════════════════

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo -e "${CYAN}"
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║         BREACH MONITOR - PARCHE v1.0.1                        ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

[[ $EUID -ne 0 ]] && { echo -e "${RED}Ejecutar como root${NC}"; exit 1; }

echo -e "${YELLOW}Aplicando correcciones...${NC}\n"

# ═══════════════════════════════════════════════════════════════════════════════
# 1. Corregir permisos
# ═══════════════════════════════════════════════════════════════════════════════
echo "1. Corrigiendo permisos..."
chown -R breach-monitor:breach-monitor /var/log/breach-monitor/
chown -R breach-monitor:breach-monitor /var/lib/breach-monitor/
chmod -R 755 /var/log/breach-monitor/
chmod -R 755 /var/lib/breach-monitor/
echo -e "   ${GREEN}✓ Permisos corregidos${NC}"

# ═══════════════════════════════════════════════════════════════════════════════
# 2. Corregir scanner_service.py
# ═══════════════════════════════════════════════════════════════════════════════
echo "2. Corrigiendo scanner_service.py..."

cat > /opt/breach-monitor/modules/scanner_service.py << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Scanner Service v1.0.1
Orquestador de escaneos de filtraciones
CORREGIDO: Manejo de sesiones SQLAlchemy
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
            logger.info("HIBP service initialized")
        self.aggregator = create_breach_aggregator(self.config)
        logger.info(f"Aggregator initialized with {len(self.aggregator.services)} services")
    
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
    
    def _create_breach_record(self, session, asset_id, source, breach_name, breach_date,
                              data_classes, description, metadata) -> Optional[BreachRecord]:
        if self._record_exists(session, asset_id, source.id, breach_name):
            existing = session.query(BreachRecord).filter_by(
                asset_id=asset_id, source_id=source.id, breach_name=breach_name).first()
            if existing:
                existing.last_seen_at = datetime.utcnow()
            return None
        severity = self.determine_severity(data_classes)
        record = BreachRecord(
            asset_id=asset_id, source_id=source.id, breach_name=breach_name,
            breach_date=breach_date, breach_description=description, data_classes=data_classes,
            severity=severity, status=AlertStatus.NEW, is_verified=True,
            is_sensitive="Passwords" in data_classes, breach_metadata=metadata)
        session.add(record)
        return record
    
    def scan_email(self, email: str) -> ScanResult:
        """Escanear un email - maneja su propia sesión"""
        result = ScanResult(asset_id=0, asset_value=email)
        session = get_db_session()
        
        try:
            # Obtener o crear asset
            asset = session.query(MonitoredAsset).filter_by(value=email).first()
            if not asset:
                asset = MonitoredAsset(value=email, type=AssetType.EMAIL, is_active=True)
                session.add(asset)
                session.flush()
            
            result.asset_id = asset.id
            asset_id = asset.id  # Guardar el ID para evitar problemas de sesión
            
            # HIBP
            if self.hibp_service:
                try:
                    hibp_result = self.hibp_service.check_email_with_pastes(email)
                    source = self._get_or_create_source(session, "hibp")
                    for breach in hibp_result.breaches:
                        record = self._create_breach_record(
                            session, asset_id, source, breach.name, breach.breach_date,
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
                    logger.error(f"HIBP error for {email}: {e}")
            
            # Otras fuentes
            if self.aggregator.services:
                try:
                    for agg_result in self.aggregator.check_email(email):
                        source = self._get_or_create_source(session, agg_result.source)
                        record = self._create_breach_record(
                            session, asset_id, source, agg_result.breach_name, agg_result.breach_date,
                            agg_result.data_classes, agg_result.description, agg_result.metadata)
                        if record:
                            result.new_breaches += 1
                        else:
                            result.existing_breaches += 1
                        source.last_check_at = datetime.utcnow()
                        source.total_queries += 1
                except Exception as e:
                    result.errors.append(f"Aggregator: {str(e)}")
                    logger.error(f"Aggregator error for {email}: {e}")
            
            # Actualizar timestamp del asset
            asset.last_scanned_at = datetime.utcnow()
            session.commit()
            
        except Exception as e:
            session.rollback()
            result.errors.append(f"General: {str(e)}")
            logger.error(f"Error scanning {email}: {e}")
        finally:
            session.close()
        
        return result
    
    def run_full_scan(self, triggered_by: str = "manual") -> dict:
        """Ejecutar escaneo completo - retorna dict para evitar problemas de sesión"""
        session = get_db_session()
        
        # Crear log de escaneo
        scan_log = ScanLog(scan_type="full", status=ScanStatus.RUNNING, triggered_by=triggered_by)
        session.add(scan_log)
        session.commit()
        scan_log_id = scan_log.id
        session.close()
        
        # Obtener lista de emails a escanear (valores simples, no objetos)
        session = get_db_session()
        assets_data = session.query(MonitoredAsset.id, MonitoredAsset.value, MonitoredAsset.type)\
                             .filter_by(is_active=True).all()
        session.close()
        
        # Escanear cada email (cada scan_email maneja su propia sesión)
        total_breaches = 0
        total_new = 0
        all_errors = []
        
        for asset_id, asset_value, asset_type in assets_data:
            if asset_type == AssetType.EMAIL:
                result = self.scan_email(asset_value)
                total_breaches += result.new_breaches + result.existing_breaches
                total_new += result.new_breaches
                all_errors.extend(result.errors)
        
        # Actualizar log de escaneo
        session = get_db_session()
        scan_log = session.query(ScanLog).get(scan_log_id)
        if scan_log:
            scan_log.status = ScanStatus.COMPLETED
            scan_log.completed_at = datetime.utcnow()
            scan_log.assets_scanned = len(assets_data)
            scan_log.breaches_found = total_breaches
            scan_log.new_breaches = total_new
            scan_log.errors_count = len(all_errors)
            scan_log.error_details = all_errors[:100]
            scan_log.duration_seconds = (datetime.utcnow() - scan_log.started_at).total_seconds()
            scan_log.scan_summary = {
                "total_assets": len(assets_data),
                "total_breaches": total_breaches,
                "new_breaches": total_new,
                "errors": len(all_errors)
            }
            session.commit()
        session.close()
        
        # Retornar diccionario en lugar de objeto SQLAlchemy
        return {
            "id": scan_log_id,
            "status": "completed",
            "assets_scanned": len(assets_data),
            "breaches_found": total_breaches,
            "new_breaches": total_new,
            "errors_count": len(all_errors)
        }
    
    def quick_check(self, email: str) -> Dict:
        """Verificación rápida sin guardar en BD"""
        breaches = []
        
        if self.hibp_service:
            try:
                result = self.hibp_service.check_email(email)
                for breach in result.breaches:
                    breaches.append({
                        "source": "hibp", "name": breach.name, "title": breach.title,
                        "date": breach.breach_date.isoformat() if breach.breach_date else None,
                        "data_classes": breach.data_classes,
                        "severity": self.determine_severity(breach.data_classes).value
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
        
        return {
            "email": email,
            "is_pwned": len(breaches) > 0,
            "total_breaches": len(breaches),
            "breaches": breaches,
            "checked_at": datetime.utcnow().isoformat()
        }

_scanner: Optional[ScannerService] = None

def get_scanner() -> ScannerService:
    global _scanner
    if _scanner is None:
        _scanner = ScannerService()
    return _scanner
ENDOFFILE

echo -e "   ${GREEN}✓ scanner_service.py corregido${NC}"

# ═══════════════════════════════════════════════════════════════════════════════
# 3. Corregir breach_monitor.py (script principal)
# ═══════════════════════════════════════════════════════════════════════════════
echo "3. Corrigiendo breach_monitor.py..."

cat > /var/lib/breach-monitor/scripts/breach_monitor.py << 'ENDOFFILE'
#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Breach Monitor - Main Monitor Script v1.0.1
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
        
        log_file = os.path.join(log_dir, "breach-monitor.log")
        file_handler = RotatingFileHandler(
            log_file,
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
            # run_full_scan ahora retorna un dict
            scan_result = self.scanner.run_full_scan(triggered_by="scheduler")
            self.logger.info(f"Escaneo completado: {scan_result['new_breaches']} nuevas filtraciones")
            
            if scan_result['new_breaches'] > 0:
                self._notify_new_breaches()
        except Exception as e:
            self.logger.error(f"Error en escaneo: {e}")
    
    def _notify_new_breaches(self):
        session = get_db_session()
        try:
            since = datetime.utcnow() - timedelta(hours=24)
            new_breaches = session.query(BreachRecord).filter(
                BreachRecord.status == AlertStatus.NEW,
                BreachRecord.first_seen_at >= since
            ).all()
            
            if new_breaches:
                min_sev = self.config.alerts.min_severity
                sev_order = ["info", "low", "medium", "high", "critical"]
                min_idx = sev_order.index(min_sev)
                filtered = [b for b in new_breaches if sev_order.index(b.severity.value) >= min_idx]
                if filtered:
                    self.notifier.send_breach_alert(filtered)
        except Exception as e:
            self.logger.error(f"Error notifying breaches: {e}")
        finally:
            session.close()
    
    def _setup_scheduler(self):
        if not self.config.scheduler.enabled:
            return
        
        scan_time = self.config.scheduler.daily_scan_time
        hour, minute = map(int, scan_time.split(":"))
        
        self.scheduler.add_job(
            self._run_scheduled_scan,
            CronTrigger(hour=hour, minute=minute),
            id="daily_scan",
            name="Escaneo diario",
            replace_existing=True
        )
        self.logger.info(f"Escaneo diario programado: {scan_time}")
        
        if self.config.alerts.daily_summary:
            summary_time = self.config.alerts.daily_summary_time
            s_hour, s_minute = map(int, summary_time.split(":"))
            self.scheduler.add_job(
                lambda: self.notifier.send_daily_summary(),
                CronTrigger(hour=s_hour, minute=s_minute),
                id="daily_summary",
                name="Resumen diario",
                replace_existing=True
            )
    
    def run_single_scan(self):
        self.logger.info("Ejecutando escaneo único...")
        self._run_scheduled_scan()
    
    def run(self):
        self.logger.info("=" * 60)
        self.logger.info("Breach Monitor v1.0.1 iniciando...")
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
        try:
            result = monitor.notifier.send_test_notification()
            print("✅ OK" if result else "❌ Error - revisa configuración SMTP")
        except Exception as e:
            print(f"❌ Error: {e}")
        return
    
    if args.single_scan:
        monitor.run_single_scan()
    else:
        monitor.run()

if __name__ == "__main__":
    main()
ENDOFFILE

echo -e "   ${GREEN}✓ breach_monitor.py corregido${NC}"

# ═══════════════════════════════════════════════════════════════════════════════
# 4. Reiniciar servicios
# ═══════════════════════════════════════════════════════════════════════════════
echo "4. Reiniciando servicios..."
systemctl restart breach-monitor 2>/dev/null || true
systemctl restart breach-monitor-api 2>/dev/null || true
echo -e "   ${GREEN}✓ Servicios reiniciados${NC}"

echo -e "\n${GREEN}"
echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║              ✅ PARCHE APLICADO EXITOSAMENTE                  ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

echo "Prueba ahora:"
echo "  sudo breach-monitor-admin status"
echo "  sudo breach-monitor-admin scan"
echo "  sudo breach-monitor-admin test-email"
echo ""
