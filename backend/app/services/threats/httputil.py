"""Shared HTTP helpers for threat providers: timeout + one transient retry."""

from __future__ import annotations

import time
from typing import Optional

import httpx

_TRANSIENT = {429, 502, 503}


def request_with_retry(
    method: str,
    url: str,
    *,
    headers: Optional[dict] = None,
    params: Optional[dict] = None,
    data: Optional[dict] = None,
    timeout: float = 12,
    client: Optional[httpx.Client] = None,
    retry_transient: bool = True,
) -> Optional[httpx.Response]:
    response = _once(method, url, headers=headers, params=params, data=data, timeout=timeout, client=client)
    if not retry_transient or client is not None:
        return response
    if response is None or response.status_code in _TRANSIENT:
        time.sleep(0.4)
        response = _once(method, url, headers=headers, params=params, data=data, timeout=timeout, client=client)
    return response


def _once(
    method: str,
    url: str,
    *,
    headers: Optional[dict],
    params: Optional[dict],
    data: Optional[dict],
    timeout: float,
    client: Optional[httpx.Client],
) -> Optional[httpx.Response]:
    try:
        if client is not None:
            return client.request(method, url, headers=headers, params=params, data=data)
        return httpx.request(method, url, headers=headers, params=params, data=data, timeout=timeout)
    except httpx.HTTPError:
        return None
