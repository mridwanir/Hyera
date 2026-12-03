"""Postgres palsu dalam memori dengan semantik yang sama dengan PostgresStore."""

from __future__ import annotations

import dataclasses
import threading
import uuid
from datetime import datetime

from gateway.auth import PAIRING_MAX_FAILED_ATTEMPTS
from gateway.db import (
    AUDIT_RETENTION,
    PAIRING_RETENTION,
    Device,
    EnrollOutcome,
    EnrollResult,
    NewDevice,
    Owner,
    StoreUnavailable,
)


@dataclasses.dataclass
class _Code:
    code_hash: bytes
    user_id: uuid.UUID
    created_at: datetime
    expires_at: datetime
    used_at: datetime | None = None
    attempts: int = 0
    used_by_device: uuid.UUID | None = None


class FakeStore:
    def __init__(self):
        self.users: dict[uuid.UUID, tuple[str, datetime]] = {}
        self.devices: dict[uuid.UUID, dict] = {}
        self.codes: dict[bytes, _Code] = {}
        self.audit_rows: list[dict] = []
        self.down = False
        self.closed = False
        self._lock = threading.Lock()

    def _check(self):
        if self.down:
            raise StoreUnavailable("OperationalError")

    def _device(self, row: dict) -> Device:
        return Device(
            display_name=self.users[row["user_id"]][0],
            **{k: v for k, v in row.items() if k != "token_hash"},
        )

    def ping(self):
        self._check()

    def close(self):
        self.closed = True

    def get_owner(self):
        self._check()
        if not self.users:
            return None
        uid, (name, _) = min(self.users.items(), key=lambda kv: kv[1][1])
        return Owner(uid, name)

    def create_owner(self, display_name, now):
        self._check()
        uid = uuid.uuid4()
        self.users[uid] = (display_name, now)
        return Owner(uid, display_name)

    def create_pairing_code(self, user_id, code_hash, now, expires_at):
        self._check()
        with self._lock:
            for c in self.codes.values():
                if c.user_id == user_id and c.used_at is None and c.expires_at > now:
                    c.expires_at = now
            self.codes[code_hash] = _Code(code_hash, user_id, now, expires_at)

    def enroll(self, code_hash, new_device: NewDevice, now, max_devices):
        self._check()
        with self._lock:
            c = self.codes.get(code_hash)
            valid = (
                c is not None
                and c.used_at is None
                and c.expires_at > now
                and c.attempts < PAIRING_MAX_FAILED_ATTEMPTS
            )
            if not valid:
                for other in self.codes.values():
                    if (
                        other.used_at is None
                        and other.expires_at > now
                        and other.attempts < PAIRING_MAX_FAILED_ATTEMPTS
                    ):
                        other.attempts += 1
                return EnrollResult(EnrollOutcome.PAIRING_INVALID)
            active = sum(
                1
                for d in self.devices.values()
                if d["user_id"] == c.user_id
                and d["revoked_at"] is None
                and d["idle_expires_at"] > now
                and d["absolute_expires_at"] > now
            )
            if active >= max_devices:
                return EnrollResult(EnrollOutcome.DEVICE_LIMIT)
            if any(d["token_hash"] == new_device.token_hash for d in self.devices.values()):
                raise RuntimeError("unique violation token_hash")
            device_id = uuid.uuid4()
            row = dict(
                device_id=device_id,
                user_id=c.user_id,
                device_name=new_device.device_name,
                platform=new_device.platform,
                app_version=new_device.app_version,
                token_hash=new_device.token_hash,
                created_at=now,
                last_seen_at=now,
                idle_expires_at=new_device.idle_expires_at,
                absolute_expires_at=new_device.absolute_expires_at,
                revoked_at=None,
                revoke_reason=None,
            )
            self.devices[device_id] = row
            c.used_at = now
            c.used_by_device = device_id
            return EnrollResult(EnrollOutcome.OK, self._device(row))

    def get_device_by_token(self, token_hash):
        self._check()
        for row in self.devices.values():
            if row["token_hash"] == token_hash:
                return self._device(row)
        return None

    def touch_device(self, device_id, now, idle_expires_at):
        self._check()
        row = self.devices.get(device_id)
        if row and row["revoked_at"] is None:
            row["last_seen_at"] = now
            row["idle_expires_at"] = idle_expires_at

    def revoke_device(self, device_id, reason, now):
        self._check()
        row = self.devices.get(device_id)
        if row is None or row["revoked_at"] is not None:
            return False
        row["revoked_at"] = now
        row["revoke_reason"] = reason
        return True

    def list_devices(self):
        self._check()
        return [self._device(r) for r in sorted(self.devices.values(), key=lambda r: r["created_at"])]

    def audit(self, event, outcome, now, device_id=None, client_ip=None, correlation_id=None):
        self._check()
        self.audit_rows.append(
            dict(
                at=now,
                event=event,
                outcome=outcome,
                device_id=device_id,
                client_ip=client_ip,
                correlation_id=correlation_id,
            )
        )

    def purge(self, now):
        self._check()
        self.audit_rows = [r for r in self.audit_rows if r["at"] >= now - AUDIT_RETENTION]
        self.codes = {
            h: c
            for h, c in self.codes.items()
            if not (c.used_at is None and c.expires_at < now - PAIRING_RETENTION)
        }
