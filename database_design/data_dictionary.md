# Cyber Sense Data Dictionary

Database: `cyber_sense`. Engine: InnoDB. Character set: `utf8mb4`.

`Key` uses PK for a primary key, FK for a foreign key, and UK for a unique key. A blank key means the column is not a key.

`email_active` and `phone_active` exist only in this MySQL translation. PostgreSQL enforces the same rule with partial unique indexes and does not store those two columns.

`finding_codes`, `security_scans`, and `scan_findings` are proposed. Every other table corresponds to a table in the current PostgreSQL schema.

| Table | Column | Data Type | Key | Description |
| --- | --- | --- | --- | --- |
| users | id | CHAR(36) | PK | UUID of the account. Assigned by the application. |
| users | full_name | VARCHAR(80) |  | Display name, 2 to 80 characters in the API. |
| users | email | VARCHAR(255) |  | Sign-in email, stored in lower case. |
| users | country_code | VARCHAR(8) |  | Dial code including the plus sign, such as +968. |
| users | phone_national | VARCHAR(20) |  | National number, digits only, length 7 to 12. |
| users | phone_e164 | VARCHAR(20) |  | Full number in E.164 form. |
| users | password_hash | TEXT |  | Argon2id hash of the password. The password is not stored. |
| users | is_active | BOOLEAN |  | Whether the account may sign in. Default true. |
| users | is_banned | BOOLEAN |  | Whether an administrator has banned the account. Default false. |
| users | is_verified | BOOLEAN |  | True after the signup OTP succeeds. Default false. |
| users | created_at | DATETIME(6) |  | UTC time when the row was created. |
| users | updated_at | DATETIME(6) |  | UTC time of the last profile or access change. |
| users | last_login_at | DATETIME(6) |  | UTC time of the last successful sign-in. Null if the account has not signed in. |
| users | deleted_at | DATETIME(6) |  | UTC soft-delete time. Null while the account is retained. |
| users | email_active | VARCHAR(255) | UK | Generated copy of email while deleted_at is null. Used for the active-email unique constraint. |
| users | phone_active | VARCHAR(20) | UK | Generated copy of phone_e164 while deleted_at is null. Used for the active-phone unique constraint. |
| roles | id | CHAR(36) | PK | UUID of the role. |
| roles | name | VARCHAR(40) | UK | Role name. The API uses user and admin. |
| roles | description | VARCHAR(200) |  | Short description. The seed value is the role name plus the word access. |
| permissions | id | CHAR(36) | PK | UUID of the permission. |
| permissions | code | VARCHAR(80) | UK | Permission code checked by the API, such as users.read. |
| permissions | description | VARCHAR(200) |  | Short description. The seed value is the same as the code. |
| user_roles | user_id | CHAR(36) | PK, FK | Account that receives the role. References users.id. |
| user_roles | role_id | CHAR(36) | PK, FK | Role assigned to the account. References roles.id. |
| user_roles | assigned_at | DATETIME(6) |  | UTC time when this role link was created. |
| role_permissions | role_id | CHAR(36) | PK, FK | Role that receives the permission. References roles.id. |
| role_permissions | permission_id | CHAR(36) | PK, FK | Permission granted to the role. References permissions.id. |
| otp_verifications | id | CHAR(36) | PK | UUID of the WhatsApp OTP challenge. Returned to the client as challenge_id. |
| otp_verifications | user_id | CHAR(36) | FK | Account the challenge belongs to. Null for signup. References users.id. |
| otp_verifications | phone_e164 | VARCHAR(20) |  | Destination WhatsApp number in E.164 form. |
| otp_verifications | purpose | ENUM('signup','login','reset') |  | Why the code was sent. |
| otp_verifications | code_hash | CHAR(64) |  | HMAC-SHA256 of the six-digit code. The code is not stored. |
| otp_verifications | attempts | INT |  | Failed verification attempts. Default 0. |
| otp_verifications | max_attempts | INT |  | Attempt limit for this challenge. The API currently uses 5. |
| otp_verifications | pending_payload | JSON |  | Signup profile and password hash waiting for verification. Null for login and reset. |
| otp_verifications | created_at | DATETIME(6) |  | UTC time when the row was created. |
| otp_verifications | sent_at | DATETIME(6) |  | UTC time when the sender accepted the code. |
| otp_verifications | expires_at | DATETIME(6) |  | UTC time when the code stops being valid. |
| otp_verifications | consumed_at | DATETIME(6) |  | UTC time when the code was used or replaced. Null while it is still open. |
| user_sessions | id | CHAR(36) | PK | UUID of the refresh-token session. |
| user_sessions | user_id | CHAR(36) | FK | Account that owns the session. References users.id. |
| user_sessions | refresh_token_hash | CHAR(64) | UK | SHA-256 hash of the refresh token. The token is not stored. |
| user_sessions | device_name | VARCHAR(160) |  | Device label sent by the client. Default empty. |
| user_sessions | ip_address | VARCHAR(64) |  | Client IP observed by the API. Default empty. |
| user_sessions | user_agent | VARCHAR(255) |  | User-Agent header, truncated to 255 characters. Default empty. |
| user_sessions | created_at | DATETIME(6) |  | UTC time when the session was opened. |
| user_sessions | last_used_at | DATETIME(6) |  | UTC time when the refresh token was last used. |
| user_sessions | expires_at | DATETIME(6) |  | UTC time when the refresh token expires. |
| user_sessions | revoked_at | DATETIME(6) |  | UTC time when the session was ended. Null while it is open. |
| password_resets | id | CHAR(36) | PK | UUID of the reset record. |
| password_resets | user_id | CHAR(36) | FK | Account whose password will change. References users.id. |
| password_resets | otp_id | CHAR(36) | FK | OTP challenge that authorized the reset. Null if that row is removed. References otp_verifications.id. |
| password_resets | token_hash | CHAR(64) | UK | SHA-256 hash of the reset token. The token is not stored. |
| password_resets | created_at | DATETIME(6) |  | UTC time when the reset was issued. |
| password_resets | expires_at | DATETIME(6) |  | UTC time when the reset token expires. |
| password_resets | completed_at | DATETIME(6) |  | UTC time when the new password was saved. Null until then. |
| login_activities | id | CHAR(36) | PK | UUID of the sign-in attempt. |
| login_activities | user_id | CHAR(36) | FK | Account that matched the email. Null when the email is unknown or the user row is later removed. References users.id. |
| login_activities | email | VARCHAR(255) |  | Email submitted in the sign-in request, stored in lower case. |
| login_activities | success | BOOLEAN |  | True when the password was accepted. |
| login_activities | ip_address | VARCHAR(64) |  | Client IP observed by the API. Default empty. |
| login_activities | device_name | VARCHAR(160) |  | Device label sent by the client. Default empty. |
| login_activities | user_agent | VARCHAR(255) |  | User-Agent header, truncated to 255 characters. Default empty. |
| login_activities | failure_reason | VARCHAR(80) |  | Reason for a failed attempt, such as INVALID_CREDENTIALS, ACCOUNT_BANNED, or ACCOUNT_INACTIVE. Null on success. |
| login_activities | created_at | DATETIME(6) |  | UTC time of the attempt. |
| finding_codes | code | VARCHAR(40) | PK | Finding identifier produced by the on-device scanner. |
| finding_codes | applies_to | ENUM('link','email') |  | Whether the code is produced for a link scan or an email scan. |
| finding_codes | description | VARCHAR(200) |  | Meaning of the code in the current scanner. |
| security_scans | id | CHAR(36) | PK | UUID of one saved scan. Proposed. |
| security_scans | user_id | CHAR(36) | FK | Account that ran the scan. References users.id. Proposed. |
| security_scans | scan_kind | ENUM('link','email') |  | Link check or email check. Proposed. |
| security_scans | preview | VARCHAR(180) |  | Shortened input saved by the phone, at most 160 characters plus an ellipsis. Proposed. |
| security_scans | threat_level | ENUM('low','caution','high') |  | low for no findings, caution for one or two, high for three or more. Proposed. |
| security_scans | created_at | DATETIME(6) |  | UTC time when the scan was saved. Proposed. |
| scan_findings | scan_id | CHAR(36) | PK, FK | Scan that produced the finding. References security_scans.id. Proposed. |
| scan_findings | finding_code | VARCHAR(40) | PK, FK | Finding identifier. References finding_codes.code. Proposed. |
| scan_findings | sort_order | TINYINT UNSIGNED |  | Position of the finding in the scanner output. Default 0. Proposed. |
