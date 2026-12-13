"""Uji gateway-v0.3: unggah, pesan berlampiran, endpoint internal, sapu (design §4)."""

from __future__ import annotations

import asyncio
import hashlib
import json
import os
import socket
import time
import tracemalloc
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import timedelta
from urllib.parse import quote

import httpx
import pytest
from fastapi.testclient import TestClient

from conftest import N8N_HMAC_SECRET, Env, bearer, chat_settings
from gateway import n8n, uploads
from gateway.app import create_app
from gateway.internal import create_internal_app
from gateway.workers import Dispatcher, Sweeper
from test_chat_api import Chat
import upload_samples as S

INTERNAL_TOKEN = "internal-token-uji-" + "i" * 32
INTERNAL = {"Authorization": f"Bearer {INTERNAL_TOKEN}"}
UPLOADS = "/api/v1/uploads"


def upload_settings(tmp_path, **kw):
    base = dict(uploads_enabled=True, upload_dir=str(tmp_path / "up"), internal_token=INTERNAL_TOKEN)
    base.update(kw)
    return chat_settings(**base)


class Files(Chat):
    def __init__(self, tmp_path, **kw):
        super().__init__(upload_settings(tmp_path, **kw))
        self.dir = tmp_path / "up"
        self.internal = TestClient(
            create_internal_app(self.store, self.env.settings, self.clock),
            client=("172.20.0.5", 40000),
        )

    def upload(self, data=S.PDF, mime="application/pdf", name="contoh.pdf", key=None, headers=None, client=None):
        h = {
            **(client or self.h),
            "Content-Type": mime,
            "X-Upload-Name": quote(name),
            "Idempotency-Key": key or f"up-{uuid.uuid4().hex[:16]}",
            **(headers or {}),
        }
        return self.c.post(UPLOADS, content=data, headers=h)

    def uploaded(self, **kw) -> str:
        r = self.upload(**kw)
        assert r.status_code == 201, r.text
        return r.json()["upload_id"]

    def image(self) -> str:
        return self.uploaded(data=S.JPEG, mime="image/jpeg", name="foto.jpg")

    def audio(self, ms=None) -> str:
        extra = {"X-Audio-Duration-Ms": str(ms)} if ms else None
        return self.uploaded(data=S.M4A, mime="audio/mp4", name="suara.m4a", headers=extra)

    def attach(self, ids, text=None, kind="attachment", key=None, **extra):
        key = key or self.key()
        body = {
            "client_message_id": key,
            "conversation_id": "personal-default",
            "type": kind,
            "attachments": ids,
            **extra,
        }
        if text is not None:
            body["text"] = text
        return self.c.post("/api/v1/messages", json=body, headers={**self.h, "Idempotency-Key": key})

    def on_disk(self) -> list[str]:
        return sorted(p.name for p in self.dir.rglob("*") if p.is_file())


@pytest.fixture
def files(tmp_path) -> Files:
    return Files(tmp_path)


def code(r) -> tuple[int, str]:
    return r.status_code, r.json()["code"]


# --- jenis ---------------------------------------------------------------------


