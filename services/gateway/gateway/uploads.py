"""Titipan berkas di disk: endus jenis, tulis streaming, hapus (design §4.1, §7).

Gateway tidak membaca isi berkas selain untuk mengendus jenisnya. Nama berkas
di disk selalu `upload_id`; nama asli hanya metadata.
"""

from __future__ import annotations

import asyncio
import hashlib
import os
import re
import struct
import time
import uuid
import zipfile
from dataclasses import dataclass
from pathlib import Path
from typing import AsyncIterator
from urllib.parse import quote, unquote

from starlette.concurrency import run_in_threadpool

WRITE_BLOCK = 256 * 1024
_HEAD_BYTES = 256
MAX_NAME_CHARS = 200
# Berkas tanpa baris aktif (crash di tengah unggah) dibuang setelah ini.
ORPHAN_AGE_S = 3600

XLSX_MIME = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
XLS_MIME = "application/vnd.ms-excel"
CSV_MIME = "text/csv"

# MIME yang boleh diklaim -> kelompok (= `kind`). GW23 + GW24.
CLAIMED_GROUPS = {
    "application/pdf": "pdf",
    "image/jpeg": "image",
    "image/png": "image",
    "image/webp": "image",
    "image/heic": "image",
    XLSX_MIME: "spreadsheet",
    XLS_MIME: "spreadsheet",
    CSV_MIME: "spreadsheet",
    "audio/mp4": "audio",
    "audio/ogg": "audio",
    "audio/mpeg": "audio",
    "audio/webm": "audio",
}

_HEIC_BRANDS = {b"heic", b"heix", b"hevc", b"hevx", b"heim", b"heis", b"mif1", b"msf1"}
_M4A_BRANDS = {
    b"M4A ", b"M4B ", b"mp41", b"mp42", b"isom", b"iso2", b"iso4", b"iso5", b"iso6",
    b"dash", b"3gp4", b"3gp5",
}
# Kontrol selain tab, LF, CR: bukan teks CSV.
_BINARY_RE = re.compile(rb"[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]")
_OLE_MAGIC = bytes.fromhex("D0CF11E0A1B11AE1")
# Nama stream di direktori OLE2 (UTF-16LE, diakhiri NUL).
_XLS_STREAMS = tuple((n + "\0").encode("utf-16-le") for n in ("Workbook", "Book"))
_MAX_ZIP_ENTRIES = 2000
_MAX_ZIP_DIR_BYTES = 1024 * 1024


class TooLarge(Exception):
    """Badan melebihi panjang yang dijanjikan atau batas."""


class Incomplete(Exception):
    """Badan putus, kurang dari Content-Length, atau terlalu lambat."""


@dataclass(frozen=True)
class Received:
    path: Path
    size: int
    sha256: bytes
    has_binary: bool  # ada byte yang membuatnya bukan teks


# --- nama -------------------------------------------------------------------


def clean_name(raw: str | None) -> str | None:
    """`X-Upload-Name` (URL-encoded) -> nama dasar tanpa karakter kontrol."""
    if not raw:
        return None
    try:
        name = unquote(raw, errors="strict")
    except UnicodeDecodeError:
        return None
    name = name.replace("\\", "/").rsplit("/", 1)[-1]
    name = "".join(c for c in name if c.isprintable()).strip()
    if not name or name in (".", ".."):
        return None
    if len(name) > MAX_NAME_CHARS:
        stem, dot, ext = name.rpartition(".")
        if dot and 0 < len(ext) <= 10:
            name = stem[: MAX_NAME_CHARS - len(ext) - 1] + "." + ext
        else:
            name = name[:MAX_NAME_CHARS]
    return name


def content_disposition(name: str) -> str:
    """`attachment; filename="<ascii aman>"`, plus `filename*` bila bukan ASCII."""
    safe = "".join(c if 32 <= ord(c) < 127 and c not in '"\\' else "_" for c in name)
    value = f'attachment; filename="{safe}"'
    if safe != name:
        value += "; filename*=UTF-8''" + quote(name, safe="")
    return value


