"""Berkas sintetis kecil untuk uji titipan (tidak ada data nyata)."""

from __future__ import annotations

import io
import zipfile

PDF = b"%PDF-1.7\n1 0 obj<<>>endobj\n%%EOF\n"
JPEG = b"\xff\xd8\xff\xe0\x00\x10JFIF\x00" + b"\x00" * 32
PNG = b"\x89PNG\r\n\x1a\n" + b"\x00" * 32
WEBP = b"RIFF\x24\x00\x00\x00WEBPVP8 " + b"\x00" * 32
CSV = b"tanggal,keterangan,jumlah\r\n2026-12-01,Contoh,10000\r\n"
OGG = b"OggS\x00\x02" + b"\x00" * 32
MP3_ID3 = b"ID3\x04\x00\x00\x00\x00\x00\x00" + b"\x00" * 32
MP3_FRAME = b"\xff\xfb\x90\x00" + b"\x00" * 32
WEBM = b"\x1a\x45\xdf\xa3\x9f\x42\x86\x81\x01\x42\x82\x84webm" + b"\x00" * 32
XLS = bytes.fromhex("D0CF11E0A1B11AE1") + b"\x00" * 504 + "Workbook\0".encode("utf-16-le")
DOC_OLE = bytes.fromhex("D0CF11E0A1B11AE1") + b"\x00" * 504 + "WordDocument\0".encode("utf-16-le")


def ftyp(major: bytes, *compatible: bytes) -> bytes:
    body = b"ftyp" + major + b"\x00\x00\x00\x00" + b"".join(compatible)
    return (len(body) + 4).to_bytes(4, "big") + body + b"\x00" * 32


M4A = ftyp(b"M4A ", b"mp42", b"isom")
M4A_ANDROID = ftyp(b"mp42", b"isom", b"mp42")
HEIC = ftyp(b"heic", b"mif1", b"heic")
AVIF = ftyp(b"avif", b"mif1", b"miaf")


def zip_bytes(*names: str) -> bytes:
    out = io.BytesIO()
    with zipfile.ZipFile(out, "w") as z:
        for n in names:
            z.writestr(n, "<x/>")
    return out.getvalue()


XLSX = zip_bytes("[Content_Types].xml", "xl/workbook.xml", "xl/worksheets/sheet1.xml")
XLSM = zip_bytes("[Content_Types].xml", "xl/workbook.xml", "xl/vbaProject.bin")
DOCX = zip_bytes("[Content_Types].xml", "word/document.xml")

XLSX_MIME = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
