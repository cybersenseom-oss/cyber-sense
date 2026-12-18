"""Phase 8 compliance: OTP defaults and session hardening markers."""

from __future__ import annotations

from app.core.config import Settings
from app.core.security import generate_otp, hash_otp, otp_matches


def test_phase8_settings_field_defaults():
    fields = Settings.model_fields
    assert fields["otp_ttl_seconds"].default == 60
    assert fields["otp_resend_seconds"].default == 0
    assert fields["otp_max_attempts"].default == 3
    assert fields["otp_lockout_seconds"].default == 900
    assert fields["otp_max_resends"].default == 3
    assert fields["otp_resend_window_seconds"].default == 900


def test_otp_generation_is_six_digit_string_with_leading_zeros():
    samples = {generate_otp() for _ in range(40)}
    assert all(len(item) == 6 and item.isdigit() for item in samples)
    # Hash is one-way and compare is constant-time.
    code = "000042"
    digest = hash_otp(code)
    assert digest != code
    assert otp_matches("000042", digest) is True
    assert otp_matches("000043", digest) is False