# --- endus jenis ------------------------------------------------------------


def claimed_group(content_type: str | None) -> str | None:
    if not content_type:
        return None
    return CLAIMED_GROUPS.get(content_type.split(";", 1)[0].strip().lower())


def _ftyp_brands(head: bytes) -> list[bytes]:
    size = struct.unpack(">I", head[:4])[0]
    end = min(size, len(head))
    return [head[8:12]] + [head[i : i + 4] for i in range(16, end - 3, 4)]


def _zip_directory_small(path: Path) -> bool:
    """Tolak direktori ZIP raksasa sebelum `zipfile` memuatnya ke memori."""
    with open(path, "rb") as f:
        f.seek(0, os.SEEK_END)
        length = f.tell()
        f.seek(max(0, length - (65535 + 22 + 20)))
        tail = f.read()
    # Sama dengan cara `zipfile` mencari akhir direktori.
    if len(tail) >= 22 and tail[-22:-18] == b"PK\x05\x06" and tail[-2:] == b"\x00\x00":
        at = len(tail) - 22
    else:
        at = tail.rfind(b"PK\x05\x06")
    if at < 0 or len(tail) - at < 22:
        return False
    if at >= 20 and tail[at - 20 : at - 16] == b"PK\x06\x07":  # ZIP64 tidak diterima
        return False
    entries, size = struct.unpack("<HI", tail[at + 10 : at + 16])
    return entries <= _MAX_ZIP_ENTRIES and size <= _MAX_ZIP_DIR_BYTES


def _is_xlsx(path: Path) -> bool:
    if not _zip_directory_small(path):
        return False
    try:
        with zipfile.ZipFile(path) as z:  # hanya direktori; tidak ada yang diekstrak
            names = set(z.namelist())
    except (zipfile.BadZipFile, ValueError, OSError, NotImplementedError):
        return False
    if any(n.lower().endswith("vbaproject.bin") for n in names):
        return False
    return "[Content_Types].xml" in names and "xl/workbook.xml" in names


def _is_xls(path: Path) -> bool:
    overlap = max(len(n) for n in _XLS_STREAMS)
    previous = b""
    with open(path, "rb") as f:
        while block := f.read(WRITE_BLOCK):
            window = previous + block
            if any(n in window for n in _XLS_STREAMS):
                return True
            previous = window[-overlap:]
    return False


def sniff(received: Received, group: str) -> str | None:
    """MIME terendus bila isinya cocok dengan kelompok yang diklaim; selain itu None."""
    with open(received.path, "rb") as f:
        head = f.read(_HEAD_BYTES)

    mime = found = None
    if head.startswith(b"%PDF-"):
        mime, found = "application/pdf", "pdf"
    elif head.startswith(b"\xff\xd8\xff"):
        mime, found = "image/jpeg", "image"
    elif head.startswith(b"\x89PNG\r\n\x1a\n"):
        mime, found = "image/png", "image"
    elif head[:4] == b"RIFF" and head[8:12] == b"WEBP":
        mime, found = "image/webp", "image"
    elif len(head) >= 12 and head[4:8] == b"ftyp":
        brands = _ftyp_brands(head)
        if any(b in (b"avif", b"avis") for b in brands):
            pass
        elif brands[0] in _HEIC_BRANDS:
            mime, found = "image/heic", "image"
        elif any(b in _M4A_BRANDS for b in brands):
            mime, found = "audio/mp4", "audio"  # R10: video MP4 ikut lolos
    elif head.startswith(b"OggS"):
        mime, found = "audio/ogg", "audio"
    elif head.startswith(b"ID3") or (len(head) > 1 and head[0] == 0xFF and head[1] & 0xE6 == 0xE2):
        mime, found = "audio/mpeg", "audio"
    elif head.startswith(b"\x1a\x45\xdf\xa3") and b"webm" in head[:64]:
        mime, found = "audio/webm", "audio"
    elif head.startswith(b"PK\x03\x04"):
        if _is_xlsx(received.path):
            mime, found = XLSX_MIME, "spreadsheet"
    elif head.startswith(_OLE_MAGIC):
        if _is_xls(received.path):
            mime, found = XLS_MIME, "spreadsheet"
    elif not received.has_binary:
        mime, found = CSV_MIME, "spreadsheet"  # hanya berlaku bila diklaim spreadsheet

    return mime if found == group else None


