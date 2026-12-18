# Phase 7 — Input validation

## Schemas

Request bodies use Pydantic models (`app/schemas/common.py` and route-local models). Validation covers:

- Email (`EmailStr`)
- Phone / country code shape (final Oman/E.164 rules still in `normalize_phone`)
- OTP: exactly 6 digits
- Device name length/charset
- Threat scan targets: max 2048, `http`/`https` only via `parse_target`
- Rejected schemes: `javascript:`, `data:`, `file:`, `vbscript:`
- Admin role updates: `user` | `admin` only
- Gmail scan body: bounded message ids, query, limit
- News write: title/content max lengths

File uploads are not part of the current API surface.

## SSRF / redirects / DNS rebinding

| Layer | Behaviour |
|---|---|
| `parse_target` | Blocks non-http(s), credentials in URL, localhost, `.local`, literal private/loopback/link-local/reserved IPs |
| Redirect following | Manual only (`follow_redirects=False`); each hop re-checked |
| `destination_is_safe_to_fetch` | Resolves DNS and rejects any private/loopback answer before an outbound page fetch |
| Intel HTTP | HTTPS allow-list of known feed hosts; redirects must stay on the allow-list |

Outbound VirusTotal / Safe Browsing / WHOIS calls send only URL or domain strings to those APIs — never email bodies.

## Helpers

- `app/core/validation.py` — shared validators + DNS-safe fetch gate
- `app/services/threats/targets.py` — syntactic target parsing