@pytest.mark.parametrize(
    "data,claimed,kind,mime",
    [
        (S.PDF, "application/pdf", "pdf", "application/pdf"),
        (S.JPEG, "image/jpeg", "image", "image/jpeg"),
        (S.PNG, "image/png", "image", "image/png"),
        (S.PNG, "image/jpeg", "image", "image/png"),  # satu kelompok: MIME terendus
        (S.WEBP, "image/webp", "image", "image/webp"),
        (S.HEIC, "image/heic", "image", "image/heic"),
        (S.XLSX, S.XLSX_MIME, "spreadsheet", S.XLSX_MIME),
        (S.XLS, "application/vnd.ms-excel", "spreadsheet", "application/vnd.ms-excel"),
        (S.CSV, "text/csv; charset=utf-8", "spreadsheet", "text/csv"),
        (S.CSV, "application/vnd.ms-excel", "spreadsheet", "text/csv"),
        (b"a;b\nJos\xe9;1\n", "text/csv", "spreadsheet", "text/csv"),  # cp1252
        (S.M4A, "audio/mp4", "audio", "audio/mp4"),
        (S.M4A_ANDROID, "audio/mp4", "audio", "audio/mp4"),
        (S.OGG, "audio/ogg", "audio", "audio/ogg"),
        (S.MP3_ID3, "audio/mpeg", "audio", "audio/mpeg"),
        (S.MP3_FRAME, "audio/mpeg", "audio", "audio/mpeg"),
        (S.WEBM, "audio/webm", "audio", "audio/webm"),
    ],
)
def test_upload_each_accepted_type(files, data, claimed, kind, mime):
    r = files.upload(data=data, mime=claimed)
    assert r.status_code == 201, r.text
    body = r.json()
    assert (body["kind"], body["mime"], body["size"]) == (kind, mime, len(data))
    assert body["sha256"] == hashlib.sha256(data).hexdigest()
    assert body["expires_at"].startswith("2026-12-05T03:00:00")
    assert files.on_disk() == [body["upload_id"]]  # nama di disk = upload_id
    assert (files.dir / body["upload_id"]).read_bytes() == data


@pytest.mark.parametrize(
    "data,claimed",
    [
        (S.PNG, "application/pdf"),  # .pdf berisi PNG
        (S.PDF, "image/jpeg"),
        (S.DOCX, S.XLSX_MIME),
        (S.XLSM, S.XLSX_MIME),
        (b"PK\x03\x04 bukan zip", S.XLSX_MIME),
        (S.DOC_OLE, "application/vnd.ms-excel"),
        (b"\x00\x01\x02biner", "text/csv"),
        (b"MZ\x90\x00" + b"\x00" * 64, "text/csv"),
        (S.AVIF, "image/heic"),
        (S.HEIC, "audio/mp4"),
        (S.CSV, "application/pdf"),
        (S.PDF, "application/zip"),  # klaim di luar daftar
        (S.DOCX, "application/vnd.openxmlformats-officedocument.wordprocessingml.document"),
    ],
)
def test_upload_rejects_fake_or_unsupported_type(files, data, claimed):
    assert code(files.upload(data=data, mime=claimed)) == (415, "unsupported_media_type")
    assert files.on_disk() == [] and files.store.uploads == {}


def test_xlsx_with_huge_directory_rejected(files):
    bomb = S.zip_bytes("[Content_Types].xml", "xl/workbook.xml", *(f"f{i}" for i in range(2100)))
    assert code(files.upload(data=bomb, mime=S.XLSX_MIME)) == (415, "unsupported_media_type")


# --- header dan ukuran ---------------------------------------------------------


def test_upload_requires_auth_name_key_and_duration_range(files):
    assert files.c.post(UPLOADS, content=S.PDF).status_code == 401
    assert code(files.upload(name="")) == (422, "invalid_request")
    assert code(files.upload(key="pendek")) == (422, "invalid_request")
    assert code(files.upload(data=b"")) == (422, "invalid_request")
    for bad in ("0", "120001", "1.5", "-1", "abc"):
        r = files.upload(data=S.M4A, mime="audio/mp4", headers={"X-Audio-Duration-Ms": bad})
        assert code(r) == (422, "invalid_request"), bad
    assert files.upload(data=S.M4A, mime="audio/mp4", headers={"X-Audio-Duration-Ms": "120000"}).status_code == 201
    # Durasi diabaikan untuk selain audio.
    assert files.upload(headers={"X-Audio-Duration-Ms": "abc"}).status_code == 201


def test_upload_name_is_sanitised(files):
    r = files.upload(name='..\\..\\etc/lapor"an\r\nÉ.pdf')
    assert r.json()["name"] == 'lapor"anÉ.pdf'
    assert uploads.content_disposition(r.json()["name"]) == (
        'attachment; filename="lapor_an_.pdf"; filename*=UTF-8\'\'lapor%22an%C3%89.pdf'
    )
    assert uploads.clean_name("..") is None and uploads.clean_name("%FF") is None
    assert len(uploads.clean_name("a" * 400 + ".pdf")) == 200


