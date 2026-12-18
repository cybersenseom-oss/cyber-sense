# Phase 12 — Threat intelligence integrations

## Services

| Provider | Module | Input sent |
|---|---|---|
| VirusTotal | `app/services/threats/virustotal.py` | URL / domain / IP only |
| Google Safe Browsing v5 | `app/services/threats/safe_browsing.py` | URL only |
| WHOIS (who.is) | `app/services/threats/whois_lookup.py` | Domain only |

Keys come from `backend/.env` (`VIRUSTOTAL_API_KEY`, `GOOGLE_SAFE_BROWSING_API_KEY` / `SAFE_BROWSING_API_KEY`, `WHOIS_API_KEY`). Empty key → `unavailable`, never a clean verdict.

## Behaviour

- Timeouts on every outbound call
- One retry on transient failure (`429` / `502` / `503` / network error) via `threats/httputil.py`
- Provider status and evidence recorded on each `ProviderHit`
- Failed / unavailable evidence is excluded from the score
- Incomplete scans are reported (`scanStatus=partial|failed`, `incomplete=true`)

Email bodies are never sent to these APIs.

## Risk scoring (existing formula — not reinvented)

`app/services/threats/calculator.py` combines usable provider probabilities with fixed weights:

- Safe Browsing `0.6`, VirusTotal `0.5`, Qwen `0.3`, WHOIS `0.2`
- Logit / logistic blend with clamps
- Strong signals (GSB match or ≥5 VT malicious engines) floor the score at 85
- Allowlisted domains cap at 10 unless a strong threat is present
- No usable sources → `Unknown` / not safe

Structural findings in `threats/risk.py` can raise the score independently of clean reputation.

## Tests

```bash
./.venv/bin/python -m pytest tests/test_threat_intel.py tests/test_phase12_threat_intel.py -q
```
