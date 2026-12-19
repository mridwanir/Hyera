"""Rate limit in-memory, satu proses (design §6).

- auth/enroll: 10 percobaan per 15 menit per IP tailnet.
- auth/enroll: 20 kegagalan per jam secara global; melewati itu enroll dikunci 1 jam.
- Endpoint lain: 120 per menit per perangkat (atau per IP bila tanpa auth).
"""

from __future__ import annotations

import math
import threading
from collections import deque
from dataclasses import dataclass, field

ENROLL_PER_IP = (10, 15 * 60)
ENROLL_GLOBAL_FAILURES = (20, 60 * 60)
ENROLL_LOCKOUT_SECONDS = 60 * 60
DEFAULT_PER_KEY = (120, 60)
# POST /messages per perangkat (design §11, GW15).
MESSAGES_PER_MINUTE = (10, 60)
MESSAGES_PER_DAY = (300, 24 * 60 * 60)
# POST /uploads per perangkat (design v0.3 §4.4b, R7).
UPLOADS_PER_MINUTE = (20, 60)
UPLOADS_PER_DAY = (200, 24 * 60 * 60)

# GET /finance/* per perangkat (gateway-v0.4, brief §2); bisa diatur lewat env.
READS_PER_MINUTE = (30, 60)

# Batas jumlah kunci yang dilacak agar memori tetap kecil.
_MAX_KEYS = 4096


class SlidingWindow:
    def __init__(self, limit: int, window_s: float):
        self.limit = limit
        self.window_s = window_s
        self._hits: dict[str, deque[float]] = {}
        self._lock = threading.Lock()

    def _prune(self, q: deque[float], now: float) -> None:
        cutoff = now - self.window_s
        while q and q[0] <= cutoff:
            q.popleft()

    def hit(self, key: str, now: float) -> float:
        """Catat satu hit. Kembalikan 0 bila diizinkan, atau detik Retry-After."""
        with self._lock:
            q = self._hits.get(key)
            if q is None:
                if len(self._hits) >= _MAX_KEYS:
                    self._evict(now)
                q = self._hits[key] = deque()
            self._prune(q, now)
            if len(q) >= self.limit:
                return max(1.0, q[0] + self.window_s - now)
            q.append(now)
            return 0.0

    def count(self, key: str, now: float) -> int:
        with self._lock:
            q = self._hits.get(key)
            if not q:
                return 0
            self._prune(q, now)
            return len(q)

    def _evict(self, now: float) -> None:
        for k in list(self._hits):
            self._prune(self._hits[k], now)
            if not self._hits[k]:
                del self._hits[k]
        if len(self._hits) >= _MAX_KEYS:
            # Masih penuh: buang kunci tertua.
            oldest = min(self._hits, key=lambda k: self._hits[k][-1])
            del self._hits[oldest]


@dataclass
class RateLimiter:
    enroll_ip: SlidingWindow = field(default_factory=lambda: SlidingWindow(*ENROLL_PER_IP))
    enroll_failures: SlidingWindow = field(
        default_factory=lambda: SlidingWindow(*ENROLL_GLOBAL_FAILURES)
    )
    default: SlidingWindow = field(default_factory=lambda: SlidingWindow(*DEFAULT_PER_KEY))
    messages_minute: SlidingWindow = field(
        default_factory=lambda: SlidingWindow(*MESSAGES_PER_MINUTE)
    )
    messages_day: SlidingWindow = field(default_factory=lambda: SlidingWindow(*MESSAGES_PER_DAY))
    uploads_minute: SlidingWindow = field(
        default_factory=lambda: SlidingWindow(*UPLOADS_PER_MINUTE)
    )
    uploads_day: SlidingWindow = field(default_factory=lambda: SlidingWindow(*UPLOADS_PER_DAY))
    reads_minute: SlidingWindow = field(default_factory=lambda: SlidingWindow(*READS_PER_MINUTE))
    _lock_until: float = 0.0

    def check_enroll(self, client_ip: str, now: float) -> int:
        """0 bila boleh lanjut, selain itu detik Retry-After (bulat ke atas)."""
        if now < self._lock_until:
            return math.ceil(self._lock_until - now)
        return math.ceil(self.enroll_ip.hit(client_ip, now))

    def record_enroll_failure(self, now: float) -> None:
        g = self.enroll_failures
        if g.hit("global", now) or g.count("global", now) >= g.limit:
            self._lock_until = max(self._lock_until, now + ENROLL_LOCKOUT_SECONDS)

    def check_message(self, key: str, now: float) -> int:
        """Batas kirim pesan per perangkat. Hit harian hanya dicatat bila menit lolos."""
        minute = self.messages_minute.hit(key, now)
        if minute:
            return math.ceil(minute)
        day = self.messages_day.hit(key, now)
        if day:
            # Hit menit yang sudah tercatat tidak dikembalikan: sisi aman.
            return math.ceil(day)
        return 0

    def check_upload(self, key: str, now: float) -> int:
        minute = self.uploads_minute.hit(key, now)
        if minute:
            return math.ceil(minute)
        day = self.uploads_day.hit(key, now)
        return math.ceil(day) if day else 0

    def check_read(self, key: str, now: float) -> int:
        """Setiap permintaan baca dihitung: cache hit dan bypass juga."""
        return math.ceil(self.reads_minute.hit(key, now))

    def check_default(self, key: str, now: float) -> int:
        return math.ceil(self.default.hit(key, now))
