"""Satu proses, dua listener (design §9.1): publik 8080 dan internal 8081.

Sinyal berhenti diteruskan ke keduanya; bila salah satu server berhenti, yang
lain ikut dihentikan agar Docker memulai ulang container secara utuh.
"""

from __future__ import annotations

import asyncio
import contextlib
import signal

import uvicorn

from . import auth
from .app import Clock, _utcnow, create_app
from .db import PostgresStore, Store
from .internal import create_internal_app

HOST = "0.0.0.0"
PUBLIC_PORT = 8080


class _Server(uvicorn.Server):
    @contextlib.contextmanager
    def capture_signals(self):
        # Sinyal ditangani `serve` untuk kedua server sekaligus.
        yield


def build_servers(
    settings: auth.Settings,
    store: Store,
    host: str = HOST,
    port: int = PUBLIC_PORT,
    clock: Clock = _utcnow,
    **app_kwargs,
) -> tuple[uvicorn.Server, uvicorn.Server]:
    common = dict(host=host, access_log=False, server_header=False, proxy_headers=False)
    public = _Server(
        uvicorn.Config(
            create_app(store=store, settings=settings, clock=clock, **app_kwargs),
            port=port,
            limit_concurrency=64,
            lifespan="on",
            **common,
        )
    )
    internal = _Server(
        uvicorn.Config(
            create_internal_app(store, settings, clock),
            port=settings.internal_port,
            limit_concurrency=16,
            lifespan="off",
            **common,
        )
    )
    return public, internal


async def serve(settings: auth.Settings, store: Store | None = None) -> None:
    owns = store is None
    store = store or PostgresStore(settings.db_url)
    servers = build_servers(settings, store)

    def stop(*_) -> None:
        for server in servers:
            server.should_exit = True

    for sig in (signal.SIGINT, signal.SIGTERM):
        signal.signal(sig, stop)
    tasks = [asyncio.create_task(server.serve()) for server in servers]
    try:
        await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
        stop()
        await asyncio.gather(*tasks)
    finally:
        if owns:
            store.close()


def run(settings: auth.Settings) -> None:
    asyncio.run(serve(settings))