# --- disk --------------------------------------------------------------------


class UploadArea:
    """Folder titipan: `<root>/<upload_id>`; unggahan berjalan di `<root>/.tmp`."""

    def __init__(self, root: str | Path):
        self.root = Path(root)
        self.tmp = self.root / ".tmp"

    def prepare(self) -> bool:
        """True bila folder ada dan bisa ditulis."""
        try:
            self.tmp.mkdir(parents=True, exist_ok=True)
            probe = self.tmp / (".probe-" + uuid.uuid4().hex)
            probe.write_bytes(b"")
            probe.unlink()
        except OSError:
            return False
        return True

    def path(self, upload_id: uuid.UUID) -> Path:
        return self.root / str(upload_id)

    async def receive(
        self,
        chunks: AsyncIterator[bytes],
        upload_id: uuid.UUID,
        expected: int,
        timeout_s: float,
    ) -> Received:
        """Tulis badan ke berkas sementara sambil menghitung sha256. Berkas
        setengah jadi selalu dihapus. Memori: satu blok tulis saja."""
        part = self.tmp / f"{upload_id}.part"
        digest = hashlib.sha256()
        size = 0
        has_binary = False
        pending = bytearray()
        f = await run_in_threadpool(open, part, "xb")

        def write(block: bytes) -> bool:
            f.write(block)
            digest.update(block)
            return _BINARY_RE.search(block) is not None

        ok = False
        try:
            async with asyncio.timeout(timeout_s):
                async for chunk in chunks:
                    size += len(chunk)
                    if size > expected:
                        raise TooLarge
                    pending += chunk
                    if len(pending) >= WRITE_BLOCK:
                        has_binary |= await run_in_threadpool(write, bytes(pending))
                        pending.clear()
            if size != expected:
                raise Incomplete
            if pending:
                has_binary |= await run_in_threadpool(write, bytes(pending))
            await run_in_threadpool(_flush, f)
            ok = True
        except TimeoutError:
            raise Incomplete from None
        finally:
            f.close()
            if not ok:
                part.unlink(missing_ok=True)
        return Received(part, size, digest.digest(), has_binary)

    def keep(self, received: Received, upload_id: uuid.UUID) -> None:
        os.replace(received.path, self.path(upload_id))  # atomik, satu volume

    def remove(self, upload_id: uuid.UUID) -> bool:
        """True bila tidak ada lagi byte di disk. Kegagalan disapu ulang nanti."""
        try:
            self.path(upload_id).unlink(missing_ok=True)
        except OSError:
            return False
        return True

    def sweep_orphans(self, live: set[uuid.UUID], now_s: float | None = None) -> int:
        """Hapus berkas tanpa baris aktif yang sudah lebih tua dari satu jam."""
        if not self.root.is_dir():
            return 0
        cutoff = (now_s if now_s is not None else time.time()) - ORPHAN_AGE_S
        keep = {str(i) for i in live}
        removed = 0
        for folder, is_tmp in ((self.root, False), (self.tmp, True)):
            if not folder.is_dir():
                continue
            for entry in folder.iterdir():
                try:
                    if not entry.is_file() or (not is_tmp and entry.name in keep):
                        continue
                    if entry.stat().st_mtime < cutoff:
                        entry.unlink()
                        removed += 1
                except OSError:
                    continue
        return removed


def _flush(f) -> None:
    f.flush()
    os.fsync(f.fileno())