def test_over_20mb_by_header_rejected_before_writing(files):
    r = files.upload(data=S.PDF + b"0" * (20 * 1024 * 1024))
    assert code(r) == (413, "payload_too_large") and r.json()["retryable"] is False
    assert files.on_disk() == []


def test_exactly_20mb_accepted(files):
    data = S.PDF + b"0" * (20 * 1024 * 1024 - len(S.PDF))
    assert files.upload(data=data).status_code == 201


def _asgi_upload(files, chunks, length, mime="application/pdf"):
    """Panggil ASGI langsung: TestClient menampung seluruh badan di memori."""
    headers = [
        (b"authorization", files.h["Authorization"].encode()),
        (b"content-type", mime.encode()),
        (b"x-upload-name", b"besar.pdf"),
        (b"idempotency-key", f"up-{uuid.uuid4().hex[:16]}".encode()),
    ]
    if length is not None:
        headers.append((b"content-length", str(length).encode()))
    scope = {
        "type": "http", "asgi": {"version": "3.0"}, "http_version": "1.1", "method": "POST",
        "scheme": "http", "path": UPLOADS, "raw_path": UPLOADS.encode(), "query_string": b"",
        "root_path": "", "headers": headers, "client": ("127.0.0.1", 50000), "server": ("t", 80),
    }
    source = iter(chunks)
    sent = []

    async def receive():
        chunk = next(source, None)
        if chunk is None:
            return {"type": "http.request", "body": b"", "more_body": False}
        if chunk == "disconnect":
            return {"type": "http.disconnect"}
        return {"type": "http.request", "body": chunk, "more_body": True}

    async def send(message):
        sent.append(message)

    asyncio.run(files.env.app(scope, receive, send))
    status = next(m["status"] for m in sent if m["type"] == "http.response.start")
    body = b"".join(m.get("body", b"") for m in sent if m["type"] == "http.response.body")
    return status, json.loads(body)


def test_body_longer_than_declared_is_stopped_and_removed(files):
    status, body = _asgi_upload(files, [S.PDF, b"x" * 100], len(S.PDF))
    assert (status, body["code"]) == (413, "payload_too_large")
    assert files.on_disk() == []


@pytest.mark.parametrize("tail", [[], ["disconnect"]])
def test_truncated_body_leaves_nothing(files, tail):
    status, body = _asgi_upload(files, [S.PDF, *tail], 1000)
    assert (status, body["code"]) == (422, "invalid_request")
    assert files.on_disk() == [] and files.store.uploads == {}


def test_missing_content_length_rejected(files):
    assert _asgi_upload(files, [S.PDF], None)[0] == 422


def test_20mb_upload_does_not_grow_memory(files):
    block = b"0" * 65536
    total = 320 * len(block)  # 20 MiB
    chunks = (S.PDF + block[len(S.PDF) :] if i == 0 else block for i in range(320))
    tracemalloc.start()
    try:
        status, body = _asgi_upload(files, chunks, total)
        _, peak = tracemalloc.get_traced_memory()
    finally:
        tracemalloc.stop()
    assert status == 201 and body["size"] == total
    print(f"puncak memori Python saat unggah 20 MiB: {peak / 1024 / 1024:.2f} MiB")
    assert peak < 4 * 1024 * 1024


def test_other_routes_keep_16kb_limit(files):
    r = files.c.post("/api/v1/messages", content=b"x" * 20000, headers=files.h)
    assert code(r) == (413, "payload_too_large")


# --- kuota, laju, idempotency --------------------------------------------------


