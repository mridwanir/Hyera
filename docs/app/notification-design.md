# Rancangan — Notifikasi Push (FCM) dan Inbox Proaktif App

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DISETUJUI` · Rancangan supervisor 20 Des 2026, direvisi setelah tinjauan System Architect (`HYERA-COLLAB-027`, §10). **Keputusan owner N1–N3 (§10.3) disetujui 20 Des 2026** |
| Basis | [ADR-ROADMAP-002](../roadmap/ADR-ROADMAP-002-read-model-dan-app-first.md) K2 (App-first) dan K3 (FCM: push hanya sinyal, Gateway pemilik transport, App mengambil inbox saat resume). Juga `HYERA-COLLAB-023` (invalidasi cache berbasis event, terpisah dari FCM), [app-track.md](../roadmap/app-track.md) App v0.4 (token registry, izin, payload minimal, fallback Telegram), dan [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md) (outbox ditunda) |
| Target | `gateway-v0.5.0` + `app-v0.5.0` (ditetapkan owner 20 Des 2026, [app-track §15.5](../roadmap/app-track.md#155-detailed-app-roadmap-v01v05)). Bagian Core baru dikerjakan **setelah tag Astrid `v0.4.0`** |

## 1. Masalah yang diselesaikan

1. ~~Pesan proaktif belum ada di App.~~ **Koreksi (§10.1):** briefing, check-in, dan review mingguan **sudah** diproyeksikan ke riwayat App sejak Astrid tahap A–E (sub-workflow *Project Proactive Message*, perbaikan `F-ALANA-72`). Yang belum ada adalah **sinyal** saat App tertutup. Klaim "Telegram saja" di versi awal dokumen ini dan di `HYERA-COLLAB-026` keliru.
2. **Owner tidak tahu kapan jawaban yang lama sudah siap.** Contohnya jawaban lampiran yang memakan waktu hingga 420 detik. App hanya polling selama layar terbuka.
3. **Belum ada pengingat yang bisa sampai saat App tertutup.** Contohnya konfirmasi yang hampir kedaluwarsa, lalu nanti blok waktu (Astrid lanjutan).

## 2. Prinsip (dari K3)

- **Push hanya sinyal.** Payload hanya berisi `kind`, `event_ref`, dan `collapse_key`. Tidak ada teks pesan, agenda, nama tugas, atau angka. Teks notifikasi di HP bersifat generik dan dibuat App berdasarkan `kind`. Alasannya, payload melewati server Google.
- **Isi diambil App** dari Gateway (inbox/riwayat) saat notifikasi diketuk atau App dibuka. Otorisasi selalu lewat token perangkat yang biasa, tidak pernah lewat push.
- **Gateway pemilik transport:**
  - outbox,
  - dedup per `(event_ref, device)`,
  - retry terbatas,
  - jam tenang WIB,
  - pencabutan token yang tidak valid.
- **Tidak dijamin sampai.** App selalu mengambil ulang inbox saat resume, jadi push yang hilang hanya berarti terlambat, bukan pesan yang hilang.

## 3. Arsitektur

```
Core (n8n) ──POST internal /internal/v1/proactive──► Gateway ──simpan──► hyera_messages (role=assistant, origin=proactive)
                                                       │
                                     job selesai (internal Gateway)
                                                       ▼
                                          hyera_notification_outbox ──worker──► FCM HTTP v1 ──► HP
                                                                                              │
