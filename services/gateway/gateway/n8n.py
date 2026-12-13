"""Klien n8n untuk dispatch job (brief §3.1, design §6.1).

Satu POST per percobaan ke webhook `Hyera App Intake`, dengan:
- `Authorization: Bearer <token>` (Header Auth n8n),
- `X-Hyera-Timestamp` (detik Unix) dan `X-Hyera-Signature: v1=<hex HMAC-SHA256>`
  atas `timestamp + "." + raw_body`, dengan body diserialisasi sekali lalu
  dipakai untuk tanda tangan sekaligus dikirim.

Klien tidak pernah mencatat token, secret, URL, atau isi pesan.
"""

from __future__ import annotations

import hashlib
import hmac
import json
from dataclasses import dataclass
from datetime import datetime
from typing import Callable

import httpx

ACK_TIMEOUT_S = 5.0


@dataclass(frozen=True)
class DispatchRequest:
    job_id: str
    message_id: str
    conversation_id: str
    text: str
    reply_to_ref: str | None
    correlation_id: str
    # gateway-v0.3: metadata lampiran (tanpa URL atau token); kosong = pesan teks.
    attachments: tuple[dict, ...] = ()

    def body(self) -> bytes:
        # Enam field (brief v0.2 §3.1): tanpa chat ID, user ID, atau token perangkat.
        payload = {
            "job_id": self.job_id,
            "message_id": self.message_id,
            "conversation_id": self.conversation_id,
            "text": self.text,
            "reply_to_ref": self.reply_to_ref,
            "correlation_id": self.correlation_id,
        }
        if self.attachments:  # hanya bila ada: badan pesan teks tidak berubah
            payload["attachments"] = list(self.attachments)
        return json.dumps(
            payload,
            separators=(",", ":"),
            ensure_ascii=False,
        ).encode("utf-8")


def sign(secret: str, timestamp: int, raw_body: bytes) -> str:
    """`v1=<hex>` = HMAC-SHA256(secret, timestamp + "." + raw_body)."""
    mac = hmac.new(secret.encode("utf-8"), f"{timestamp}.".encode("ascii") + raw_body, hashlib.sha256)
    return "v1=" + mac.hexdigest()


def is_ack(response: httpx.Response) -> bool:
    """Ack = 200 {"accepted": true} atau 200 {"accepted": false, "reason": "duplicate"}.

    Selain itu (non-2xx, badan tak terbaca, penolakan dengan alasan lain)
    dianggap tanpa ack.
    """
    if not 200 <= response.status_code < 300:
        return False
    try:
        data = response.json()
    except ValueError:
        return False
    if not isinstance(data, dict):
        return False
    if data.get("accepted") is True:
        return True
    return data.get("accepted") is False and data.get("reason") == "duplicate"


class N8nClient:
    def __init__(
        self,
        url: str,
        token: str,
        hmac_secret: str,
        clock: Callable[[], datetime],
        transport: httpx.AsyncBaseTransport | None = None,
        timeout: float = ACK_TIMEOUT_S,
    ):
        self._url = url
        self._token = token
        self._secret = hmac_secret
        self._clock = clock
        self._http = httpx.AsyncClient(transport=transport, timeout=timeout, follow_redirects=False)

    async def send(self, req: DispatchRequest) -> bool:
        """Satu percobaan. True hanya bila n8n membalas ack. Tidak pernah melempar."""
        raw = req.body()
        ts = int(self._clock().timestamp())
        headers = {
            "Authorization": f"Bearer {self._token}",
            "Content-Type": "application/json",
            "X-Correlation-ID": req.correlation_id,
            "X-Hyera-Timestamp": str(ts),
            "X-Hyera-Signature": sign(self._secret, ts, raw),
        }
        try:
            response = await self._http.post(self._url, content=raw, headers=headers)
        except httpx.HTTPError:
            return False
        return is_ack(response)

    async def aclose(self) -> None:
        await self._http.aclose()