def test_pending_quota_per_device_and_delete_returns_it(tmp_path):
    f = Files(tmp_path, max_pending_uploads=2)
    first = f.uploaded(key="up-quota-0000001")
    f.uploaded()
    r = f.upload()
    assert code(r) == (429, "rate_limited") and int(r.headers["Retry-After"]) > 0
    # Pengulangan key lama tidak kena kuota.
    assert f.upload(key="up-quota-0000001").status_code == 200
    assert f.c.delete(f"{UPLOADS}/{first}", headers=f.h).status_code == 204
    assert f.upload().status_code == 201


def test_total_quota_full_is_503_uploads_unavailable(tmp_path):
    f = Files(tmp_path, max_total_upload_bytes=len(S.PDF) * 2)
    f.uploaded()
    f.uploaded()
    r = f.upload()
    assert code(r) == (503, "uploads_unavailable") and r.json()["retryable"] is True
    assert "penuh" in r.json()["safe_message"].lower()
    assert len(f.on_disk()) == 2


def test_upload_rate_limit_20_per_minute(files):
    for _ in range(20):
        files.upload(data=S.PNG, mime="application/pdf")  # ditolak 415 pun dihitung
    r = files.upload()
    assert code(r) == (429, "rate_limited") and int(r.headers["Retry-After"]) >= 1
    files.clock.advance(minutes=1, seconds=1)
    assert files.upload().status_code == 201


def test_upload_idempotency(files):
    first = files.upload(key="up-idem-00000001")
    again = files.upload(key="up-idem-00000001")
    assert first.status_code == 201 and again.status_code == 200
    assert again.json()["upload_id"] == first.json()["upload_id"]
    conflict = files.upload(data=S.PDF + b" ", key="up-idem-00000001")
    assert code(conflict) == (409, "idempotency_conflict")
    assert files.on_disk() == [first.json()["upload_id"]]


def test_concurrent_same_key_keeps_one_file(files):
    with ThreadPoolExecutor(8) as pool:
        rs = list(pool.map(lambda _: files.upload(key="up-race-00000001"), range(8)))
    assert sorted(r.status_code for r in rs) == [200] * 7 + [201]
    assert len({r.json()["upload_id"] for r in rs}) == 1
    assert files.on_disk() == [rs[0].json()["upload_id"]]


def test_discard_rules(files):
    uid = files.uploaded()
    other = files.other_user_headers()
    assert files.c.delete(f"{UPLOADS}/{uid}", headers=other).status_code == 404
    assert files.c.delete(f"{UPLOADS}/{uuid.uuid4()}", headers=files.h).status_code == 404
    assert files.c.delete(f"{UPLOADS}/bukan-uuid", headers=files.h).status_code == 404
    for _ in range(2):  # idempoten
        r = files.c.delete(f"{UPLOADS}/{uid}", headers=files.h)
        assert r.status_code == 204 and r.content == b""
    assert files.on_disk() == []
    assert code(files.attach([uid])) == (410, "upload_expired")
    bound = files.uploaded()
    assert files.attach([bound]).status_code == 202
    assert code(files.c.delete(f"{UPLOADS}/{bound}", headers=files.h)) == (409, "upload_attached")


# --- pesan berlampiran ---------------------------------------------------------


def test_message_with_document_images_and_audio(files):
    for ids, kind in (
        ([files.uploaded()], "attachment"),
        ([files.image() for _ in range(5)], "attachment"),
        ([files.audio()], "attachment"),
        ([files.audio()], "voice"),
    ):
        r = files.attach(ids, kind=kind)
        assert r.status_code == 202, r.text
        files.finish(str(files.dispatch().job_id))


def test_message_rules(files):
    doc, img, snd = files.uploaded(), files.image(), files.audio()
    six = [files.image() for _ in range(6)]
    bad = [
        files.attach(six),
        files.attach([doc, img]),
        files.attach([doc, doc]),
        files.attach([snd, snd]),
        files.attach([img], kind="voice"),
        files.attach([doc], kind="text", text="halo"),
        files.attach([], text="halo"),
        files.attach([], kind="voice", text="halo"),
        files.attach([doc], text=5),
        files.send(text="halo", type="video"),
        files.send(text=""),
    ]
    assert [code(r) for r in bad] == [(422, "invalid_request")] * len(bad)
    assert code(files.attach([str(uuid.uuid4())])) == (404, "not_found")
    assert code(files.attach(["bukan-uuid"])) == (404, "not_found")
    assert files.store.jobs == {}


