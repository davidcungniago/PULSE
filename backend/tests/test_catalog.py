import pytest

from app.api.deps import get_manifest_fetcher, get_osv_client
from app.core.config import get_settings
from app.main import app
from app.models.asset import Asset
from app.models.project import Project
from app.models.user import User
from tests.support import FakeManifestFetcher, FakeOsvClient
from tests.test_follow_ups import auth, report, seed_scan


@pytest.fixture()
def catalog_setup(db_session, demo_user, monkeypatch):
    employee = User(email="employee@example.com", password_hash="hash")
    other = User(email="other@example.com", password_hash="hash")
    db_session.add_all([employee, other])
    db_session.flush()
    manager_project = Project(user_id=demo_user.id, name="Portal IT")
    other_project = Project(user_id=other.id, name="Proyek lain")
    db_session.add_all([manager_project, other_project])
    db_session.flush()

    def build_asset(project, name, host="github.com"):
        return Asset(
            project_id=project.id,
            name=name,
            repository_url=f"https://{host}/example/{name}",
            owner="example",
            repository_name=name,
            is_active=True,
        )

    asset = build_asset(manager_project, "portal")
    unsupported = build_asset(manager_project, "lain", "gitlab.com")
    outsider_asset = build_asset(other_project, "portal-lain")
    db_session.add_all([asset, unsupported, outsider_asset])
    db_session.commit()
    monkeypatch.setenv("IT_REVIEWER_USER_ID", demo_user.id)
    monkeypatch.setenv("CATALOG_MEMBER_USER_IDS", employee.id)
    get_settings.cache_clear()
    return asset, unsupported, outsider_asset, employee, other


def test_catalog_publication_scopes_accounts_and_disables_scan_on_unpublish(
    client, db_session, catalog_setup
):
    asset, unsupported, outsider_asset, employee, other = catalog_setup
    change = {"Published": True}
    employee_headers = auth(employee)
    outsider_headers = auth(other)
    asset_url = f"/api/assets/{asset.id}"
    catalog_url = f"/api/catalog/{asset.id}"

    assert client.get("/api/catalog", headers=employee_headers).json()["Items"] == []
    assert client.put(catalog_url, json=change, headers=employee_headers).status_code == 403
    assert client.put(f"/api/catalog/{outsider_asset.id}", json=change).status_code == 404
    assert client.put(f"/api/catalog/{unsupported.id}", json=change).status_code == 422
    assert (
        client.get(asset_url + "/scan-results/latest", headers=employee_headers).status_code == 404
    )
    assert client.put(catalog_url, json=change).json()["Published"]
    items = client.get("/api/catalog", headers=employee_headers).json()["Items"]
    assert [item["Id"] for item in items] == [asset.id]
    assert "RepositoryUrl" not in items[0]
    assert not client.get("/api/catalog", headers=outsider_headers).json()["CanBrowse"]
    assert client.post(asset_url + "/scan", headers=outsider_headers).status_code == 404
    assert client.get(asset_url + "/scan-results", headers=employee_headers).status_code == 404
    assert client.delete(asset_url, headers=employee_headers).status_code == 404

    fetcher = FakeManifestFetcher(
        manifests={"package.json": '{"dependencies":{"lodash":"4.17.21"}}'}
    )
    app.dependency_overrides[get_manifest_fetcher] = lambda: fetcher
    app.dependency_overrides[get_osv_client] = lambda: FakeOsvClient()
    assert client.post(asset_url + "/scan", headers=employee_headers).status_code == 200
    assert (
        client.get(asset_url + "/scan-results/latest", headers=employee_headers).status_code == 200
    )
    assert client.put(catalog_url, json={"Published": False}).status_code == 200
    assert client.post(asset_url + "/scan", headers=employee_headers).status_code == 404


def test_employee_report_reaches_it_without_sharing_other_report_ids(
    client, db_session, catalog_setup, demo_user
):
    asset, _, _, employee, other = catalog_setup
    assert client.put(f"/api/catalog/{asset.id}", json={"Published": True}).status_code == 200
    scan = seed_scan(db_session, asset)
    employee_report = report(client, asset, scan, auth(employee)).json()
    assert employee_report["Created"] and employee_report["Assigned"]
    assert not employee_report["CanUpdate"]
    assert client.get("/api/follow-ups").json()[0]["Id"] == employee_report["Id"]
    assert client.get("/api/follow-ups", headers=auth(other)).json() == []
    assert (
        client.patch(
            f"/api/follow-ups/{employee_report['Id']}",
            json={"Status": "IN_PROGRESS"},
            headers=auth(employee),
        ).status_code
        == 403
    )
    assert (
        client.patch(
            f"/api/follow-ups/{employee_report['Id']}",
            json={"Status": "IN_PROGRESS"},
            headers=auth(demo_user),
        ).status_code
        == 200
    )
