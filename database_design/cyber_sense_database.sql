-- Cyber Sense relational schema for MySQL 8.0.16 or newer.
--
-- This script is a report design. It is not executed by the Flutter
-- application or by the FastAPI backend.
--
-- The running backend creates the account tables in PostgreSQL
-- (backend/alembic/versions/001_initial.py and backend/app/models/entities.py).
-- Tables in the "account" group below are a MySQL translation of that schema.
-- security_scans, finding_codes, and scan_findings are proposed tables for
-- scan records that the mobile app currently keeps only on the device.
--
-- The script does not store passwords, WhatsApp codes, refresh tokens,
-- or reset tokens in recoverable form. Sample hashes are loaded separately
-- from sample_data.sql and are not real secrets.

CREATE DATABASE IF NOT EXISTS cyber_sense
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE cyber_sense;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

DROP TABLE IF EXISTS scan_findings;
DROP TABLE IF EXISTS security_scans;
DROP TABLE IF EXISTS finding_codes;
DROP TABLE IF EXISTS login_activities;
DROP TABLE IF EXISTS password_resets;
DROP TABLE IF EXISTS user_sessions;
DROP TABLE IF EXISTS otp_verifications;
DROP TABLE IF EXISTS role_permissions;
DROP TABLE IF EXISTS user_roles;
DROP TABLE IF EXISTS permissions;
DROP TABLE IF EXISTS roles;
DROP TABLE IF EXISTS users;

SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE users (
  id CHAR(36) NOT NULL,
  full_name VARCHAR(80) NOT NULL,
  email VARCHAR(255) NOT NULL,
  country_code VARCHAR(8) NOT NULL,
  phone_national VARCHAR(20) NOT NULL,
  phone_e164 VARCHAR(20) NOT NULL,
  password_hash TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  is_banned BOOLEAN NOT NULL DEFAULT FALSE,
  is_verified BOOLEAN NOT NULL DEFAULT FALSE,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  updated_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  last_login_at DATETIME(6) NULL,
  deleted_at DATETIME(6) NULL,
  email_active VARCHAR(255)
    GENERATED ALWAYS AS (IF(deleted_at IS NULL, email, NULL)) STORED,
  phone_active VARCHAR(20)
    GENERATED ALWAYS AS (IF(deleted_at IS NULL, phone_e164, NULL)) STORED,
  PRIMARY KEY (id),
  UNIQUE KEY uq_users_email_active (email_active),
  UNIQUE KEY uq_users_phone_active (phone_active),
  KEY ix_users_created_at (created_at),
  CONSTRAINT chk_users_email_lower CHECK (email = LOWER(email)),
  CONSTRAINT chk_users_country_code CHECK (country_code REGEXP '^\\+[0-9]{1,7}$'),
  CONSTRAINT chk_users_phone_national CHECK (phone_national REGEXP '^[0-9]{7,12}$'),
  CONSTRAINT chk_users_phone_e164 CHECK (phone_e164 REGEXP '^\\+[1-9][0-9]{7,14}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE roles (
  id CHAR(36) NOT NULL,
  name VARCHAR(40) NOT NULL,
  description VARCHAR(200) NOT NULL DEFAULT '',
  PRIMARY KEY (id),
  UNIQUE KEY uq_roles_name (name)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE permissions (
  id CHAR(36) NOT NULL,
  code VARCHAR(80) NOT NULL,
  description VARCHAR(200) NOT NULL DEFAULT '',
  PRIMARY KEY (id),
  UNIQUE KEY uq_permissions_code (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_roles (
  user_id CHAR(36) NOT NULL,
  role_id CHAR(36) NOT NULL,
  assigned_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (user_id, role_id),
  KEY ix_user_roles_role (role_id),
  CONSTRAINT fk_user_roles_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_user_roles_role
    FOREIGN KEY (role_id) REFERENCES roles (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE role_permissions (
  role_id CHAR(36) NOT NULL,
  permission_id CHAR(36) NOT NULL,
  PRIMARY KEY (role_id, permission_id),
  KEY ix_role_permissions_permission (permission_id),
  CONSTRAINT fk_role_permissions_role
    FOREIGN KEY (role_id) REFERENCES roles (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_role_permissions_permission
    FOREIGN KEY (permission_id) REFERENCES permissions (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE otp_verifications (
  id CHAR(36) NOT NULL,
  user_id CHAR(36) NULL,
  phone_e164 VARCHAR(20) NOT NULL,
  purpose ENUM('signup', 'login', 'reset') NOT NULL,
  code_hash CHAR(64) NOT NULL,
  attempts INT NOT NULL DEFAULT 0,
  max_attempts INT NOT NULL,
  pending_payload JSON NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  sent_at DATETIME(6) NOT NULL,
  expires_at DATETIME(6) NOT NULL,
  consumed_at DATETIME(6) NULL,
  PRIMARY KEY (id),
  KEY ix_otp_phone_purpose (phone_e164, purpose, created_at),
  KEY ix_otp_user (user_id),
  CONSTRAINT fk_otp_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_otp_phone CHECK (phone_e164 REGEXP '^\\+[1-9][0-9]{7,14}$'),
  CONSTRAINT chk_otp_attempts CHECK (attempts >= 0 AND max_attempts > 0 AND attempts <= max_attempts),
  CONSTRAINT chk_otp_code_hash CHECK (code_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE user_sessions (
  id CHAR(36) NOT NULL,
  user_id CHAR(36) NOT NULL,
  refresh_token_hash CHAR(64) NOT NULL,
  device_name VARCHAR(160) NOT NULL DEFAULT '',
  ip_address VARCHAR(64) NOT NULL DEFAULT '',
  user_agent VARCHAR(255) NOT NULL DEFAULT '',
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  last_used_at DATETIME(6) NOT NULL,
  expires_at DATETIME(6) NOT NULL,
  revoked_at DATETIME(6) NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_sessions_refresh_hash (refresh_token_hash),
  KEY ix_sessions_user (user_id),
  CONSTRAINT fk_sessions_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT chk_sessions_refresh_hash CHECK (refresh_token_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE password_resets (
  id CHAR(36) NOT NULL,
  user_id CHAR(36) NOT NULL,
  otp_id CHAR(36) NULL,
  token_hash CHAR(64) NOT NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  expires_at DATETIME(6) NOT NULL,
  completed_at DATETIME(6) NULL,
  PRIMARY KEY (id),
  UNIQUE KEY uq_password_resets_token (token_hash),
  KEY ix_password_resets_user (user_id),
  KEY ix_password_resets_otp (otp_id),
  CONSTRAINT fk_password_resets_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_password_resets_otp
    FOREIGN KEY (otp_id) REFERENCES otp_verifications (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_password_resets_token CHECK (token_hash REGEXP '^[0-9a-f]{64}$')
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE login_activities (
  id CHAR(36) NOT NULL,
  user_id CHAR(36) NULL,
  email VARCHAR(255) NOT NULL,
  success BOOLEAN NOT NULL,
  ip_address VARCHAR(64) NOT NULL DEFAULT '',
  device_name VARCHAR(160) NOT NULL DEFAULT '',
  user_agent VARCHAR(255) NOT NULL DEFAULT '',
  failure_reason VARCHAR(80) NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  KEY ix_login_activities_user_created (user_id, created_at),
  KEY ix_login_activities_email (email),
  CONSTRAINT fk_login_activities_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE SET NULL ON UPDATE CASCADE,
  CONSTRAINT chk_login_email_lower CHECK (email = LOWER(email))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Proposed reference data. These codes are the finding identifiers already
-- produced by lib/core/scan/threat_scan.dart. They are not stored on the server today.
CREATE TABLE finding_codes (
  code VARCHAR(40) NOT NULL,
  applies_to ENUM('link', 'email') NOT NULL,
  description VARCHAR(200) NOT NULL,
  PRIMARY KEY (code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Proposed scan history. The app stores the same fields in SharedPreferences
-- under the key security_scans_v1, with a device-side limit of 40 records.
CREATE TABLE security_scans (
  id CHAR(36) NOT NULL,
  user_id CHAR(36) NOT NULL,
  scan_kind ENUM('link', 'email') NOT NULL,
  preview VARCHAR(180) NOT NULL,
  threat_level ENUM('low', 'caution', 'high') NOT NULL,
  created_at DATETIME(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
  PRIMARY KEY (id),
  KEY ix_scans_user_created (user_id, created_at),
  KEY ix_scans_kind_level (scan_kind, threat_level),
  CONSTRAINT fk_scans_user
    FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE scan_findings (
  scan_id CHAR(36) NOT NULL,
  finding_code VARCHAR(40) NOT NULL,
  sort_order TINYINT UNSIGNED NOT NULL DEFAULT 0,
  PRIMARY KEY (scan_id, finding_code),
  KEY ix_scan_findings_code (finding_code),
  CONSTRAINT fk_scan_findings_scan
    FOREIGN KEY (scan_id) REFERENCES security_scans (id) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT fk_scan_findings_code
    FOREIGN KEY (finding_code) REFERENCES finding_codes (code) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Roles and permissions seeded by backend/app/services/accounts.py.
-- Fixed identifiers are used so sample_data.sql can attach fictional users.
INSERT INTO roles (id, name, description) VALUES
  ('r1000000-0000-4000-8000-000000000001', 'user', 'user access'),
  ('r1000000-0000-4000-8000-000000000002', 'admin', 'admin access');

INSERT INTO permissions (id, code, description) VALUES
  ('p1000000-0000-4000-8000-000000000001', 'dashboard.view', 'dashboard.view'),
  ('p1000000-0000-4000-8000-000000000002', 'profile.read', 'profile.read'),
  ('p1000000-0000-4000-8000-000000000003', 'profile.update', 'profile.update'),
  ('p1000000-0000-4000-8000-000000000004', 'activity.read', 'activity.read'),
  ('p1000000-0000-4000-8000-000000000005', 'sessions.manage', 'sessions.manage'),
  ('p1000000-0000-4000-8000-000000000006', 'activity.read_all', 'activity.read_all'),
  ('p1000000-0000-4000-8000-000000000007', 'users.read', 'users.read'),
  ('p1000000-0000-4000-8000-000000000008', 'users.update', 'users.update');

INSERT INTO role_permissions (role_id, permission_id) VALUES
  ('r1000000-0000-4000-8000-000000000001', 'p1000000-0000-4000-8000-000000000001'),
  ('r1000000-0000-4000-8000-000000000001', 'p1000000-0000-4000-8000-000000000002'),
  ('r1000000-0000-4000-8000-000000000001', 'p1000000-0000-4000-8000-000000000003'),
  ('r1000000-0000-4000-8000-000000000001', 'p1000000-0000-4000-8000-000000000004'),
  ('r1000000-0000-4000-8000-000000000001', 'p1000000-0000-4000-8000-000000000005'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000001'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000002'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000003'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000004'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000005'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000006'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000007'),
  ('r1000000-0000-4000-8000-000000000002', 'p1000000-0000-4000-8000-000000000008');

-- Vocabulary already emitted by the on-device scanner. Not personal data.
INSERT INTO finding_codes (code, applies_to, description) VALUES
  ('invalidLink', 'link', 'The submitted text is not a usable web address.'),
  ('notHttps', 'link', 'The address uses HTTP instead of HTTPS.'),
  ('ipHost', 'link', 'The host is a numeric IP address.'),
  ('userInfo', 'link', 'The address contains user information before the host.'),
  ('punycode', 'link', 'The host contains a punycode label beginning with xn--.'),
  ('longUrl', 'link', 'The submitted address is longer than 180 characters.'),
  ('manySubdomains', 'link', 'The host contains more than four labels.'),
  ('shortener', 'link', 'The host is a known link-shortening service.'),
  ('suspiciousWords', 'link', 'The address contains account, login, or payment wording.'),
  ('brandMismatch', 'link', 'A known brand appears in a host that is not that brand''s domain.'),
  ('emailUrgency', 'email', 'The message uses urgency or account-suspension language.'),
  ('emailCredentials', 'email', 'The message asks for a password, code, or payment secret.'),
  ('emailThreat', 'email', 'The message threatens closure, a ban, or legal action.'),
  ('emailLink', 'email', 'The message contains a link that itself has suspicious link findings.');