def test_attachment_of_another_device_is_404(files):
    token = files.env.enrolled_token()
    foreign = files.upload(client=bearer(token)).json()["upload_id"]
    assert code(files.attach([foreign])) == (404, "not_found")


def test_expired_and_reused_uploads(files):
    old = files.uploaded()
    files.clock.advance(hours=24)
    assert code(files.attach([old])) == (410, "upload_expired")
    uid = files.uploaded()
    key = files.key()
    first = files.attach([uid], key=key)
    assert first.status_code == 202
    replay = files.attach([uid], key=key)  # titipan sudah terikat: tetap replay
    assert replay.status_code == 202 and replay.json()["job_id"] == first.json()["job_id"]
    assert code(files.attach([uid], text="lain", key=key)) == (409, "idempotency_conflict")
    assert code(files.attach([uid])) == (409, "upload_attached")


def test_text_message_hash_is_unchanged(files):
    files.send(text="Halo", key="msg-hash000000000001")
    canonical = '{"conversation_id":"personal-default","reply_to_message_id":null,"text":"Halo","type":"text"}'
    (job,) = files.store.jobs.values()
    assert job.payload_hash == hashlib.sha256(canonical.encode()).digest()


def test_reply_with_attachment(files):
    files.send(text="Halo")
    reply = files.finish(str(files.dispatch().job_id), text="Ya?")
    r = files.attach([files.uploaded()], text="ini", reply_to_message_id=str(reply))
    assert r.status_code == 202
    d = files.store.claim_next_dispatch(files.clock())
    assert d.reply_to_assistant_message_id == reply and d.text == "ini" and len(d.attachments) == 1


@pytest.mark.parametrize(
    "make,label",
    [
        (lambda f: [f.image(), f.image(), f.image()], "Lampiran (3 gambar)"),
        (lambda f: [f.uploaded()], "Lampiran: PDF"),
        (lambda f: [f.uploaded(data=S.CSV, mime="text/csv")], "Lampiran: spreadsheet"),
        (lambda f: [f.audio()], "Pesan suara"),
    ],
)
def test_history_label_for_empty_text(files, make, label):
    assert files.attach(make(files)).status_code == 202
    (item,) = files.history().json()["items"]
    assert item["text"] == label
    assert all(m["text"] == "" for m in files.store.messages)  # database tetap ""


def test_job_and_history_carry_attachment_metadata(files):
    r = files.attach([files.audio(ms=4200)], kind="voice")
    job = files.dispatch()
    files.store.n8n_write_transcript(job.message_id, "catat kopi sepuluh ribu")
    expected = [
        {
            "kind": "audio", "name": "suara.m4a", "size": len(S.M4A), "mime": "audio/mp4",
            "duration_ms": 4200, "transcript": "catat kopi sepuluh ribu",
        }
    ]
    assert files.job(r.json()["job_id"]).json()["attachments"] == expected
    (item,) = files.history().json()["items"]
    assert item["attachments"] == expected and "upload_id" not in json.dumps(item)


def test_text_turns_have_no_attachment_key(files):
    r = files.send(text="Halo")
    files.dispatch()
    files.finish(r.json()["job_id"])
    assert "attachments" not in files.job(r.json()["job_id"]).json()
    assert all("attachments" not in i for i in files.history().json()["items"])


# --- kill switch dan kapabilitas -----------------------------------------------


