-- Dummy rows for the Cyber Sense MySQL design.
-- Run database_design/cyber_sense_database.sql first.
--
-- These rows are fictional. They are not the application's demo accounts.
-- password_hash, code_hash, refresh_token_hash, and token_hash are placeholders.
-- They are not Argon2 hashes of real passwords and they are not token secrets.
-- No OAuth token, Gmail credential, or API key is included.

USE cyber_sense;

SET NAMES utf8mb4;

START TRANSACTION;

DELETE FROM scan_findings
WHERE scan_id IN (
  'sc100000-0000-4000-8000-000000000001',
  'sc100000-0000-4000-8000-000000000002'
);

DELETE FROM security_scans
WHERE id IN (
  'sc100000-0000-4000-8000-000000000001',
  'sc100000-0000-4000-8000-000000000002'
);

DELETE FROM login_activities
WHERE id IN (
  'la100000-0000-4000-8000-000000000001',
  'la100000-0000-4000-8000-000000000002'
);

DELETE FROM password_resets
WHERE id = 'pr100000-0000-4000-8000-000000000001';

DELETE FROM user_sessions
WHERE id IN (
  'ss100000-0000-4000-8000-000000000001',
  'ss100000-0000-4000-8000-000000000002'
);

DELETE FROM otp_verifications
WHERE id IN (
  'ot100000-0000-4000-8000-000000000001',
  'ot100000-0000-4000-8000-000000000002'
);

DELETE FROM user_roles
WHERE user_id IN (
  'u1000000-0000-4000-8000-000000000001',
  'u1000000-0000-4000-8000-000000000002',
  'u1000000-0000-4000-8000-000000000003'
);

DELETE FROM users
WHERE id IN (
  'u1000000-0000-4000-8000-000000000001',
  'u1000000-0000-4000-8000-000000000002',
  'u1000000-0000-4000-8000-000000000003'
);

INSERT INTO users (
  id, full_name, email, country_code, phone_national, phone_e164,
  password_hash, is_active, is_banned, is_verified,
  created_at, updated_at, last_login_at, deleted_at
) VALUES
  (
    'u1000000-0000-4000-8000-000000000001',
    'Amina Al Harthy',
    'amina.alharthy@example.com',
    '+968',
    '91230001',
    '+96891230001',
    '$argon2id$v=19$m=65536,t=3,p=4$bm90YXJlYWxzYWx0$bm90YXJlYWxoYXNoLWFkbWlu',
    TRUE, FALSE, TRUE,
    '2026-10-01 08:00:00.000000',
    '2026-10-20 09:15:00.000000',
    '2026-10-20 09:15:00.000000',
    NULL
  ),
  (
    'u1000000-0000-4000-8000-000000000002',
    'Yusuf Al Balushi',
    'yusuf.balushi@example.com',
    '+968',
    '71230002',
    '+96871230002',
    '$argon2id$v=19$m=65536,t=3,p=4$bm90YXJlYWxzYWx0$bm90YXJlYWxoYXNoLXVzZXI',
    TRUE, FALSE, TRUE,
    '2026-10-02 10:30:00.000000',
    '2026-10-21 14:05:00.000000',
    '2026-10-21 14:05:00.000000',
    NULL
  ),
  (
    'u1000000-0000-4000-8000-000000000003',
    'Noor Al Lawati',
    'noor.lawati@example.com',
    '+968',
    '91230003',
    '+96891230003',
    '$argon2id$v=19$m=65536,t=3,p=4$bm90YXJlYWxzYWx0$bm90YXJlYWxoYXNoLWJhbg',
    FALSE, TRUE, TRUE,
    '2026-10-03 11:00:00.000000',
    '2026-10-18 16:40:00.000000',
    NULL,
    NULL
  );

INSERT INTO user_roles (user_id, role_id, assigned_at) VALUES
  ('u1000000-0000-4000-8000-000000000001', 'r1000000-0000-4000-8000-000000000002', '2026-10-01 08:00:00.000000'),
  ('u1000000-0000-4000-8000-000000000002', 'r1000000-0000-4000-8000-000000000001', '2026-10-02 10:30:00.000000'),
  ('u1000000-0000-4000-8000-000000000003', 'r1000000-0000-4000-8000-000000000001', '2026-10-03 11:00:00.000000');

