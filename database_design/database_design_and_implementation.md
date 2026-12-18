# Database Design and Implementation

> **Status:** This folder is a **MySQL 8.0 report translation** of an earlier schema snapshot. The **live** system uses **PostgreSQL + Alembic** (`backend/alembic`, revision `009_gmail_revoke_outbox` and later). Do not treat these MySQL scripts as the production schema.
>
> Live capabilities now also include server-side scans, Gmail OAuth (AES-GCM), threat intel, news/tips, erasure/outbox, and retention — see `backend/app/models` and `backend/docs/`.

## 1. Introduction

Cyber Sense is a mobile cybersecurity application. The phone is a Flutter client. Account and security operations are served by a Python FastAPI application. The running server stores data in PostgreSQL.

This section presents a MySQL 8.0 design for the same *account-era* information. The account tables are a translation of a PostgreSQL schema snapshot. The scan tables in this report were proposed for MySQL; the live API already persists scans in PostgreSQL. The MySQL script has not been connected to FastAPI, and this report does not claim that the running system uses MySQL.

The design was taken from source models and routes available when the report was written. Later features (Gmail OAuth, VirusTotal / Safe Browsing / WHOIS providers, local AI, cybersecurity news, security tips, revoke outbox, retention) exist in the live PostgreSQL schema and are **out of scope for this MySQL translation**.

## 2. Reason for selecting MySQL

The implemented server uses PostgreSQL 16, accessed by SQLAlchemy. PostgreSQL was a suitable choice for the running system because the models use UUID columns, JSONB for the signup payload, time zones on timestamps, and partial unique indexes for soft-deleted accounts.

MySQL 8.0 is specified for this report because it is a widely used relational database, it is supported by MySQL Workbench, and it can represent the same account model with a small set of adaptations. InnoDB provides transactions and foreign keys. `utf8mb4` stores both English and Arabic text. MySQL 8.0 provides a JSON type for the signup payload, `CHECK` constraints from version 8.0.16, and generated columns that replace PostgreSQL's partial unique indexes.

The adaptation does not change the application's behavior. It records how the existing data would be stored if the report database is MySQL. Pointing FastAPI at MySQL would require a new database URL, a MySQL driver, and a change from PostgreSQL UUID and JSONB types. That change is outside this design and has not been made.

## 3. Database architecture

The database is named `cyber_sense`. Every table uses InnoDB and `utf8mb4_unicode_ci`.

The architecture has two groups.

The account group is operational in PostgreSQL today. It contains `users`, `roles`, `permissions`, `user_roles`, `role_permissions`, `otp_verifications`, `user_sessions`, `password_resets`, and `login_activities`. These tables support registration, WhatsApp OTP verification, sign-in, password reset, refresh sessions, login history, and administrator control of accounts.

The scan group in this MySQL report is historical. Live PostgreSQL already has `security_scans` (and related Gmail/intel tables) served by FastAPI. Creating the MySQL tables in this folder does not by itself connect FastAPI to MySQL.

Identifiers are UUID strings in `CHAR(36)`, which matches the identifiers the API already returns. Timestamps are `DATETIME(6)` interpreted as UTC. MySQL does not store a time zone inside `DATETIME`, whereas PostgreSQL uses `timestamptz`. The application already writes UTC timestamps, so the meaning of the values stays the same.

Language and theme preferences remain on the device. They are not user records in the database. Access tokens are signed JSON Web Tokens and are not stored in a table. The phone keeps its tokens in secure storage.

## 4. Description of the main tables

`users` holds the account: name, lower-case email, dial code, national number, E.164 phone, Argon2id password hash, and the flags for active, banned, and verified. Deletion sets `deleted_at` rather than removing the row. Generated columns `email_active` and `phone_active` keep email and phone unique among accounts that have not been deleted. This is the MySQL form of the partial unique indexes in PostgreSQL.

`roles` and `permissions` hold the two roles, `user` and `admin`, and the eight permission codes the API checks. `user_roles` and `role_permissions` connect them. An administrator can read and update users and can read every login activity. A normal user can view the dashboard, read and update their own profile, read their own activity, and manage their own sessions. The service does not let a person change their own role or ban state.

`otp_verifications` is one WhatsApp challenge. The purpose is signup, login, or reset. The six-digit code is stored only as an HMAC-SHA256 hash. Signup details, including the password hash, wait in `pending_payload` until the code is accepted. Login and reset challenges point at an existing user. A signup challenge does not, because the user row is created only after the code is verified.

