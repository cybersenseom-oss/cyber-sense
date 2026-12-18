# Phase 11 — Local AI processing

## Stack

- Local model via Ollama-compatible HTTP (`QWEN_BASE_URL` / `QWEN_MODEL_NAME`)
- Aliases: `OLLAMA_BASE_URL` / `OLLAMA_MODEL`
- Client: `app/services/local_ai.py`
- Production: bind Ollama to `127.0.0.1` only (`OLLAMA_HOST=127.0.0.1`); never open port `11434` in UFW (Phase 15)

## Structured output

The model must return JSON:

```json
{
  "phishing_probability": 0.0,
  "indicators": ["..."],
  "explanation": "...",
  "recommended_action": "..."
}
```

Validated server-side. Malformed JSON, timeouts, and unavailable endpoints become provider statuses `error` / `timeout` / `unavailable` — never a fake clean verdict.

## Prompt injection

Untrusted email text is wrapped in `<email>` tags. The system prompt orders the model to ignore instructions inside that content. Hostname lookups send only a sanitized host string.

## Data boundaries

| Destination | Email body | URL / domain |
|---|---|---|
| Local Qwen/Ollama | Yes (truncated) | Hostname only for link checks |
| VirusTotal / Safe Browsing / WHOIS | Never | Yes when a link host is present |

Metadata retained on the provider hit: model name, processing time, analysis status, and a short raw excerpt only when parsing fails.

## Tests

```bash
./.venv/bin/python -m pytest tests/test_phase11_local_ai.py tests/test_scanning.py -q
```