INSERT INTO otp_verifications (
  id, user_id, phone_e164, purpose, code_hash, attempts, max_attempts,
  pending_payload, created_at, sent_at, expires_at, consumed_at
) VALUES
  (
    'ot100000-0000-4000-8000-000000000001',
    'u1000000-0000-4000-8000-000000000002',
    '+96871230002',
    'login',
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    0, 5,
    NULL,
    '2026-10-21 14:04:00.000000',
    '2026-10-21 14:04:00.000000',
    '2026-10-21 14:09:00.000000',
    '2026-10-21 14:05:00.000000'
  ),
  (
    'ot100000-0000-4000-8000-000000000002',
    NULL,
    '+96891239999',
    'signup',
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
    1, 5,
    JSON_OBJECT(
      'full_name', 'Sample Applicant',
      'email', 'sample.applicant@example.com',
      'country_code', '+968',
      'phone_national', '91239999',
      'phone_e164', '+96891239999',
      'password_hash', '$argon2id$v=19$m=65536,t=3,p=4$bm90YXJlYWxzYWx0$bm90YXJlYWxoYXNoLXBlbmRpbmc'
    ),
    '2026-10-22 09:00:00.000000',
    '2026-10-22 09:00:00.000000',
    '2026-10-22 09:05:00.000000',
    NULL
  );

INSERT INTO user_sessions (
  id, user_id, refresh_token_hash, device_name, ip_address, user_agent,
  created_at, last_used_at, expires_at, revoked_at
) VALUES
  (
    'ss100000-0000-4000-8000-000000000001',
    'u1000000-0000-4000-8000-000000000002',
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
    'iPhone 15',
    '192.0.2.15',
    'CyberSense/1.0 (sample)',
    '2026-10-21 14:05:00.000000',
    '2026-10-21 15:10:00.000000',
    '2026-11-20 14:05:00.000000',
    NULL
  ),
  (
    'ss100000-0000-4000-8000-000000000002',
    'u1000000-0000-4000-8000-000000000001',
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
    'Office desktop',
    '192.0.2.20',
    'CyberSense/1.0 (sample)',
    '2026-10-12 08:00:00.000000',
    '2026-10-12 08:20:00.000000',
    '2026-11-11 08:00:00.000000',
    '2026-10-12 08:25:00.000000'
  );

INSERT INTO password_resets (
  id, user_id, otp_id, token_hash, created_at, expires_at, completed_at
) VALUES (
  'pr100000-0000-4000-8000-000000000001',
  'u1000000-0000-4000-8000-000000000002',
  NULL,
  'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
  '2026-10-19 12:00:00.000000',
  '2026-10-19 12:10:00.000000',
  '2026-10-19 12:04:00.000000'
);

INSERT INTO login_activities (
  id, user_id, email, success, ip_address, device_name, user_agent, failure_reason, created_at
) VALUES
  (
    'la100000-0000-4000-8000-000000000001',
    'u1000000-0000-4000-8000-000000000002',
    'yusuf.balushi@example.com',
    TRUE,
    '192.0.2.15',
    'iPhone 15',
    'CyberSense/1.0 (sample)',
    NULL,
    '2026-10-21 14:04:10.000000'
  ),
  (
    'la100000-0000-4000-8000-000000000002',
    NULL,
    'unknown.person@example.com',
    FALSE,
    '192.0.2.44',
    'Unknown device',
    'CyberSense/1.0 (sample)',
    'INVALID_CREDENTIALS',
    '2026-10-21 16:12:00.000000'
  );

INSERT INTO security_scans (id, user_id, scan_kind, preview, threat_level, created_at) VALUES
  (
    'sc100000-0000-4000-8000-000000000001',
    'u1000000-0000-4000-8000-000000000002',
    'link',
    'http://paypal.secure-login.example/verify',
    'high',
    '2026-10-25 13:20:00.000000'
  ),
  (
    'sc100000-0000-4000-8000-000000000002',
    'u1000000-0000-4000-8000-000000000002',
    'email',
    'Urgent: verify your account password immediately.',
    'caution',
    '2026-10-25 13:28:00.000000'
  );

INSERT INTO scan_findings (scan_id, finding_code, sort_order) VALUES
  ('sc100000-0000-4000-8000-000000000001', 'notHttps', 1),
  ('sc100000-0000-4000-8000-000000000001', 'suspiciousWords', 2),
  ('sc100000-0000-4000-8000-000000000001', 'brandMismatch', 3),
  ('sc100000-0000-4000-8000-000000000002', 'emailUrgency', 1),
  ('sc100000-0000-4000-8000-000000000002', 'emailCredentials', 2);

COMMIT;
