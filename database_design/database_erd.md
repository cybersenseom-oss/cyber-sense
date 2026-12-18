# Cyber Sense Entity Relationship Diagram

The diagram covers the MySQL 8.0 design in `cyber_sense_database.sql`.

Account entities match the PostgreSQL schema used by FastAPI. `finding_codes`, `security_scans`, and `scan_findings` are proposed tables for scan data that the phone currently stores on the device. They are included so the diagram matches the SQL script. They are not created by the running API.

Primary and foreign key columns are shown. The full column list is in `data_dictionary.md`.

```mermaid
erDiagram
    users ||--o{ user_roles : "has"
    roles ||--o{ user_roles : "assigned to"
    roles ||--o{ role_permissions : "grants"
    permissions ||--o{ role_permissions : "included in"
    users ||--o{ user_sessions : "opens"
    users |o--o{ otp_verifications : "may own"
    users ||--o{ password_resets : "requests"
    otp_verifications |o--o{ password_resets : "may authorize"
    users |o--o{ login_activities : "may match"
    users ||--o{ security_scans : "owns"
    security_scans ||--o{ scan_findings : "contains"
    finding_codes ||--o{ scan_findings : "classifies"

    users {
        char id PK
        varchar email
        varchar phone_e164
        text password_hash
        datetime deleted_at
    }

    roles {
        char id PK
        varchar name UK
    }

    permissions {
        char id PK
        varchar code UK
    }

    user_roles {
        char user_id PK_FK
        char role_id PK_FK
        datetime assigned_at
    }

    role_permissions {
        char role_id PK_FK
        char permission_id PK_FK
    }

    otp_verifications {
        char id PK
        char user_id FK
        varchar phone_e164
        enum purpose
        char code_hash
    }

    user_sessions {
        char id PK
        char user_id FK
        char refresh_token_hash UK
        datetime revoked_at
    }

    password_resets {
        char id PK
        char user_id FK
        char otp_id FK
        char token_hash UK
    }

    login_activities {
        char id PK
        char user_id FK
        varchar email
        boolean success
    }

    finding_codes {
        varchar code PK
        enum applies_to
    }

    security_scans {
        char id PK
        char user_id FK
        enum scan_kind
        enum threat_level
    }

    scan_findings {
        char scan_id PK_FK
        varchar finding_code PK_FK
        tinyint sort_order
    }
```

## Cardinality

| Relationship | Left side | Right side | Why |
| --- | --- | --- | --- |
| users — user_roles | Exactly one user | Zero or more role links | A new user receives one role. The table can hold more than one |
| roles — user_roles | Exactly one role | Zero or more user links | `user` and `admin` are shared by many accounts |
| roles — role_permissions | Exactly one role | Zero or more permission links | Each role has a fixed permission set |
| permissions — role_permissions | Exactly one permission | Zero or more role links | One permission can belong to both roles |
| users — user_sessions | Exactly one user | Zero or more sessions | A session cannot exist without a user |
| users — otp_verifications | Zero or one user | Zero or more challenges | Signup challenges have a null `user_id` |
| users — password_resets | Exactly one user | Zero or more resets | A reset always belongs to an existing user |
| otp_verifications — password_resets | Zero or one challenge | Zero or more resets | `otp_id` may be null |
| users — login_activities | Zero or one user | Zero or more attempts | An unknown email leaves `user_id` null |
| users — security_scans | Exactly one user | Zero or more scans | Proposed. Anonymous device scans are not given a database user |
| security_scans — scan_findings | Exactly one scan | Zero or more findings | A low-level scan can have no finding rows |
| finding_codes — scan_findings | Exactly one code | Zero or more uses | A code remains even if no scan uses it yet |

## Delete behavior

- Removing a user removes that user's role links, sessions, OTP rows, password resets, and proposed scans.
- Removing a user sets `login_activities.user_id` to null. The attempt row stays.
- Removing an OTP row sets `password_resets.otp_id` to null.
- Removing a scan removes its finding rows.
- Removing a finding code is restricted while any scan still uses it.
