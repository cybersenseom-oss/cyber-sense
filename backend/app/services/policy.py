from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.models import PrivacyAcceptance, PrivacyPolicy


def active_version(db: Session) -> str:
    row = db.scalar(select(PrivacyPolicy).where(PrivacyPolicy.is_active.is_(True)).order_by(PrivacyPolicy.effective_at.desc()))
    if row is None:
        return settings.policy_version
    return row.version


def has_consent(db: Session, *, user_id=None, guest_id=None) -> bool:
    version = active_version(db)
    stmt = select(PrivacyAcceptance.id).where(PrivacyAcceptance.policy_version == version, PrivacyAcceptance.accepted.is_(True))
    if user_id is not None:
        stmt = stmt.where(PrivacyAcceptance.user_id == user_id)
    elif guest_id is not None:
        stmt = stmt.where(PrivacyAcceptance.guest_session_id == guest_id)
    else:
        return False
    return db.scalar(stmt) is not None
