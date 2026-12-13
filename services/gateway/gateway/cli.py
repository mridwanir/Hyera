"""CLI server (design §5, §8). Dijalankan owner lewat SSH:

    docker exec -it hyera-gateway python -m gateway init-owner --name "Nama"
    docker exec -it hyera-gateway python -m gateway init-conversation
    docker exec -it hyera-gateway python -m gateway pair
    docker exec -it hyera-gateway python -m gateway devices
    docker exec -it hyera-gateway python -m gateway revoke <device_id>
    docker exec -it hyera-gateway python -m gateway sweep-uploads

`python -m gateway serve` adalah perintah container (listener publik + internal).

Output CLI hanya ke terminal owner; tidak ada token yang pernah dicetak.
Kode pairing dicetak sekali (QR + teks) karena memang itu tujuannya.
"""

from __future__ import annotations

import argparse
import io
import sys
import uuid
from datetime import datetime, timedelta, timezone
from typing import Callable, TextIO

from . import auth
from .db import LEGACY_BINDING, PERSONAL_CONVERSATION, PostgresStore, Store, StoreUnavailable
from .uploads import UploadArea
from .workers import sweep_uploads

Clock = Callable[[], datetime]


def _utcnow() -> datetime:
    return datetime.now(timezone.utc)


def render_qr(text: str) -> str:
    """QR sebagai teks ASCII/Unicode untuk terminal (tanpa Pillow)."""
    import qrcode

    qr = qrcode.QRCode(border=2, error_correction=qrcode.constants.ERROR_CORRECT_M)
    qr.add_data(text)
    qr.make(fit=True)
    buf = io.StringIO()
    qr.print_ascii(out=buf, invert=True)
    return buf.getvalue()


# Asia/Jakarta tanpa DST; tidak bergantung pada tzdata di image slim.
WIB = timezone(timedelta(hours=7), "WIB")


def _local(dt: datetime) -> str:
    return dt.astimezone(WIB).strftime("%Y-%m-%d %H:%M %Z")


def cmd_init_owner(store: Store, args, out: TextIO, clock: Clock) -> int:
    owner = store.get_owner()
    if owner is not None:
        out.write(f"Owner sudah ada: {owner.display_name}. Tidak ada perubahan.\n")
        return 0
    name = args.name.strip()
    if not 1 <= len(name) <= 40:
        out.write("Nama harus 1-40 karakter.\n")
        return 2
    owner = store.create_owner(name, clock())
    store.audit("init_owner", "ok", clock())
    out.write(f"Owner dibuat: {owner.display_name}\n")
    return 0


def cmd_init_conversation(store: Store, args, out: TextIO, clock: Clock) -> int:
    owner = store.get_owner()
    if owner is None:
        out.write("Belum ada owner. Jalankan dulu: python -m gateway init-owner --name <nama>\n")
        return 1
    now = clock()
    if store.create_conversation(owner.user_id, PERSONAL_CONVERSATION, LEGACY_BINDING, now):
        store.audit("init_conversation", "ok", now)
        out.write(f"Percakapan {PERSONAL_CONVERSATION} dibuat.\n")
    else:
        out.write(f"Percakapan {PERSONAL_CONVERSATION} sudah ada. Tidak ada perubahan.\n")
    return 0


def cmd_pair(store: Store, args, out: TextIO, clock: Clock, pepper: bytes) -> int:
    owner = store.get_owner()
    if owner is None:
        out.write("Belum ada owner. Jalankan dulu: python -m gateway init-owner --name <nama>\n")
        return 1
    now = clock()
    store.purge(now)
    code = auth.generate_pairing_code()
    expires_at = now + auth.PAIRING_TTL
    store.create_pairing_code(owner.user_id, auth.hash_pairing_code(pepper, code), now, expires_at)
    store.audit("pair_created", "ok", now)
    if not args.no_qr:
        out.write(render_qr(auth.pairing_qr_payload(code)))
        out.write("\n")
        out.write("Pindai QR di atas dari aplikasi HYERA, atau ketik kode cadangan:\n\n")
    else:
        out.write("Ketik kode ini di aplikasi HYERA:\n\n")
    out.write(f"    {auth.format_pairing_code(code)}\n\n")
    out.write(
        f"Berlaku sampai {_local(expires_at)} (10 menit), sekali pakai, "
        f"hangus setelah {auth.PAIRING_MAX_FAILED_ATTEMPTS} percobaan salah.\n"
        "Kode pairing sebelumnya yang belum terpakai sudah dihanguskan.\n"
    )
    return 0


