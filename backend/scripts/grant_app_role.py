"""Create the non-superuser application role and grant row access only.

The password is written to backend/.backups and is not printed. This script
does not change DATABASE_URL. Startup still alters the schema, so the running
API must keep the owner role until that startup path is removed.
"""

from pathlib import Path
import os
import secrets
import stat

from sqlalchemy import create_engine, text
from sqlalchemy.engine.url import make_url

from app.core.config import settings


ROLE = "cybersense_app"
BACKUP_DIR = Path(__file__).resolve().parents[1] / ".backups"
PASSWORD_FILE = BACKUP_DIR / "cybersense_app_password.txt"


def _ident(value: str) -> str:
    if not value.replace("_", "").isalnum():
        raise RuntimeError("Refusing an unexpected database identifier")
    return value


def main() -> None:
    BACKUP_DIR.mkdir(mode=0o700, exist_ok=True)
    url = make_url(settings.database_url)
    database = _ident(url.database or "")
    owner_name = _ident(url.username or "")
    owner = create_engine(settings.database_url)
    with owner.connect() as connection:
        exists = connection.execute(text("SELECT 1 FROM pg_roles WHERE rolname = :name"), {"name": ROLE}).first() is not None

    if exists and PASSWORD_FILE.exists():
        password = PASSWORD_FILE.read_text().strip()
        created = False
    elif exists:
        raise RuntimeError("The application role already exists and its local password file is missing")
    else:
        password = secrets.token_hex(24)
        created = True

    if not password or any(character not in "0123456789abcdef" for character in password):
        raise RuntimeError("The application role password is not a hex string")
    if created:
        PASSWORD_FILE.write_text(password + "\n")
        os.chmod(PASSWORD_FILE, stat.S_IRUSR | stat.S_IWUSR)

    autocommit = owner.execution_options(isolation_level="AUTOCOMMIT")
    with autocommit.connect() as connection:
        if not exists:
            connection.execute(text(f"CREATE ROLE {ROLE} WITH NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT LOGIN PASSWORD '{password}'"))
        connection.execute(text(f"GRANT CONNECT ON DATABASE {database} TO {ROLE}"))
        connection.execute(text(f"GRANT USAGE ON SCHEMA public TO {ROLE}"))
        connection.execute(text(f"GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO {ROLE}"))
        connection.execute(text(f"GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO {ROLE}"))
        connection.execute(
            text(
                f"ALTER DEFAULT PRIVILEGES FOR ROLE {owner_name} IN SCHEMA public "
                f"GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO {ROLE}"
            )
        )
        connection.execute(
            text(
                f"ALTER DEFAULT PRIVILEGES FOR ROLE {owner_name} IN SCHEMA public "
                f"GRANT USAGE, SELECT ON SEQUENCES TO {ROLE}"
            )
        )
        connection.execute(text(f"REVOKE INSERT, UPDATE, DELETE ON TABLE alembic_version FROM {ROLE}"))
        connection.execute(text(f"GRANT SELECT ON TABLE alembic_version TO {ROLE}"))

    app_url = make_url(settings.database_url).set(username=ROLE, password=password)
    app = create_engine(app_url)
    with app.connect() as connection:
        users = connection.execute(text("SELECT count(*) FROM users")).scalar()
        denied = False
        try:
            connection.execute(text("CREATE TABLE cybersense_app_should_not_exist (id integer)"))
            connection.commit()
        except Exception:
            connection.rollback()
            denied = True
    print(f"role={ROLE} created={created} users_visible={users} schema_change_denied={denied}")


if __name__ == "__main__":
    main()
