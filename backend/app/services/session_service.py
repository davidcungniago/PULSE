from time import time

from sqlalchemy import delete
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.models.revoked_session import RevokedSession
from app.services.auth_service import SessionClaims


def revoke_session(db: Session, session: SessionClaims) -> None:
    if db.get(RevokedSession, session.session_id) is not None:
        return
    db.execute(delete(RevokedSession).where(RevokedSession.expires_at <= int(time())))
    db.add(RevokedSession(id=session.session_id, expires_at=session.expires_at))
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if db.get(RevokedSession, session.session_id) is None:
            raise
