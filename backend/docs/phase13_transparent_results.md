# Phase 13 — Transparent security results

## Flutter result surface

`ScanResultSummary` in `lib/features/scan/reports_dashboard.dart` shows:

- Verdict: Safe / Suspicious / Phishing
- Risk score and confidence
- Analysis status (complete / incomplete / failed)
- Recommended action (local AI action when present)
- Explicit non-guarantee disclaimer

Expanded details are grouped by:

1. Threat intelligence — VirusTotal, Google Safe Browsing  
2. Domain information — WHOIS  
3. AI assessment — Qwen probability, indicators, explanation, recommended action  
4. Other checks — page open metadata

Helpers live in `lib/core/scan/transparent_results.dart`.

## Rules

- A failed or unavailable provider is labeled as failed/unavailable, never as a successful clean hit.
- Safe Browsing `no_detection` includes a caveat that no match is not a guarantee.
- Backend scoring still excludes failed evidence (Phase 12).

## Tests

```bash
flutter test test/transparent_results_test.dart
```