def cmd_devices(store: Store, args, out: TextIO, clock: Clock) -> int:
    now = clock()
    devices = store.list_devices()
    if not devices:
        out.write("Belum ada perangkat terdaftar.\n")
        return 0
    header = f"{'DEVICE_ID':36}  {'NAMA':20}  {'VERSI':12}  {'TERDAFTAR':20}  {'TERAKHIR':20}  {'BERLAKU S/D':20}  STATUS\n"
    out.write(header)
    for d in devices:
        if d.revoked_at is not None:
            status = f"dicabut ({d.revoke_reason or '-'})"
        elif not d.is_active(now):
            status = "kedaluwarsa"
        else:
            status = "aktif"
        expiry = auth.effective_expiry(d.idle_expires_at, d.absolute_expires_at)
        out.write(
            f"{str(d.device_id):36}  {d.device_name[:20]:20}  {d.app_version[:12]:12}  "
            f"{_local(d.created_at):20}  {_local(d.last_seen_at):20}  {_local(expiry):20}  {status}\n"
        )
    active = sum(1 for d in devices if d.is_active(now))
    out.write(f"\nAktif: {active}/{auth.MAX_ACTIVE_DEVICES}\n")
    return 0


def cmd_revoke(store: Store, args, out: TextIO, clock: Clock) -> int:
    try:
        device_id = uuid.UUID(args.device_id)
    except ValueError:
        out.write("device_id harus UUID lengkap (lihat: python -m gateway devices).\n")
        return 2
    now = clock()
    if store.revoke_device(device_id, args.reason, now):
        store.audit("revoke", "ok", now, device_id)
        out.write(f"Perangkat {device_id} dicabut. Token-nya langsung ditolak (401).\n")
        return 0
    out.write("Perangkat tidak ditemukan atau sudah dicabut.\n")
    return 1


def cmd_sweep_uploads(store: Store, args, out: TextIO, clock: Clock, upload_dir: str) -> int:
    n = sweep_uploads(store, UploadArea(upload_dir), clock(), lambda **_: None)
    out.write(f"Titipan kedaluwarsa yang dihapus: {n}.\n")
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(prog="python -m gateway", description="HYERA Gateway CLI")
    sub = p.add_subparsers(dest="command", required=True)

    s = sub.add_parser("init-owner", help="buat user owner (sekali)")
    s.add_argument("--name", default="Owner", help="nama tampilan di aplikasi (1-40 karakter)")

    sub.add_parser("init-conversation", help="buat percakapan personal-default (idempoten)")

    s = sub.add_parser("pair", help="buat kode pairing QR sekali pakai (10 menit)")
    s.add_argument("--no-qr", action="store_true", help="cetak kode teks saja")

    sub.add_parser("devices", help="daftar perangkat (tanpa token)")

    s = sub.add_parser("revoke", help="cabut perangkat")
    s.add_argument("device_id")
    s.add_argument("--reason", default="revoked_by_owner", help="alasan singkat")

    sub.add_parser("sweep-uploads", help="hapus titipan berkas kedaluwarsa sekarang")
    sub.add_parser("serve", help="jalankan server (perintah container)")
    return p


def main(
    argv: list[str] | None = None,
    store: Store | None = None,
    settings: auth.Settings | None = None,
    out: TextIO = sys.stdout,
    clock: Clock = _utcnow,
) -> int:
    args = build_parser().parse_args(argv)
    try:
        settings = settings or auth.Settings.from_env()
    except auth.ConfigError as exc:
        out.write(f"Konfigurasi: {exc}\n")
        return 2
    if args.command == "serve":
        from .server import run

        run(settings)
        return 0
    owns = store is None
    try:
        if store is None:
            store = PostgresStore(settings.db_url, min_size=1, max_size=1)
        if args.command == "init-owner":
            return cmd_init_owner(store, args, out, clock)
        if args.command == "init-conversation":
            return cmd_init_conversation(store, args, out, clock)
        if args.command == "pair":
            return cmd_pair(store, args, out, clock, settings.token_pepper)
        if args.command == "devices":
            return cmd_devices(store, args, out, clock)
        if args.command == "revoke":
            return cmd_revoke(store, args, out, clock)
        if args.command == "sweep-uploads":
            return cmd_sweep_uploads(store, args, out, clock, settings.upload_dir)
        return 2
    except StoreUnavailable:
        out.write("Database tidak terjangkau. Periksa GATEWAY_DB_URL dan jaringan.\n")
        return 3
    finally:
        if owns and store is not None:
            store.close()
