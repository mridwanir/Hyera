from __future__ import annotations

import io
import re
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from fastapi.testclient import TestClient  # noqa: E402

from fake_store import FakeStore  # noqa: E402
from gateway import cli  # noqa: E402
from gateway.app import create_app  # noqa: E402
from gateway.auth import Settings  # noqa: E402

TEST_PEPPER = b"test-pepper-" + b"x" * 32
REPO_ROOT = ROOT.parents[1]


class FakeClock:
    def __init__(self):
        self.now = datetime(2026, 12, 4, 3, 0, 0, tzinfo=timezone.utc)

    def __call__(self) -> datetime:
        return self.now

    def advance(self, **kw) -> None:
        self.now += timedelta(**kw)


N8N_TOKEN = "n8n-token-uji-" + "t" * 32
N8N_HMAC_SECRET = "n8n-hmac-uji-" + "h" * 32


class Env:
    """Satu gateway + store palsu + jam palsu."""

    def __init__(self, peer: str = "127.0.0.1", settings: Settings | None = None):
        self.store = FakeStore()
        self.clock = FakeClock()
        self.settings = settings or Settings(db_url="postgresql://fake", token_pepper=TEST_PEPPER)
        self.app = create_app(store=self.store, settings=self.settings, clock=self.clock)
        self.client = TestClient(self.app, client=(peer, 50000))

    def cli(self, *argv: str) -> tuple[int, str]:
        out = io.StringIO()
        rc = cli.main(list(argv), store=self.store, settings=self.settings, out=out, clock=self.clock)
        return rc, out.getvalue()

    def init_owner(self, name: str = "Owner Uji") -> None:
        rc, _ = self.cli("init-owner", "--name", name)
        assert rc == 0

    def pair(self) -> str:
        """Buat kode pairing lewat CLI; kembalikan bentuk kanonik tanpa strip."""
        if self.store.get_owner() is None:
            self.init_owner()
        rc, out = self.cli("pair", "--no-qr")
        assert rc == 0, out
        m = re.search(r"^\s+([0-9A-Z]{4})-([0-9A-Z]{4})\s*$", out, re.M)
        assert m, out
        return m.group(1) + m.group(2)

    def enroll(self, code: str, ip: str | None = None, **overrides):
        body = {
            "pairing_code": code,
            "device_name": "HP Android",
            "platform": "android",
            "app_version": "app-v0.1.3",
        }
        body.update(overrides)
        headers = {"X-Forwarded-For": ip} if ip else {}
        return self.client.post("/api/v1/auth/enroll", json=body, headers=headers)

    def enrolled_token(self) -> str:
        r = self.enroll(self.pair())
        assert r.status_code == 200, r.text
        return r.json()["access_token"]


def chat_settings(**overrides) -> Settings:
    base = dict(
        db_url="postgresql://fake",
        token_pepper=TEST_PEPPER,
        chat_enabled=True,
        n8n_token=N8N_TOKEN,
        n8n_hmac_secret=N8N_HMAC_SECRET,
    )
    base.update(overrides)
    return Settings(**base)


def bearer(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


@pytest.fixture
def env() -> Env:
    return Env()