@pytest.mark.parametrize(
    "overrides",
    [dict(uploads_enabled=False), dict(internal_token=""), dict(internal_token="pendek"), dict(chat_enabled=False)],
)
def test_uploads_off(tmp_path, overrides):
    f = Files(tmp_path, **overrides)
    me = f.c.get("/api/v1/me", headers=f.h).json()
    assert me["capabilities"]["attachments"] is False and me["capabilities"]["voice_notes"] is False
    r = f.upload()
    assert code(r) == (503, "uploads_unavailable") and r.json()["retryable"] is True
    assert not (tmp_path / "up").exists() or f.on_disk() == []
    if overrides.get("chat_enabled", True):
        assert f.send().status_code == 202  # chat teks tidak terpengaruh
        assert code(f.attach([str(uuid.uuid4())])) == (503, "uploads_unavailable")


def test_uploads_off_when_folder_not_writable(tmp_path):
    (tmp_path / "up").write_text("bukan folder")
    f = Files(tmp_path)
    assert f.c.get("/api/v1/me", headers=f.h).json()["capabilities"]["attachments"] is False
    assert f.upload().status_code == 503


def test_me_when_on(files):
    me = files.c.get("/api/v1/me", headers=files.h).json()
    assert me["capabilities"]["attachments"] is True and me["capabilities"]["voice_notes"] is True
    assert me["limits"] == {"max_upload_bytes": 20 * 1024 * 1024, "max_images_per_message": 5}


# --- dispatch ------------------------------------------------------------------


def _dispatch_once(files) -> httpx.Request:
    seen = []

    def handler(request):
        seen.append(request)
        return httpx.Response(200, json={"accepted": True})

    async def run():
        client = n8n.N8nClient("http://n8n/x", "t" * 32, N8N_HMAC_SECRET, files.clock, httpx.MockTransport(handler))
        await Dispatcher(files.store, client, files.clock, lambda **_: None).tick()
        await client.aclose()

    asyncio.run(run())
    return seen[0]


def test_dispatch_carries_attachments_with_valid_hmac(files):
    ids = [files.image(), files.image()]
    assert files.attach(ids).status_code == 202
    request = _dispatch_once(files)
    body = json.loads(request.content)
    assert body["text"] == ""
    assert body["attachments"] == [
        {
            "upload_id": i, "kind": "image", "mime": "image/jpeg", "name": "foto.jpg",
            "size": len(S.JPEG), "sha256": hashlib.sha256(S.JPEG).hexdigest(),
        }
        for i in ids
    ]
    ts = int(request.headers["X-Hyera-Timestamp"])
    assert request.headers["X-Hyera-Signature"] == n8n.sign(N8N_HMAC_SECRET, ts, request.content)


def test_text_dispatch_body_unchanged(files):
    files.send(text="Halo")
    body = json.loads(_dispatch_once(files).content)
    assert set(body) == {"job_id", "message_id", "conversation_id", "text", "reply_to_ref", "correlation_id"}


# --- endpoint internal ---------------------------------------------------------


def _url(uid):
    return f"/internal/v1/uploads/{uid}"


def test_internal_download_and_release(files):
    uid = files.uploaded(data=S.CSV, mime="text/csv", name="data é.csv")
    assert files.internal.get(_url(uid), headers=INTERNAL).status_code == 404  # belum terikat
    assert files.internal.delete(_url(uid), headers=INTERNAL).status_code == 204
    assert files.on_disk() == [uid]  # belum terikat: tidak disentuh
    files.attach([uid])
    assert files.internal.get(_url(uid), headers=INTERNAL).status_code == 404  # masih queued
    job = files.dispatch()
    r = files.internal.get(_url(uid), headers=INTERNAL)
    assert r.status_code == 200 and r.content == S.CSV
    assert r.headers["content-type"] == "text/csv"
    assert r.headers["content-length"] == str(len(S.CSV))
    assert r.headers["content-disposition"] == (
        "attachment; filename=\"data _.csv\"; filename*=UTF-8''data%20%C3%A9.csv"
    )
    assert files.store.uploads[uuid.UUID(uid)].status == "fetched"
    assert files.internal.get(_url(uid), headers=INTERNAL).status_code == 200  # boleh diulang
    for _ in range(2):
        assert files.internal.delete(_url(uid), headers=INTERNAL).status_code == 204
    assert files.on_disk() == []
    assert files.internal.get(_url(uid), headers=INTERNAL).status_code == 404
    assert files.store.uploads[uuid.UUID(uid)].status == "deleted"
    assert files.store.attachments[job.message_id]  # metadata tetap