`user_sessions` is one signed-in device. The refresh token is stored as a SHA-256 hash. Revoking a session, banning the user, or deactivating the user sets `revoked_at` in the current API.

`password_resets` is the short-lived token issued after a reset code is verified. The token is stored as a SHA-256 hash and is linked to the user and, when still available, to the OTP row that authorized it.

`login_activities` is one sign-in attempt. A failure for an unknown email is kept with a null user id. The recorded reasons in the current code are invalid credentials, a banned account, and an inactive account.

`security_scans` is one proposed link check or email check. It stores a shortened preview, the kind of scan, and one threat level. `scan_findings` stores the finding codes attached to that scan. `finding_codes` lists the fourteen codes the current scanner can emit. A low result has no finding rows. One or two findings are caution. Three or more are high. That is the rule in `ThreatScan`.

## 5. Relationships between tables

A user has zero or one role link in normal use, although the link table can store more than one role. Each role has many permissions, and each permission can belong to more than one role. These are many-to-many relationships.

A user has many sessions, many password resets, and, in the proposed design, many scans. A scan has many findings, and each finding references one code. These are one-to-many relationships.

An OTP challenge has a user only when the account already exists. A login activity has a user only when the submitted email matched an account. A password reset may retain a link to the OTP row, and that link is cleared if the OTP row is removed. These relationships are optional on the parent side.

There is no separate profile table. The fields returned by the profile API already belong to `users`, so a one-to-one profile table would duplicate them.

Deleting a user removes dependent role links, sessions, OTP rows, resets, and proposed scans. Login history is kept, with the user id set to null, so an audit row is not destroyed by account removal.

## 6. Database security and data protection

The application is an account system for a cybersecurity product, so the database stores proof of a secret rather than the secret.

Passwords are hashed with Argon2id before they are written. This applies both to `users.password_hash` and to the temporary signup object in `pending_payload`. The database never receives the password as plain text.

WhatsApp verification codes are hashed with HMAC-SHA256 and a server pepper. The pepper is an environment setting. It is not a column. Refresh tokens and password-reset tokens are hashed with SHA-256. The raw token is returned to the client once. The access token is not stored on the server.

The design does not store Gmail passwords, OAuth access tokens, or OAuth refresh tokens. Google sign-in is not configured in the client, and the server has no OAuth account flow. WhatsApp Cloud API credentials, the JWT signing secret, and the OTP pepper remain in the server environment.

Scan storage is deliberately small. The proposed preview column follows the phone, which keeps at most 160 characters of the submitted text. The design does not add a column for a full email body, mailbox contents, or an external scanner response. The current scanner is a local heuristic. It does not call VirusTotal, Safe Browsing, or URLhaus, so there is no result payload from those services to store.

Access control is relational. An administrator is a user whose role includes `users.read` and `users.update`. The API enforces those permissions on each request. Soft deletion, banning, and deactivation also revoke open sessions.

The sample script uses fictional people at `example.com` and placeholder hash strings. Those hashes are not derived from real passwords and cannot be used to sign in.

## 7. How the Flutter application communicates with FastAPI and MySQL

In the default Flutter configuration, `USE_MOCK` is true. Accounts and the development OTP stay on the phone. No server database is contacted.

When the application is started with `USE_MOCK=false` and an API base URL, the phone sends JSON over HTTP to FastAPI routes under `/api/v1`. Registration, sign-in, OTP verification, resend, forgot password, reset password, token refresh, logout, profile, sessions, activity, and user administration each have a route. FastAPI validates the body, then `AccountService` reads and writes the PostgreSQL database through SQLAlchemy. Passwords and codes are hashed before the write. A successful login or signup OTP returns a short-lived access token and a refresh token. Later requests send the access token. The server checks the token, loads the user and role, and checks the required permission.

MySQL is not on this path. The design script can be imported into MySQL Workbench for the report and for inspection of the model. Until the backend driver and models are changed, FastAPI will continue to open PostgreSQL. The scan screens also stay on the device: the phone runs `ThreatScan`, saves a `ScanRecord` locally, and does not post that record to the API.

The communication path that exists today is therefore:

Flutter account screen, HTTP JSON, FastAPI, SQLAlchemy, PostgreSQL.

The scan path that exists today is:

Flutter scan screen, local `ThreatScan` rules, SharedPreferences.

The MySQL schema documents the first path in MySQL types and proposes tables for the second path. It does not replace either path.
