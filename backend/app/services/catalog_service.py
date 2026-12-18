from urllib.parse import urlsplit

from sqlalchemy import select
from sqlalchemy.orm import Session, joinedload

from app.core.config import get_settings
from app.models.asset import Asset
from app.models.project import Project


def can_manage(user_id: str) -> bool:
    return user_id == get_settings().it_reviewer_user_id.strip()


def is_member(user_id: str) -> bool:
    settings = get_settings()
    return bool(settings.it_reviewer_user_id.strip()) and user_id in settings.catalog_members


def eligible(asset: Asset) -> bool:
    return asset.is_active and urlsplit(asset.repository_url).hostname == "github.com"


def list_assets(db: Session, user_id: str) -> list[Asset]:
    manager = can_manage(user_id)
    if not manager and not is_member(user_id):
        return []
    statement = (
        select(Asset)
        .join(Asset.project)
        .options(joinedload(Asset.project))
        .where(Project.user_id == get_settings().it_reviewer_user_id.strip())
        .order_by(Project.name, Asset.name, Asset.id)
    )
    if not manager:
        statement = statement.where(Asset.catalog_visible.is_(True))
    return [asset for asset in db.scalars(statement) if eligible(asset)]


def scan_accessible_asset(db: Session, asset_id: str, user_id: str) -> Asset | None:
    asset = db.get(Asset, asset_id)
    if asset is None:
        return None
    if asset.project.user_id == user_id:
        return asset
    if (
        is_member(user_id)
        and asset.project.user_id == get_settings().it_reviewer_user_id.strip()
        and asset.catalog_visible
        and eligible(asset)
    ):
        return asset
    return None