@pytest.mark.parametrize("state", ["succeeded", "cancel_requested"])
def test_internal_download_only_while_running(files, state):
    uid = files.uploaded()
    r = files.attach([uid])
    job = files.dispatch()
    if state == "succeeded":
        files.finish(str(job.job_id))
    else:
        files.cancel(r.json()["job_id"])
    assert files.internal.get(_url(uid), headers=INTERNAL).status_code == 404


def test_internal_requires_token(files):
    uid = files.uploaded()
    files.attach([uid])
    files.dispatch()
    for headers in ({}, {"Authorization": "Bearer salah" + "x" * 40}, {"Authorization": INTERNAL_TOKEN}, files.h):
        for method in ("GET", "DELETE"):
            r = files.internal.request(method, _url(uid), headers=headers)
            assert code(r) == (401, "unauthorized")
    assert files.on_disk() == [uid]


def test_internal_with_empty_token_rejects_everything(tmp_path):
    f = Files(tmp_path, internal_token="")
    for headers in ({"Authorization": "Bearer "}, {}, INTERNAL):
        assert f.internal.get(_url(uuid.uuid4()), headers=headers).status_code == 401


def test_public_listener_never_serves_internal(files):
    uid = files.uploaded()
    for method in ("GET", "DELETE", "POST"):
        r = files.c.request(method, _url(uid), headers=INTERNAL)
        assert code(r) == (404, "not_found")
    assert files.internal.get("/api/v1/health").status_code == 404


def test_no_names_or_tokens_in_logs(files, capsys):
    uid = files.uploaded(name="rahasia-gaji.pdf")
    files.attach([uid], text="isi pribadi")
    files.dispatch()
    files.internal.get(_url(uid), headers=INTERNAL)
    files.internal.delete(_url(uid), headers=INTERNAL)
    out = capsys.readouterr().out
    assert uid in out
    for secret in ("rahasia-gaji", "isi pribadi", INTERNAL_TOKEN, files.token):
        assert secret not in out


# --- sapu dan batas waktu ------------------------------------------------------


def _sweeper(files, **kw):
    return Sweeper(files.store, files.clock, lambda **_: None, area=uploads.UploadArea(files.dir), **kw)


def test_sweeper_expires_after_24h(files):
    sweeper = _sweeper(files)
    drafts = files.uploaded()
    bound = files.uploaded()
    files.attach([bound])
    files.clock.advance(hours=23)
    asyncio.run(sweeper.tick())
    assert len(files.on_disk()) == 2
    files.clock.advance(hours=1)
    asyncio.run(sweeper.tick())
    assert files.on_disk() == []
    assert {files.store.uploads[uuid.UUID(i)].status for i in (drafts, bound)} == {"expired"}
    assert files.store.attachments  # metadata tetap


def test_sweeper_removes_only_old_orphans(files):
    uid = files.uploaded()
    old = time.time() - 2 * uploads.ORPHAN_AGE_S
    stale, fresh = files.dir / str(uuid.uuid4()), files.dir / str(uuid.uuid4())
    part = files.dir / ".tmp" / "x.part"
    for p in (stale, fresh, part):
        p.write_bytes(b"x")
    for p in (stale, part, files.dir / uid):
        os.utime(p, (old, old))
    sweeper = _sweeper(files)
    files.clock.advance(hours=1)
    asyncio.run(sweeper.tick())
    assert files.on_disk() == sorted([uid, fresh.name])


