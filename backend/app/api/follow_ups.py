from contextlib import contextmanager

from fastapi import APIRouter, HTTPException
from pydantic import Field

from app.api.deps import CurrentUser, DbSession
from app.core.config import get_settings
from app.models.asset import Asset
from app.models.follow_up import FollowUp
from app.models.project import Project
from app.schemas.base import PascalModel
from app.services import follow_up_service as service
from app.services.follow_up_rules import FollowUpStatus

router = APIRouter(prefix="/api/follow-ups", tags=["follow-up"])


class FollowUpCreate(PascalModel):
    scan_id: str = Field(min_length=1, max_length=36)
    asset_id: str = Field(min_length=1, max_length=36)


class FollowUpUpdate(PascalModel):
    status: FollowUpStatus


@contextmanager
def follow_up_errors():
    try:
        yield
    except service.FollowUpError as exc:
        raise HTTPException(exc.status, str(exc)) from exc


def response(db: DbSession, report: FollowUp, user_id: str) -> dict:
    asset = db.get(Asset, report.asset_id)
    project = db.get(Project, asset.project_id)
    return {
        "Id": report.id,
        "ProjectName": project.name,
        "AssetName": asset.name,
        "Status": report.status,
        "CreatedAt": report.created_at,
        "Assigned": report.reviewer_id is not None,
        "CanUpdate": service.may_update(report, user_id),
        "Findings": [
            {"Name": item["name"], "Version": item["version"], "CveId": item["cve_id"]}
            for item in report.findings
        ],
    }


@router.get("")
def list_reports(db: DbSession, user: CurrentUser):
    return [response(db, report, user.id) for report in service.list_reports(db, user.id)]


@router.post("")
def create_report(payload: FollowUpCreate, db: DbSession, user: CurrentUser):
    with follow_up_errors():
        report, created = service.create_report(
            db, user.id, payload.asset_id, payload.scan_id, get_settings().it_reviewer_user_id
        )
    if user.id not in (report.reporter_id, report.reviewer_id):
        return {"Created": created, "Assigned": report.reviewer_id is not None}
    return {**response(db, report, user.id), "Created": created}


@router.patch("/{report_id}")
def change_status(report_id: str, payload: FollowUpUpdate, db: DbSession, user: CurrentUser):
    with follow_up_errors():
        report = service.get_report(db, user.id, report_id)
        service.change_status(db, report, user.id, payload.status)
    return response(db, report, user.id)


@router.get("/{report_id}/verification")
def verify_report(report_id: str, db: DbSession, user: CurrentUser):
    with follow_up_errors():
        report = service.get_report(db, user.id, report_id)
    status, remaining = service.verification(db, report)
    return {"Status": status, "Remaining": remaining}
