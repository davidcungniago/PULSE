from sqlalchemy import or_, select, update
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.models.asset import Asset
from app.models.follow_up import FollowUp
from app.models.project import Project
from app.models.scan_result import ScanResult
from app.models.user import User
from app.services.follow_up_rules import fingerprint, next_status, verify
from app.services.scan_service import get_latest_scan


class FollowUpError(Exception):
    def __init__(self, status: int, message: str):
        super().__init__(message)
        self.status = status


def findings(scan: ScanResult) -> list[dict[str, str]]:
    return [
        {
            "ecosystem": component.ecosystem,
            "name": component.name,
            "version": component.version,
            "cve_id": vulnerability.cve_id,
        }
        for component in scan.components
        for vulnerability in component.vulnerabilities
    ]


def visible_to(user_id: str):
    return or_(FollowUp.reporter_id == user_id, FollowUp.reviewer_id == user_id)


def may_update(report: FollowUp, user_id: str) -> bool:
    return (report.reviewer_id or report.reporter_id) == user_id


def list_reports(db: Session, user_id: str) -> list[FollowUp]:
    return list(
        db.scalars(
            select(FollowUp)
            .where(visible_to(user_id))
            .order_by(FollowUp.created_at.desc(), FollowUp.id)
        )
    )


def get_report(db: Session, user_id: str, report_id: str) -> FollowUp:
    report = db.scalar(select(FollowUp).where(FollowUp.id == report_id, visible_to(user_id)))
    if report is None:
        raise FollowUpError(404, "Laporan tidak ditemukan.")
    return report


def create_report(
    db: Session, user_id: str, asset_id: str, scan_id: str, reviewer_id: str
) -> tuple[FollowUp, bool]:
    asset = db.scalar(
        select(Asset)
        .join(Project, Asset.project_id == Project.id)
        .where(Asset.id == asset_id, Project.user_id == user_id)
    )
    if asset is None:
        raise FollowUpError(404, "Aset tidak ditemukan.")
    scan = get_latest_scan(db, asset)
    if scan is None or scan.id != scan_id:
        raise FollowUpError(409, "Muat ulang hasil pemindaian terbaru sebelum melapor.")
    snapshot = findings(scan)
    if not snapshot:
        raise FollowUpError(422, "Hasil ini tidak memiliki temuan untuk dilaporkan.")
    digest = fingerprint(snapshot)
    existing_query = select(FollowUp).where(
        FollowUp.asset_id == asset.id, FollowUp.fingerprint == digest
    )
    existing = db.scalar(existing_query)
    if existing is not None:
        return existing, False
    assigned = reviewer_id.strip() or None
    if assigned is not None and db.get(User, assigned) is None:
        raise FollowUpError(503, "Akun peninjau IT belum tersedia. Hubungi pengelola Pulse.")
    report = FollowUp(
        asset_id=asset.id,
        reporter_id=user_id,
        reviewer_id=assigned,
        scan_id=scan.id,
        fingerprint=digest,
        findings=snapshot,
    )
    db.add(report)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        existing = db.scalar(existing_query)
        if existing is None:
            raise
        return existing, False
    return report, True


def change_status(db: Session, report: FollowUp, user_id: str, status: str) -> None:
    if not may_update(report, user_id):
        raise FollowUpError(403, "Hanya peninjau IT yang dapat mengubah status laporan.")
    if status == report.status:
        return
    if status != next_status(report.status):
        raise FollowUpError(409, "Perubahan status tidak sesuai urutan.")
    updated = db.execute(
        update(FollowUp)
        .where(FollowUp.id == report.id, FollowUp.status == report.status)
        .values(status=status)
    )
    if updated.rowcount != 1:
        db.rollback()
        raise FollowUpError(409, "Status sudah berubah. Muat ulang laporan.")
    db.commit()


def verification(db: Session, report: FollowUp):
    asset = db.get(Asset, report.asset_id)
    latest = get_latest_scan(db, asset)
    if latest is None or latest.id == report.scan_id:
        return "WAITING", 0
    return verify(report.findings, findings(latest), latest.component_count)
