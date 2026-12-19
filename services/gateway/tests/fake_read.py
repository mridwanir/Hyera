"""n8n palsu untuk webhook baca (App Read), data sintetis `DEMO-*`.

Dipasang lewat httpx.MockTransport. Memeriksa Bearer + HMAC seperti n8n asli,
mencatat panggilan, dan membuat jawaban ReadEnvelope dari fixture bersama.
"""

from __future__ import annotations

import asyncio
import copy
import json
from pathlib import Path
from typing import Any, Callable

import httpx

from conftest import N8N_HMAC_SECRET, N8N_TOKEN
from gateway.n8n import sign

FIXTURES = Path(__file__).resolve().parent / "fixtures"
READ_URL = "http://n8n.test/webhook/hyera-app-read"

# Penanda unik: tidak boleh muncul di log gateway (uji log bebas angka).
MARK_AMOUNT = "7391846520"
MARK_REF = "tx-ref-5550123"
MARK_NAME = "DEMO-KATEGORI-RAHASIA"
MARK_MESSAGE = "MSG-MARK-998877"


def fixture(name: str) -> dict:
    return json.loads((FIXTURES / name).read_text(encoding="utf-8"))


def n8n_body(app_fixture: str) -> dict:
    """Amplop seperti yang dikirim n8n (tanpa field milik gateway)."""
    body = fixture(app_fixture)
    body.pop("api_contract_version", None)
    return body


def money(amount: str, currency: str = "IDR", scale: int = 0) -> dict:
    return {"amount": amount, "currency": currency, "scale": scale}


def tx_item(n: int, ref: str | None = None) -> dict:
    return {
        "ref": ref or f"tx-{n:04d}",
        "date": "2026-12-18",
        "type": "expense",
        "category": "DEMO-Makanan",
        "account": "DEMO-Bank",
        "description": f"DEMO transaksi {n}",
        "amount": money(str(1000 * n)),
    }


class FakeRead:
    """Isi: 5 transaksi (tx-0001..tx-0005). `revision` bisa diubah test."""

    def __init__(self, total: int = 5):
        self.calls: list[dict[str, Any]] = []
        self.bad_auth = 0
        self.tx_revision = "rev-tx-0001"
        self.total = total
        self.delay = 0.0
        self.gate: asyncio.Event | None = None
        self.override: Callable[[dict[str, Any]], httpx.Response | dict | None] | None = None
        self.status_map: dict[str, tuple[int, Any]] = {}

    # --- jawaban per op ---
    def envelope(self, op: str, params: dict[str, Any]) -> dict | None:
        if op == "finance.summary":
            return n8n_body("v1_finance_summary_ok.json")
        if op == "finance.portfolio":
            return n8n_body("v1_finance_portfolio_partial.json")
        if op == "finance.transactions":
            env = n8n_body("v1_finance_transactions_page.json")
            offset, limit = params["offset"], params["limit"]
            items = [tx_item(n) for n in range(1, self.total + 1)][offset : offset + limit]
            more = offset + limit < self.total
            env["revision"] = self.tx_revision
            env["payload"] = {"items": items, "next_offset": offset + limit if more else None}
            if not items:
                env["status"] = "empty"
            return env
        if op == "finance.transaction":
            for n in range(1, self.total + 1):
                if params["ref"] == f"tx-{n:04d}":
                    env = n8n_body("v1_finance_transaction_ok.json")
                    env["payload"] = tx_item(n)
                    return env
            return None
        raise AssertionError(op)

    # --- transport ---
    async def handler(self, request: httpx.Request) -> httpx.Response:
        raw = request.content
        ts = request.headers.get("x-hyera-timestamp", "")
        ok = (
            request.headers.get("authorization") == f"Bearer {N8N_TOKEN}"
            and ts.isdigit()
            and request.headers.get("x-hyera-signature") == sign(N8N_HMAC_SECRET, int(ts), raw)
            and str(request.url) == READ_URL
        )
        if not ok:
            self.bad_auth += 1
            return httpx.Response(401, json={"error": "unauthorized"})
        body = json.loads(raw)
        self.calls.append(body)
        if self.gate is not None:
            await self.gate.wait()
        if self.delay:
            await asyncio.sleep(self.delay)
        op, params = body["op"], body["params"]
        if self.override is not None:
            out = self.override(body)
            if isinstance(out, httpx.Response):
                return out
            if out is not None:
                return httpx.Response(200, json=out)
        if op in self.status_map:
            status, content = self.status_map[op]
            return httpx.Response(status, json=content)
        env = self.envelope(op, params)
        if env is None:
            return httpx.Response(404, json={"error": "not_found"})
        return httpx.Response(200, json=copy.deepcopy(env))

    def transport(self) -> httpx.MockTransport:
        return httpx.MockTransport(self.handler)

    def ops(self) -> list[str]:
        return [c["op"] for c in self.calls]