def test_attachment_jobs_get_420_seconds(files):
    sweeper = _sweeper(files)
    r = files.attach([files.uploaded()])
    jid = r.json()["job_id"]
    files.dispatch()
    files.clock.advance(seconds=181)
    asyncio.run(sweeper.tick())
    assert files.job(jid).json()["status"] == "running"
    files.clock.advance(seconds=240)
    asyncio.run(sweeper.tick())
    assert files.job(jid).json()["error"]["code"] == "job_timeout"


def test_attachment_timeout_is_configurable(files):
    sweeper = _sweeper(files, attachment_timeout=timedelta(seconds=200))
    r = files.attach([files.uploaded()])
    files.dispatch()
    files.clock.advance(seconds=201)
    asyncio.run(sweeper.tick())
    assert files.job(r.json()["job_id"]).json()["status"] == "failed"


def test_upload_sweep_failure_does_not_stop_job_sweep(files):
    r = files.send(text="Halo")
    files.dispatch()
    files.store.expire_uploads = lambda now: (_ for _ in ()).throw(RuntimeError("x"))
    files.clock.advance(seconds=181)
    asyncio.run(_sweeper(files).tick())
    assert files.job(r.json()["job_id"]).json()["status"] == "failed"


def test_cli_sweep_uploads(files):
    files.uploaded()
    files.clock.advance(hours=25)
    rc, out = files.env.cli("sweep-uploads")
    assert rc == 0 and ": 1." in out and files.on_disk() == []


# --- dua listener sungguhan ----------------------------------------------------


def _free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


def test_two_real_listeners_end_to_end(tmp_path):
    from gateway.server import build_servers

    f = Files(tmp_path)
    settings = upload_settings(tmp_path, internal_port=_free_port())
    public_port = _free_port()
    servers = build_servers(
        settings, f.store, host="127.0.0.1", port=public_port, clock=f.clock, background=False
    )

    async def run():
        tasks = [asyncio.create_task(s.serve()) for s in servers]
        while not all(s.started for s in servers):
            await asyncio.sleep(0.01)
        pub = f"http://127.0.0.1:{public_port}"
        internal = f"http://127.0.0.1:{settings.internal_port}"
        async with httpx.AsyncClient(trust_env=False) as http:
            data = S.PDF + b"0" * (5 * 1024 * 1024)
            headers = {**f.h, "Content-Type": "application/pdf", "X-Upload-Name": "a.pdf",
                       "Idempotency-Key": "up-real-00000001"}
            r = await http.post(pub + UPLOADS, content=data, headers=headers)
            assert r.status_code == 201, r.text
            uid = r.json()["upload_id"]
            assert (await http.get(pub + _url(uid), headers=INTERNAL)).status_code == 404
            assert (await http.get(internal + _url(uid))).status_code == 401
            assert (await http.get(internal + "/api/v1/health")).status_code == 404
            key = "msg-real000000000001"
            sent = await http.post(
                pub + "/api/v1/messages",
                json={"client_message_id": key, "conversation_id": "personal-default",
                      "type": "attachment", "attachments": [uid]},
                headers={**f.h, "Idempotency-Key": key},
            )
            assert sent.status_code == 202, sent.text
            f.dispatch()
            got = await http.get(internal + _url(uid), headers=INTERNAL)
            assert got.status_code == 200 and got.content == data
        for s in servers:
            s.should_exit = True
        await asyncio.gather(*tasks)

    asyncio.run(run())


def test_attachment_timeout_env_bounds(monkeypatch):
    from gateway.auth import Settings

    monkeypatch.setenv("GATEWAY_DB_URL", "postgresql://x")
    monkeypatch.setenv("GATEWAY_TOKEN_PEPPER", "p" * 32)
    for raw, expected in (("", 420), ("600", 600), ("10", 420), ("abc", 420)):
        monkeypatch.setenv("GATEWAY_ATTACHMENT_JOB_TIMEOUT_S", raw)
        assert Settings.from_env().attachment_job_timeout_s == expected
    assert Settings.from_env().uploads_enabled is False
