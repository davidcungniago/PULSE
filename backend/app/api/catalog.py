from fastapi import APIRouter, HTTPException

from app.api.deps import CurrentUser, DbSession
from app.models.asset import Asset
from app.schemas.base import PascalModel
from app.services import catalog_service

router = APIRouter(prefix="/api/catalog", tags=["catalog"])


class VisibilityUpdate(PascalModel):
    published: bool


def item(asset: Asset) -> dict:
    return {
        "Id": asset.id,
        "Name": asset.name,
        "ProjectId": asset.project_id,
        "ProjectName": asset.project.name,
        "LastScannedAt": asset.last_scanned_at,
        "Published": asset.catalog_visible,
    }


@router.get("")
def get_catalog(db: DbSession, user: CurrentUser):
    manager = catalog_service.can_manage(user.id)
    return {
        "CanManage": manager,
        "CanBrowse": manager or catalog_service.is_member(user.id),
        "Items": [item(asset) for asset in catalog_service.list_assets(db, user.id)],
    }


@router.put("/{asset_id}")
def change_visibility(asset_id: str, payload: VisibilityUpdate, db: DbSession, user: CurrentUser):
    if not catalog_service.can_manage(user.id):
        raise HTTPException(403, "Hanya pengelola IT yang dapat mengubah katalog.")
    asset = db.get(Asset, asset_id)
    if asset is None or asset.project.user_id != user.id:
        raise HTTPException(404, "Aplikasi tidak ditemukan.")
    if payload.published and not catalog_service.eligible(asset):
        raise HTTPException(422, "Pilih aset GitHub yang aktif untuk diterbitkan.")
    asset.catalog_visible = payload.published
    db.commit()
    return item(asset)
