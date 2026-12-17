from datetime import datetime, timedelta, timezone

import pytest

from app.core.config import get_settings
from app.models.asset import Asset
from app.models.component import Component
from app.models.project import Project
from app.models.scan_result import ScanResult
from app.models.user import User
from app.models.vulnerability import Vulnerability
from app.services.auth_service import issue_token


@pytest.fixture()
def setup(db_session, demo_user, monkeypatch):
    reviewer = User(email="reviewer@example.com", password_hash="hash")
    outsider = User(email="outsider@example.com", password_hash="hash")
    db_session.add_all([reviewer, outsider])
    project = Project(user_id=demo_user.id, name="Portal")
    db_session.add(project)
    db_session.flush()
    asset = Asset(
        project_id=project.id,
        name="Portal Karyawan",
        repository_url="https://github.com/example/portal",
        owner="example",
        repository_name="portal",
        is_active=True,
    )
    db_session.add(asset)
    db_session.commit()
    monkeypatch.setenv("IT_REVIEWER_USER_ID", reviewer.id)
    get_settings.cache_clear()
    return asset, reviewer, outsider


def seed_scan(db, asset, offset=0, version="1.0.0", vulnerable=True):
    when = datetime(2026, 12, 17, tzinfo=timezone.utc) + timedelta(minutes=offset)
    scan = ScanResult(
        asset_id=asset.id,
        component_count=1,
        critical_vulnerability_count=0,
        started_at=when,
        finished_at=when,
        status="SUCCESS",
    )
    component = Component(
        name="example",
        version=version,
        ecosystem="npm",
        purl=f"pkg:npm/example@{version}",
        license="Tidak diketahui",
    )
    if vulnerable:
        component.vulnerabilities.append(
            Vulnerability(cve_id="CVE-UJI", severity="HIGH", description="Contoh")
        )
    scan.components.append(component)
    db.add(scan)
    db.commit()
    return scan.id


def auth(user):
    return {"Authorization": "Bearer " + issue_token(user.id, get_settings().jwt_secret, 60)}


def report(client, asset, scan_id, headers=None):
    return client.post(
        "/api/follow-ups", json={"AssetId": asset.id, "ScanId": scan_id}, headers=headers
    )


def test_follow_up_deduplicates_after_rescan_and_hands_off_to_reviewer(client, db_session, setup):
    asset, reviewer, outsider = setup
    initial = seed_scan(db_session, asset)
    first = report(client, asset, initial)
    assert first.status_code == 200
    body = first.json()
    assert body["Created"] and body["Assigned"] and not body["CanUpdate"]
    assert body["Findings"] == [{"Name": "example", "Version": "1.0.0", "CveId": "CVE-UJI"}]
    current = seed_scan(db_session, asset, offset=1, version="1.0.1")
    duplicate = report(client, asset, current).json()
    assert duplicate["Id"] == body["Id"] and not duplicate["Created"]
    assert report(client, asset, initial).status_code == 409
    assert report(client, asset, current, auth(outsider)).status_code == 404
    assert client.get("/api/follow-ups", headers=auth(outsider)).json() == []
    assigned = client.get("/api/follow-ups", headers=auth(reviewer)).json()
    assert len(assigned) == 1 and assigned[0]["CanUpdate"]


def test_status_permissions_and_verification(client, db_session, setup):
    asset, reviewer, outsider = setup
    body = report(client, asset, seed_scan(db_session, asset)).json()
    url = f"/api/follow-ups/{body['Id']}"
    reviewer_headers = auth(reviewer)
    assert client.get(url + "/verification", headers=auth(outsider)).status_code == 404
    assert client.patch(url, json={"Status": "IN_PROGRESS"}).status_code == 403
    assert client.patch(url, json={"Status": "DONE"}, headers=reviewer_headers).status_code == 409
    assert (
        client.patch(url, json={"Status": "IN_PROGRESS"}, headers=reviewer_headers).json()["Status"]
        == "IN_PROGRESS"
    )
    assert client.get(url + "/verification").json()["Status"] == "WAITING"
    seed_scan(db_session, asset, offset=1)
    assert client.get(url + "/verification", headers=reviewer_headers).json() == {
        "Status": "STILL_DETECTED",
        "Remaining": 1,
    }
    seed_scan(db_session, asset, offset=2, version="2.0.0", vulnerable=False)
    assert client.get(url + "/verification", headers=reviewer_headers).json() == {
        "Status": "NOT_DETECTED",
        "Remaining": 0,
    }
    assert (
        client.patch(url, json={"Status": "DONE"}, headers=reviewer_headers).json()["Status"]
        == "DONE"
    )


def test_no_report_without_findings_and_local_queue_without_reviewer(
    client, db_session, setup, monkeypatch
):
    asset, _, _ = setup
    monkeypatch.setenv("IT_REVIEWER_USER_ID", "")
    get_settings.cache_clear()
    assert report(client, asset, seed_scan(db_session, asset, vulnerable=False)).status_code == 422
    local = report(client, asset, seed_scan(db_session, asset, offset=1)).json()
    assert not local["Assigned"] and local["CanUpdate"]