App (resume / ketuk notifikasi) ── GET /api/v1/conversations/... (riwayat, sudah ada) ◄────────┘
```

| Komponen | Isi |
| :--- | :--- |
| `hyera_push_tokens` | `device_id`, `token` (rahasia, tidak pernah di log), `platform`, `created_at`, `last_seen_at`, `revoked_at`. Satu token aktif per perangkat. Dicabut saat logout, saat perangkat dicabut, atau saat FCM membalas `UNREGISTERED` |
| `hyera_notification_outbox` | `event_ref` (idempotency), `device_id`, `kind`, `collapse_key`, `status` (`pending\|sent\|deferred\|failed\|dropped`), `attempts`, `next_attempt_at`, `created_at`. Retensi 30 hari |
| Endpoint App | `PUT /api/v1/devices/me/push-token` (daftar/perbarui), `DELETE …/push-token`. Capability `push_notifications` di `capabilities` respons `GET /api/v1/me` |
| Endpoint internal (listener 8081, token internal) | `POST /internal/v1/proactive` dengan isi `{event_ref, kind, text (format aman), task_refs?, created_at}`. Gateway menyimpan pesan ke percakapan tunggal owner, lalu membuat entri outbox |
| Worker | Kirim lewat FCM HTTP v1 memakai service account di `.env` server (bukan repo). Retry maks 3 kali dengan backoff. Dalam jam tenang, entri menjadi `deferred` sampai jam tenang berakhir. `collapse_key` per `kind` supaya notifikasi tidak menumpuk |
| App | Dependensi `firebase_messaging` (perlu OK owner). Izin `POST_NOTIFICATIONS` (Android 13+) diminta **dalam konteks**, bukan saat startup, dan penolakan tidak memblokir Chat. Ada dua channel: "Pesan HYERA" dan "Pengingat". Notifikasi berstatus privat di layar kunci. Ketuk notifikasi membuka Chat di pesan terkait. Saat App di depan, tidak ada notifikasi sistem; cukup segarkan riwayat |

## 4. Jenis notifikasi (usulan awal)

| `kind` | Pemicu | Teks generik di HP |
| :--- | :--- | :--- |
| `reply_ready` | Job chat selesai saat App di latar belakang | "HYERA sudah menjawab." |
| `briefing` | Morning Briefing | "Briefing pagimu siap." |
| `checkin` | Check-in | "HYERA ingin menanyakan kabar harimu." |
| `weekly_review` | Weekly Review | "Ringkasan mingguanmu siap." |
| `confirmation_expiring` | Konfirmasi tertunda < 10 menit sebelum kedaluwarsa (opsional, N2) | "Ada konfirmasi yang menunggu." |

Pengingat blok waktu baru ditambahkan bersama Astrid lanjutan.

## 5. Transisi Telegram

- Selama App-first tahap A dan sebelum keputusan tahap C, pesan proaktif dikirim ke **keduanya**: Telegram seperti sekarang, dan App (inbox + push).
- Tahap C (mematikan kiriman rutin Telegram) tetap butuh keputusan owner terpisah setelah 7 hari App-first berhasil.
- Perubahan workflow Briefing/Check-in/Weekly Review untuk menambah langkah "kirim ke Gateway" baru dikerjakan **setelah tag Astrid `v0.4.0`** (aturan observasi 21–27 Des).

## 6. Invalidasi cache Finance (tindak lanjut 023)

Setelah tulis keuangan berhasil, Core boleh mengirim event `finance_changed` ke endpoint internal, tanpa nominal. Gateway menghapus cache baca milik owner. Event ini **tidak** memicu push dan terpisah dari outbox. Bersifat opsional dan masuk di tahap yang sama.

## 7. Tahapan (STOP per tahap)

| Tahap | Isi | Bisa dimulai |
| :--- | :--- | :--- |
| N-A | Gateway: tabel token + outbox, endpoint token, worker dengan pengirim palsu (fake sender) di test, `reply_ready` dari job internal | Setelah keputusan owner. Tidak menyentuh Core |
| N-B | App: dependensi FCM, alur izin, daftar/cabut token, penanganan ketuk notifikasi, `reply_ready` | Setelah N-A dan setelah owner menyiapkan proyek Firebase |
| N-C | Core → Gateway `POST /internal/v1/proactive` untuk briefing/check-in/weekly review (dikirim ke keduanya); pesan proaktif tampil di Chat App | **Setelah tag Astrid `v0.4.0`** |
| N-D | `confirmation_expiring`, `finance_changed` (opsional) | Setelah N-C stabil |

## 8. Keputusan owner

| # | Pertanyaan | Usulan supervisor |
| :--- | :--- | :--- |
| N1 | Pakai FCM (Google/Firebase)? Alternatifnya UnifiedPush/ntfy self-host, yang butuh aplikasi distributor terpisah dan lebih boros baterai | **FCM.** Owner membuat proyek Firebase. `google-services.json` dan service account **tidak masuk repo**: disalin saat build dan disimpan di `.env` server |
| N2 | Jenis notifikasi tahap pertama | `reply_ready`, `briefing`, `checkin`, `weekly_review`. `confirmation_expiring` ditunda |
| N3 | Jam tenang (WIB) | **21.00–06.00**. Notifikasi ditunda, tidak dibuang. `reply_ready` dari permintaan owner sendiri tetap dikirim |
| N4 | Teks di layar kunci | Generik seperti tabel §4, tanpa isi pesan |
| N5 | Pesan proaktif di App selama transisi | Dikirim ke **Telegram dan App** sampai keputusan tahap C |
| N6 | Pesan proaktif di App tampil sebagai apa? | Pesan HYERA biasa di Chat (satu percakapan), diberi label kecil "Briefing"/"Check-in". Activity menyusul |

## 9. Risiko

| Risiko | Mitigasi |
| :--- | :--- |
| Isi sensitif bocor lewat Google/layar kunci | Payload tanpa isi, teks generik, visibilitas privat |
| Spam/duplikat | Dedup `event_ref`, `collapse_key`, jam tenang |
| Token bocor | Tidak di log, tidak di respons, dicabut saat logout/revoke |
| Push gagal diam-diam | Inbox diambil saat resume; status outbox tercatat |
| Balasan "ya" ke pesan proaktif di App mengikat konfirmasi yang salah | Pesan proaktif memakai `taskRefs` dan aturan reply binding yang sama dengan Telegram (`F-ALANA-55`); diuji di N-C |


## 10. Revisi setelah tinjauan System Architect (`HYERA-COLLAB-027`, 20 Des 2026)

### 10.1 Koreksi fakta
Pesan proaktif sudah tersimpan di `hyera_messages` dan tampil di App (sub-workflow *Project Proactive Message*). Karena itu:
- `POST /internal/v1/proactive` **tidak** dipakai untuk menyimpan pesan kedua. Pesan tetap satu, dan Activity kelak hanya menjadi proyeksi baca dari pesan yang sama.
- **N-C diperkecil** menjadi "sinyal push untuk pesan proaktif yang sudah tersimpan". Ada dua opsi, dan pilihannya ditentukan saat brief:
  - (a) Gateway mendeteksi baris proaktif baru di `hyera_messages` (database bersama, kursor `sequence`). Opsi ini tidak mengubah workflow.
  - (b) Sub-workflow proaktif mengirim event `{event_ref, kind}` ke endpoint internal **setelah** pesan tersimpan. Opsi ini mengubah workflow, jadi baru boleh setelah tag Astrid.
- Sebelum N-C: audit jalur proaktif dan binding balasan yang sudah ada, supaya tidak ada pesan, memori, atau pending yang tergandakan.

### 10.2 Aturan tambahan dari 027 (mengikat brief)
- **Binding balasan (A1):**
  - "ya" yang membalas briefing **bukan** persetujuan. Hanya konfirmasi pending yang valid (belum kedaluwarsa, target dan kanal sesuai, pratinjau deterministik) yang boleh dieksekusi.
  - Tanpa binding yang jelas, HYERA bertanya klarifikasi.
  - Uji `F-ALANA-55` dengan dua konfirmasi, dua perangkat, dan dua kanal.
- **Idempotensi (A2):**
  - `event_ref` stabil per kejadian logis dan unik dalam lingkup owner.
  - Payload identik dengan ref yang sama mengembalikan hasil sebelumnya. Payload berbeda dengan ref yang sama berarti konflik.
  - Pesan dan event outbox ditulis atomik dalam satu transaksi.
  - Delivery dicatat terpisah per perangkat. Status `sent` berarti provider menerima, **bukan** dibaca.
- **Worker (A3):**
  - Asyncio di Gateway, outbox Postgres dengan klaim atomik + lease (`lease_until`, `next_attempt_at`, `expires_at`), dipulihkan saat restart.
  - Tidak menahan transaksi selama panggilan HTTP.
  - Backoff + jitter, menghormati `Retry-After`. Batasnya 3 retry setelah percobaan awal, dan hanya untuk galat transien.
  - `UNREGISTERED` mencabut token yang tepat saja. Galat auth/konfigurasi menghentikan pengiriman dan memberi tahu operator.
  - Tidak ada klaim exactly-once. App melakukan dedup per `event_ref`.
- **Jam tenang dan pengelompokan (A4):**
  - Jam tenang 21.00–06.00 WIB dievaluasi saat klaim dan sebelum kirim. Selama jam tenang pesan tetap masuk riwayat, hanya push yang ditunda.
  - Pengecualian `reply_ready` hanya untuk job yang dimulai owner dari App.
  - Setelah jam tenang berakhir, sinyal digabung (tanpa ledakan backlog). Sinyal yang usang dibuang, pesannya tidak.
  - Satu atau dua grup collapse (reply/proaktif). Urutan tidak dijamin, jadi App sinkron dengan kursor stabil.
- **Privasi (A5):**
  - Payload berisi sinyal generik + ref opaque yang tidak memberi otorisasi. `kind` kasar hanya bila diperlukan untuk channel.
  - Notifikasi generik bisa tampil tanpa jaringan. Layar kunci privat dan tanpa aksi balas.
  - Ketuk notifikasi → autentikasi biasa → ambil lewat Gateway. Bila offline, tampilkan pesan gagal yang aman.
  - Service account dengan hak minimum disimpan di server saja. Token tidak masuk log/analytics/crash report. Tanpa SDK analytics.
- **Tahapan (A6):**
  - N-A dan N-B memakai pesan sintetis.
  - N-C hanya setelah tag Astrid, dengan STOP dan approval.
  - App-first tahap C butuh approval tersendiri setelah uji end-to-end (retry, restart, offline, revoke, paritas binding).
  - Ada feature flag untuk rollback transport.
  - `finance_changed` terpisah dari FCM.

### 10.3 Keputusan owner (pengganti N1–N6)
| # | Keputusan | Usulan supervisor |
| :--- | :--- | :--- |
| N1 | Dependensi `firebase_messaging` + proyek Firebase + service account | Ya; disiapkan owner saat N-B |
| N2 | Jam tenang 21–06, pengecualian `reply_ready` (hanya dari App), expiry/grouping, dua channel, layar kunci generik | Ya |
| N3 | Scope: N-A/N-B dirancang dan dibangun setelah keputusan ini; N-C setelah tag Astrid (opsi a/b ditentukan saat brief); App-first C keputusan terpisah | Ya |


**Disetujui owner 20 Des 2026:** N1 (Firebase), N2 (jam tenang 21–06, pengecualian `reply_ready` dari App, layar kunci generik, dua channel), N3 (N-A/N-B setelah keputusan ini; N-C setelah tag Astrid; App-first C terpisah).
