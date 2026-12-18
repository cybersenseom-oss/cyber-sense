from typing import Optional

import httpx

from app.core.config import settings
from app.core.errors import AppError


class OtpSender:
    def send(self, phone_e164: str, code: str) -> None:
        raise NotImplementedError


class MockOtpSender(OtpSender):
    def send(self, phone_e164: str, code: str) -> None:
        return


class WhatsAppCloudSender(OtpSender):
    def send(self, phone_e164: str, code: str) -> None:
        if not settings.whatsapp_token or not settings.whatsapp_phone_number_id:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp is not configured", 502)
        components: list[dict] = [{"type": "body", "parameters": [{"type": "text", "text": code}]}]
        if settings.whatsapp_template_has_button:
            components.append(
                {
                    "type": "button",
                    "sub_type": "url",
                    "index": "0",
                    "parameters": [{"type": "text", "text": code}],
                }
            )
        payload = {
            "messaging_product": "whatsapp",
            "to": phone_e164.lstrip("+"),
            "type": "template",
            "template": {
                "name": settings.whatsapp_template_name,
                "language": {"code": settings.whatsapp_template_lang},
                "components": components,
            },
        }
        url = f"https://graph.facebook.com/{settings.whatsapp_api_version}/{settings.whatsapp_phone_number_id}/messages"
        try:
            response = httpx.post(
                url,
                json=payload,
                headers={"Authorization": f"Bearer {settings.whatsapp_token}"},
                timeout=15,
            )
        except httpx.HTTPError as exc:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp could not be reached", 502) from exc
        if response.status_code >= 300:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp rejected the message", 502)


class GowaOtpSender(OtpSender):
    def __init__(self, client: Optional[httpx.Client] = None) -> None:
        self._client = client

    def send(self, phone_e164: str, code: str) -> None:
        if not settings.gowa_base_url or not settings.gowa_username or not settings.gowa_password:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp is not configured", 502)
        phone = "".join(character for character in phone_e164 if character.isdigit())
        if not phone:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp rejected the message", 502)
        message = settings.gowa_otp_message or "Cyber Sense code: {code}"
        if "{code}" not in message:
            message = f"{message} {{code}}"
        payload = {"phone": phone, "message": message.replace("{code}", code)}
        headers = {"User-Agent": "CyberSense/1.0", "Accept": "application/json"}
        if settings.gowa_device_id:
            headers["X-Device-Id"] = settings.gowa_device_id
        url = f"{settings.gowa_base_url.rstrip('/')}/send/message"
        try:
            if self._client is None:
                response = httpx.post(url, json=payload, headers=headers, auth=(settings.gowa_username, settings.gowa_password), timeout=20)
            else:
                response = self._client.post(url, json=payload, headers=headers, auth=(settings.gowa_username, settings.gowa_password))
        except httpx.HTTPError as exc:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp could not be reached", 502) from exc
        if response.status_code >= 300:
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp rejected the message", 502)
        try:
            body = response.json()
        except ValueError:
            body = None
        if isinstance(body, dict) and body.get("code") not in (None, "SUCCESS"):
            raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp rejected the message", 502)


def build_sender() -> OtpSender:
    if settings.otp_provider == "whatsapp":
        return WhatsAppCloudSender()
    if settings.otp_provider == "gowa":
        return GowaOtpSender()
    return MockOtpSender()
