"""Aplikasi internal untuk n8n (design §4.5). Dilayani listener KEDUA yang tidak
dipublikasikan; listener publik tidak mengenal rute ini (404).

Wajib `Authorization: Bearer <GATEWAY_INTERNAL_TOKEN>`. Token kosong atau
pendek berarti semua permintaan ditolak, bukan terbuka.
"""

from __future__ import annotations

import hmac
import uuid

from fastapi import FastAPI, Request
from fastapi.responses import FileResponse, Response
from starlette.concurrency import run_in_threadpool
from starlette.exceptions import HTTPException as StarletteHTTPException

from . import auth
from . import uploads as files
from .app import ApiError, Clock, GatewayMiddleware, _utcnow, error_response, log_line
from .db import Store, StoreUnavailable

_PATH = "/internal/v1/uploads/{upload_id}"


def create_internal_app(store: Store, settings: auth.Settings, clock: Clock = _utcnow) -> FastAPI:
    app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
    area = files.UploadArea(settings.upload_dir)
    expected = settings.internal_token.encode("utf-8")

    def _authorize(request: Request) -> None:
        scheme, _, value = request.headers.get("authorization", "").partition(" ")
        ok = hmac.compare_digest(value.strip().encode("utf-8"), expected)
        if not (settings.internal_token_ok and scheme.lower() == "bearer" and ok):
            raise ApiError(401, "unauthorized")

    def _upload_id(value: str) -> uuid.UUID:
        try:
            return uuid.UUID(value)
        except ValueError:
            raise ApiError(404, "not_found") from None

    @app.exception_handler(ApiError)
    async def _api_error(request: Request, exc: ApiError):
        return error_response(exc.status, exc.code, request.state.correlation_id, exc.headers)

    @app.exception_handler(StoreUnavailable)
    async def _store_down(request: Request, exc: StoreUnavailable):
        return error_response(503, "server_error", request.state.correlation_id)

    @app.exception_handler(StarletteHTTPException)
    async def _http(request: Request, exc: StarletteHTTPException):
        return error_response(404, "not_found", request.state.correlation_id)

    @app.get(_PATH)
    async def download(upload_id: str, request: Request):
        _authorize(request)
        uid = _upload_id(upload_id)
        upload = await run_in_threadpool(store.fetch_upload, uid, clock())
        path = area.path(uid)
        if upload is None or not path.is_file():
            raise ApiError(404, "not_found")
        log_line(
            at=_utcnow().isoformat(), level="info", event="upload_fetched",
            upload_id=str(uid), size=upload.size, kind=upload.kind,
        )
        return FileResponse(
            path,
            headers={
                # Diisi penuh agar Starlette tidak menambah charset pada text/csv.
                "content-type": upload.mime,
                "content-disposition": files.content_disposition(upload.name),
                "cache-control": "no-store",
            },
        )

    @app.delete(_PATH)
    async def release(upload_id: str, request: Request):
        _authorize(request)
        uid = _upload_id(upload_id)
        if await run_in_threadpool(store.release_upload, uid, clock()):
            area.remove(uid)
            log_line(
                at=_utcnow().isoformat(), level="info", event="upload_released", upload_id=str(uid)
            )
        return Response(status_code=204, headers={"Cache-Control": "no-store"})

    app.add_middleware(GatewayMiddleware)
    return app
