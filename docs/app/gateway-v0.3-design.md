# Rancangan `gateway-v0.3.0` + Core `v0.3.12` — Berkas dan Voice Note dari App

| Atribut | Keterangan |
| :--- | :--- |
| Status | `DIRILIS` 15 Des 2026 (tag `gateway-v0.3.0`) · **Rancangan disetujui owner 13 Desember 2026 (GW21–GW28, §11).** Spike Fase 1 selesai (§9.1); uji unggah Tailscale saat deploy (keputusan owner). Brief: [gateway](agent-prompt-gateway-v0.3.0.md), [Core v0.3.12](../alana/agent-prompt-v0.3.12.md) |
| Keputusan owner yang sudah ada | 13 Des 2026: **ikuti alur Telegram**; gateway menitipkan berkas sementara, n8n mengambilnya seperti mengunduh dari Telegram; maks **20 MB** per berkas; dihapus segera setelah diproses, paling lama **24 jam** bila gagal |
| Pasangan | App: `app-v0.3.x` (lampiran, berbagi dari aplikasi lain, voice note) mengikuti desain Aurora `app-design-v2.0` Slice A (D8–D10). Core: rilis kecil `v0.3.12` "pintu berkas App" |
| Acuan | [gateway-v0.2-design.md](gateway-v0.2-design.md) (transport, job, idempotency), [ADR-APP-002](ADR-APP-002-api-gateway-security.md), [ADR-APP-005](ADR-APP-005-retention-cache-rollback.md), Core [v0.3.0](../alana/v0.3.0-implementation-fase2-6.md)/[v0.3.2](../alana/v0.3.2-design.md)/[v0.3.3](../alana/v0.3.3-design.md)/[v0.3.4](../alana/v0.3.4-design.md), [keamanan.md §11](../roadmap/keamanan.md) |

---

## 1. Tujuan

Owner bisa mengirim **dokumen, foto, dan voice note** dari App, termasuk berkas yang dibagikan dari aplikasi lain, dan HYERA memprosesnya **persis seperti di Telegram**: PDF dibaca per halaman, foto/scan di-OCR, spreadsheet dibaca, voice note ditranskripsi, berkas diarsipkan ke Drive, dan guard dokumen 10 menit berlaku.

## 2. Prinsip: pakai ulang pipeline Telegram

Di Telegram, server Telegram menyimpan berkas; Core hanya menerima `file_id` lalu mengunduhnya lewat node Telegram *Get File* di dalam sub-workflow ekstraksi. App tidak punya penyimpanan seperti itu, jadi **gateway menjadi pengganti server Telegram**: menyimpan sementara dan menyediakan unduhan internal untuk n8n.

| Langkah | Telegram (sekarang) | App (rancangan ini) |
| :--- | :--- | :--- |
| Berkas disimpan | Server Telegram | Gateway, folder volume privat |
| Penanda berkas | `file_id`, `file_unique_id` | `file_id = app:<upload_id>`, `file_unique_id = sha256` |
| Core mengunduh | Node Telegram *Get File* | HTTP GET ke endpoint **internal** gateway (jaringan Docker `hyera-net`, berautentikasi) |
| Proses (PDF, OCR, spreadsheet, transkripsi, arsip Drive, guard dokumen) | Sub-workflow yang ada | **Sub-workflow yang sama**; hanya langkah unduh bercabang |
| Batas | 20 MB (batas unduh bot), album maks 5 foto | Sama |
| Hapus | Diatur Telegram | Gateway menghapus segera setelah Core selesai; penyapu menghapus sisa ≤ 24 jam |

## 3. Arsitektur

```mermaid
flowchart LR
    APP[App] -- 1 POST /api/v1/uploads (Bearer perangkat) --> GW[Gateway]
    GW -- simpan --> VOL[(volume uploads)]
    APP -- 2 POST /api/v1/messages + attachments --> GW
    GW -- 3 dispatch + metadata lampiran (Bearer + HMAC) --> N8N[App Intake → PA]
    N8N -- 4 GET /internal/v1/uploads/id (token internal) --> GW
    N8N -- 5 sub-workflow ekstraksi yang ada --> CORE[PDF / OCR / Sheet / Transkripsi / Drive]
    N8N -- 6 DELETE /internal/v1/uploads/id --> GW
```

- Unggah **terpisah** dari kirim pesan: berkas besar tidak menahan job chat, unggah bisa diulang aman, dan `POST /messages` tetap kecil (16 KB).
- Endpoint internal **tidak** bisa dicapai dari HP: dilayani pada port terpisah yang hanya terikat ke `hyera-net` (tidak lewat Tailscale Serve), dan tetap mewajibkan token internal.

## 4. Kontrak API (tambahan pada `/api/v1`, tidak ada perubahan yang memecah App lama)

### 4.1 `POST /api/v1/uploads` → `201`

- Badan: **byte berkas mentah** (bukan multipart) dengan header `Content-Type` (MIME yang diklaim), `X-Upload-Name` (nama berkas, URL-encoded), `Idempotency-Key` (= `client_upload_id`, `^[A-Za-z0-9_-]{8,64}$`), `Content-Length` wajib.
- Gateway menulis **streaming ke disk** (tidak menampung di RAM; container tetap < 256 MB), menghitung sha256, lalu **mengendus jenis dari isi** (magic bytes). Jenis yang diklaim dan yang terendus harus cocok dalam satu kelompok.
- Batas: ≤ 20 MB per berkas; ≤ 10 unggahan belum terpakai per perangkat; total titipan ≤ 500 MB (gateway menolak sebelum disk penuh).
- Idempotent: kunci + sha256 sama → `200` dengan `upload_id` yang sama; kunci sama isi beda → `409 idempotency_conflict`.
- Jawaban: `{ upload_id, kind, mime, name, size, sha256, expires_at }`. `kind` ∈ `pdf`, `image`, `spreadsheet`, `audio`, `other`.

| Kelompok | MIME yang diterima | `kind` | Diproses Core |
| :--- | :--- | :--- | :--- |
| PDF | `application/pdf` | `pdf` | Baca per halaman; scan → OCR |
| Gambar | `image/jpeg`, `image/png`, `image/webp`, `image/heic` | `image` | OCR / pemahaman gambar |
| Spreadsheet | XLSX, XLS, CSV | `spreadsheet` | Baca + total deterministik |
| Audio | `audio/mp4` (m4a/AAC), `audio/ogg` (opus), `audio/mpeg`, `audio/webm` | `audio` | Transkripsi (sama dengan voice Telegram) |
| Lainnya (GW24) | lihat §11 | `other` | Arsip Drive saja |

### 4.2 `POST /api/v1/messages` (perluasan)

- Field baru opsional `attachments`: daftar `upload_id`. `text` menjadi opsional bila ada lampiran (seperti *caption* Telegram); `type` ∈ `text`, `attachment`, `voice`.
- Aturan per pesan, meniru Telegram: **1 dokumen** (pdf/spreadsheet/other), **atau 1–5 gambar** (album), **atau 1 audio**. Campuran ditolak `422`.
- Lampiran harus milik perangkat yang sama, belum kedaluwarsa, belum dipakai pesan lain. `payload_hash` idempotency memasukkan daftar `upload_id`.
- Batas teks dan rate limit tidak berubah.

### 4.3 Riwayat dan job

- `GET /conversations/personal-default/messages` dan `GET /jobs/{id}`: pesan owner membawa `attachments: [{ kind, name, size, mime }]` (metadata saja; berkas sudah terhapus). Voice note membawa `transcript` bila Core mengembalikannya.
- Status pemrosesan memakai job yang ada (`queued` → `running` → selesai); tidak ada status baru. Kegagalan unduh/ekstraksi muncul sebagai jawaban HYERA yang jujur (seperti Telegram), bukan error job.

### 4.4 `GET /api/v1/me`

`capabilities.attachments` menjadi `true` bila fitur aktif (kill switch `GATEWAY_UPLOADS_ENABLED`, bawaan `0`); tambah `capabilities.voice_notes` dan `limits: { max_upload_bytes, max_images_per_message }` supaya App tidak menebak angka.

### 4.4a Revisi 1 (13 Desember 2026, dari Slice A desain `app-design-v2.0`)

Empat celah yang ditemukan agen desain, ditutup supervisor (tambahan, tidak memecah kontrak):

| # | Celah | Kontrak |
| :--- | :--- | :--- |
| R1 | Durasi voice note di riwayat | `POST /uploads` untuk `kind=audio` menerima header opsional `X-Audio-Duration-Ms` (bilangan bulat 1–120000; di luar rentang → `422`). Gateway menyimpannya apa adanya (tidak mengurai berkas) dan mengembalikannya sebagai `duration_ms` di metadata lampiran (`GET /jobs`, riwayat). Batas 2 menit adalah batas sisi App; gateway hanya menolak > 120000 |
| R2 | Balas bersama lampiran | `reply_to_message_id` **boleh** dipakai bersama `attachments` (aturan balas sama dengan pesan teks) |
| R3 | Membuang titipan yang batal dikirim | `DELETE /api/v1/uploads/{upload_id}` (Bearer perangkat) → `204`; hanya untuk titipan milik perangkat itu yang **belum** terikat ke pesan; idempoten; byte dihapus segera dan kuota langsung kembali. Titipan yang sudah terikat → `409` |
| R4 | Kode titipan kedaluwarsa | `POST /messages` dengan `upload_id` yang kedaluwarsa/sudah disapu → `410 upload_expired` (`retryable: false`; App meminta owner memilih ulang berkas). `upload_id` tidak dikenal atau milik perangkat lain tetap `404 not_found` |

### 4.4b Revisi 2 (13 Desember 2026, dari Fase 0 agen gateway)

| # | Hal | Kontrak |
| :--- | :--- | :--- |
| R5 | Pesan lampiran tanpa teks di riwayat | Database dan dispatch menyimpan `text: ""`, tetapi riwayat dan `GET /jobs` mengirim **label pengganti** di `text` agar `app-v0.2.2` (yang menolak `text` kosong) tidak rusak: `Lampiran (N gambar)`, `Lampiran: <jenis>` untuk dokumen, `Pesan suara`. App baru menampilkan lampiran dari `attachments`; label hanya cadangan |
| R6 | Batas waktu job berlampiran | Job **dengan lampiran** memakai batas 420 detik (env `GATEWAY_ATTACHMENT_JOB_TIMEOUT_S`); job teks tetap 180 detik. Core mengunduh **semua** lampiran di awal pemrosesan, sebelum ekstraksi yang lama |
| R7 | Kode error unggah | Jenis palsu/tidak didukung → `415 unsupported_media_type`; > 20 MB → `413 payload_too_large`; kuota 10 titipan per perangkat atau laju unggah (20/menit, 200/hari) → `429 rate_limited` (`Retry-After`); fitur mati **atau** total titipan penuh → `503 uploads_unavailable` (`retryable: true`, `safe_message` berbeda) |
| R8 | Arti `type` | `voice` = tepat 1 audio rekaman App; `attachment` = 1 dokumen **atau** 1–5 gambar **atau** 1 berkas audio |
| R9 | Kompatibilitas | Hash idempotency dan badan dispatch pesan teks **tidak berubah** (`attachments` hanya ada bila ada lampiran). Dua test lama yang membandingkan `capabilities` persis diperbarui dengan field baru, tanpa melemahkan assertion lain |
| R10 | Keterbatasan diterima | Video MP4 yang diklaim `audio/mp4` lolos pengendus (tetap ≤ 20 MB dan hanya ditranskripsi) |

### 4.4c Revisi 3 (15 Desember 2026, dari pilihan implementasi agen gateway K1–K8)

Ditinjau supervisor dari `docs/app/gateway-v0.3-progress.md` (branch `feat/gateway-v0.3.0` @ `cbbcf88`); semua pilihan diterima dan dibakukan:

| # | Hal | Kontrak |
| :--- | :--- | :--- |
| R11 | Kode `409` di R3 | Titipan yang sudah terikat ke pesan (lewat `DELETE /uploads/{id}` atau dipakai lagi di pesan lain) → `409 upload_attached` (`retryable: false`) |
| R12 | `DELETE /uploads/{id}` tak dikenal | `upload_id` tidak dikenal atau milik perangkat lain → `404 not_found`; titipan milik perangkat itu yang sudah terbuang/kedaluwarsa tetap `204` (idempoten) |
| R13 | Lampiran di `GET /jobs` | Respons job membawa `attachments` (metadata saja). Job tidak memuat `text` pesan owner, jadi label pengganti R5 hanya ada di riwayat |
| R14 | Label audio | Semua lampiran audio berlabel `Pesan suara`, termasuk berkas audio `type: attachment` (gateway tidak menyimpan jenis pesan). Diterima untuk v0.3.0; pembedaan label masuk backlog bila owner memintanya |
| R15 | Unggah ulang setelah titipan hilang | `POST /uploads` dengan `Idempotency-Key` + isi yang sama setelah titipan terhapus/kedaluwarsa menjawab `200` dengan `upload_id` lama; `POST /messages` lalu menjawab `410 upload_expired`. **App wajib memakai `Idempotency-Key` baru** saat owner memilih ulang berkas |
| R16 | Lain-lain | `type: text` dengan `attachments: []` diterima sebagai pesan tanpa lampiran. XLS dikenali dari stream `Workbook`/`Book`; XLSX bermakro dan ZIP > 2000 entri ditolak `415`. `DELETE` internal untuk titipan yang belum terikat → `204` tanpa menghapus |

**Catatan App (`app-v0.3.1`):** polling job berlampiran harus mengikuti batas 420 detik (R6), bukan ±200 detik seperti job teks (desain v0.2 §4.7).

### 4.5 Endpoint internal (hanya `hyera-net`, port terpisah)

| Endpoint | Kegunaan |
| :--- | :--- |
| `GET /internal/v1/uploads/{id}` | n8n mengunduh byte berkas. `Authorization: Bearer <GATEWAY_INTERNAL_TOKEN>`; hanya berkas yang sudah terikat ke job `running` |
| `DELETE /internal/v1/uploads/{id}` | n8n menandai selesai; gateway menghapus berkas segera (metadata tetap) |

### 4.6 Dispatch ke n8n

Badan dispatch (ditandatangani HMAC seperti sekarang) bertambah field `attachments: [{ upload_id, kind, mime, name, size, sha256 }]`. Tanpa URL, tanpa token di badan. App Intake memverifikasi seperti sekarang.

## 5. Data

Migrasi `gateway_v0.3_001_uploads` (+ rollback):

| Tabel | Isi |
| :--- | :--- |
| `hyera_uploads` | `upload_id`, `user_id`, `device_id`, `idempotency_key`, `sha256`, `size`, `mime`, `kind`, `name`, `status` (`stored` → `attached` → `fetched` → `deleted` / `expired`), `message_id`, `created_at`, `expires_at`, `deleted_at` |
| `hyera_message_attachments` | `message_id`, urutan, `kind`, `name`, `size`, `mime`, `transcript` (opsional). Disimpan selama pesan disimpan (ADR-APP-005) |

Berkas disimpan di volume `hyera-gateway-uploads` (bukan di repo, bukan di DB). Nama berkas di disk = `upload_id`, tidak pernah nama asli.

## 6. Core `v0.3.12` — pintu berkas App (agen workflow)

| Bagian | Perubahan |
| :--- | :--- |
| `Hyera App Intake` | Validasi field `attachments` (bentuk, jumlah, jenis) dan teruskan ke PA |
| PA `Normalize App Turn` | Menghasilkan bentuk masukan yang sama dengan jalur dokumen/foto/voice Telegram: `file_id = app:<id>`, `file_unique_id = sha256`, `file_name`, `mime_type`, `file_size`, `caption`. Titik sisip pastinya ditentukan di Fase 0 (beberapa node membaca langsung dari trigger Telegram) |
| Sub-workflow Extract PDF / Image / Spreadsheet + jalur voice PA | Langkah unduh bercabang: `app:` → HTTP GET internal gateway; selain itu → node Telegram seperti sekarang. Sesudah selesai (berhasil atau gagal pasti) → DELETE internal |
| Guard dan arsip | `has_untrusted_doc` dan guard 10 menit berlaku sama; arsip Drive mengikuti GW25 |
| Kredensial n8n baru | Header Auth `Hyera Gateway Internal` berisi `GATEWAY_INTERNAL_TOKEN` |
| `Drive Save File` (GW25) | Daftar folder yang boleh dirapikan "simpan file …" diperluas dari `Hyera/telegram` + `Hyera/Arsip` menjadi juga `Hyera/app` |

Jalur Telegram **tidak boleh berubah perilakunya** (uji regresi wajib).

## 7. Keamanan

- Isi berkas = **data tidak tepercaya** (keamanan.md §11.2); tidak ada yang dieksekusi. Arsip/makro tidak dibuka; XLSX tanpa makro seperti `v0.3.2`.
- MIME diendus dari isi; ekstensi dan header klien tidak dipercaya.
- Endpoint internal: port terpisah tanpa publish ke host/Tailscale, token internal terpisah dari token n8n, hanya berkas yang terikat ke job aktif.
- Log gateway tidak mencatat nama berkas, isi, atau transkrip; hanya `upload_id`, ukuran, jenis.
- Riwayat eksekusi n8n: unduhan internal membawa token di header → App Intake dan sub-workflow mengikuti mitigasi `F-ALANA-59` (`saveDataSuccessExecution: none` di workflow yang memanggil endpoint internal), atau token dikirim lewat kredensial n8n (tidak muncul di data eksekusi). Ditetapkan di Fase 0.
- Rate limit unggah per perangkat; berkas kedaluwarsa disapu.

## 8. Retensi

| Data | Lama |
| :--- | :--- |
| Byte berkas di gateway | Dihapus segera setelah Core selesai; penyapu menghapus sisa **≤ 24 jam** (termasuk unggahan yang tidak pernah dikirim) |
| Metadata unggahan/lampiran | Selama pesan disimpan (ADR-APP-005) |
| Cache dokumen Core | Seperti berkas Telegram sekarang (cache dokumen + cleanup harian 03:15) |
| Arsip Drive | Sesuai GW25 |

## 9. Rencana fase (dengan STOP)

| Fase | Isi | Pelaksana | Gate keluar |
| :--- | :--- | :--- | :--- |
| 0 | Persetujuan §11 (GW21–GW28) | Owner | Keputusan tercatat |
| 1 | **Spike**: (a) batas ukuran/timeout Tailscale Serve untuk unggah 20 MB dari HP; (b) n8n HTTP Request mengunduh biner dari gateway lewat `hyera-net` dan masuk ke sub-workflow ekstraksi; (c) bentuk masukan PA untuk dokumen/foto/voice dari App; (d) transkripsi `audio/mp4` | Supervisor + agen workflow (TEMP, data sintetis) | Semua terjawab dengan bukti; **STOP** |
| 2 | Gateway: kode, migrasi, CLI sapu, pytest (unggah streaming, endus MIME, batas, idempotency, endpoint internal, sapu) | Agen gateway | pytest lulus; tanpa secret di repo |
| 3 | Core `v0.3.12` (§6) di draft + TEMP, regresi Telegram | Agen workflow | Uji pra-publish lulus |
| 4 | Deploy owner: migrasi, volume, port internal, env (`GATEWAY_UPLOADS_ENABLED`, `GATEWAY_INTERNAL_TOKEN`), kredensial n8n, restart | Owner (runbook dari supervisor) | Container sehat, RAM < 256 MB |
| 5 | App `app-v0.3.x` lampiran/berbagi/voice (setelah desain Slice A dan kajian kelayakan) | Agen App | Uji HP owner |
| 6 | Uji gabungan + rilis bersama | Supervisor + owner | Gate §10 |

### 9.1 Hasil spike Fase 1 (13 Desember 2026, sesi supervisor)

| Pertanyaan | Hasil | Bukti | Dampak ke rancangan |
| :--- | :--- | :--- | :--- |
| **(b) n8n menjangkau gateway lewat `hyera-net`** | Bisa, lewat nama container dan **port container 8080**: `GET http://hyera-gateway:8080/api/v1/health` → `200`. Port 8088 hanya ada di host (`127.0.0.1:8088` → 8080), jadi dari container lain `:8088` ditolak (`ECONNREFUSED`). Rute yang belum ada dijawab `404` JSON gateway | TEMP `F14FHADK9Aw8h4W0` eks `3092`, TEMP `yuQTYv7957UgPZog` eks `3093` (keduanya diarsipkan) | Port 8080 saat ini melayani HP (lewat Tailscale Serve → 8088) **dan** jaringan internal. Maka endpoint internal (GW26) wajib di **listener kedua**, mis. `8081`, yang **tidak** dipublikasikan di `ports` compose sehingga hanya terjangkau dari `hyera-net`; listener publik 8080 tidak pernah melayani `/internal/*` |
| **(b) unduh biner HTTP → ekstraksi** | HTTP Request `responseFormat: file` menghasilkan biner `data` (`application/pdf`, nama dari URL) yang langsung terbaca node *Extract From File* PDF — bentuknya sama dengan keluaran node Telegram *Get File* di sub-workflow ekstraksi | eks `3092` (PDF sintetis publik 1 halaman, 13 kB) | Cabang unduh `app:` di sub-workflow cukup mengganti satu node; node sesudahnya tidak berubah. Gateway mengirim `Content-Type` dan `Content-Disposition: attachment; filename=…` supaya nama dan MIME biner benar |
| **(c) bentuk masukan PA** | Jalur App (`When Called by App Intake` → `Normalize App Turn` → `Turn Context`) melewati deteksi media. **12 node** PA membaca trigger Telegram langsung (antara lain `Has Voice?`, `Get Voice File`, `Has Document?`, `Prepare Document Input`, `Has Photo?`, `Prepare Image Input`, `Turn Context`, `Bind Confirmation Message`). Sub-workflow ekstraksi hanya butuh `file_id` + field chat/sesi | Analisis export PA | Jangan menyambungkan App ke node Telegram itu. Core `v0.3.12` menambah **cabang App sendiri** sesudah `Normalize App Turn`: audio → unduh internal → transkripsi → teks; dokumen/gambar → sub-workflow ekstraksi yang sama dengan `file_id = app:<id>` → gabung ke jalur App. Gate album Telegram (`Claim Album Slot`) tidak dipakai karena App mengirim 1–5 gambar dalam satu pesan. Titik sisip rinci di Fase 0 agen workflow |
| **(d) transkripsi m4a** | Node OpenAI *Transcribe* v1.8 mendokumentasikan format `flac, mp3, mp4, mpeg, mpga, m4a, ogg, wav, webm`. Belum diuji dengan rekaman HP sungguhan (laptop tidak punya alat pembuat m4a) | Definisi node `@n8n/n8n-nodes-langchain.openAi` v1.8 | Gateway menerima `audio/mp4` (m4a). Uji nyata dengan rekaman HP masuk uji Core `v0.3.12`; cadangan: App merekam `ogg/opus` (format voice Telegram yang sudah jalan) |
| **(a) batas unggah Tailscale Serve** | Dokumentasi resmi (kb/1242, kb/1312) **tidak menyebut** batas ukuran badan, timeout, atau chunked. Belum diuji | Kajian dokumen 13 Des 2026 | **Keputusan owner 13 Des 2026: diuji saat deploy** (runbook `gateway-v0.3-deploy.md`, langkah wajib sebelum `GATEWAY_UPLOADS_ENABLED=1`; langkah §9.2). Bila ada batas di bawah 20 MB: App mengunggah bertahap (potongan) |

### 9.2 Uji owner: unggah 20 MB lewat Tailscale Serve (tanpa mengubah gateway)

Di server, satu sesi SSH (port `18099` dan `8443` contoh; pilih yang kosong):

```bash
cat > /tmp/sink.py <<'PY'
import http.server
class H(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        n = 0
        left = int(self.headers.get('Content-Length', 0))
        while left > 0:
            b = self.rfile.read(min(65536, left))
            if not b:
                break
            n += len(b); left -= len(b)
        self.send_response(200); self.end_headers(); self.wfile.write(str(n).encode())
http.server.HTTPServer(('127.0.0.1', 18099), H).serve_forever()
PY
python3 /tmp/sink.py &
sudo tailscale serve --bg --https=8443 http://127.0.0.1:18099
```

Dari laptop yang tersambung Tailscale (PowerShell; ganti `<nama-server>` dengan nama tailnet server, jangan kirim nama itu ke chat):

```powershell
fsutil file createnew $env:TEMP\uji20mb.bin 20971520
curl.exe -s -w " HTTP %{http_code} %{time_total}s`n" -X POST --data-binary "@$env:TEMP\uji20mb.bin" https://<nama-server>:8443/
```

Harapan: `20971520 HTTP 200`. Lalu bersihkan: di server `sudo tailscale serve --https=8443 off`, `kill %1`, `rm /tmp/sink.py`; di laptop hapus `uji20mb.bin`. Laporkan ke supervisor cukup angka, kode HTTP, dan waktu.

## 10. Gate rilis

- PDF, foto (1 dan 5), spreadsheet, voice note dari App diproses sama dengan Telegram (fixture sintetis + uji owner).
- Berkas > 20 MB, jenis palsu (ekstensi .pdf isi lain), 6 foto, campuran jenis → ditolak jujur.
- Unggah diulang (jaringan putus) → satu berkas, satu pesan, satu eksekusi.
- Berkas terhapus dari volume setelah diproses; sisa ≤ 24 jam; disk tidak bisa dipenuhi lewat unggah berulang.
- Endpoint internal tidak bisa dicapai dari tailnet/internet; tanpa token → 401.
- Guard dokumen 10 menit berlaku untuk berkas App (perintah tulis di dalam berkas tidak dijalankan).
- Regresi Telegram 11 baseline lulus; RAM gateway < 256 MB saat unggah 20 MB.

## 10a. Risiko

| Risiko | Mitigasi |
| :--- | :--- |
| Tailscale Serve membatasi ukuran/timeout body | Spike 1a; bila terbatas, unggah bertahap (chunk) sebagai cadangan |
| Disk server penuh | Kuota total + per perangkat, sapu 24 jam, tolak sebelum menulis |
| Token internal bocor lewat riwayat eksekusi n8n | §7 butir riwayat eksekusi; diuji seperti `F-ALANA-59` |
| PA membaca trigger Telegram langsung di banyak node | Fase 0 agen workflow memetakan semua titik; jalur Telegram diuji regresi |

## 11. Keputusan owner (usulan default)

Lanjutan dari GW1–GW20 ([gateway-v0.2-design.md §16](gateway-v0.2-design.md)). **Disetujui owner 13 Desember 2026 sesuai usulan.**

| ID | Pertanyaan | Usulan supervisor |
| :--- | :--- | :--- |
| GW21 | Cara unggah | Endpoint unggah terpisah, byte mentah, streaming ke disk (§4.1) |
| GW22 | Batas | 20 MB/berkas, 1 dokumen **atau** ≤ 5 foto **atau** 1 audio per pesan, ≤ 10 titipan belum terpakai per perangkat, total ≤ 500 MB |
| GW23 | Jenis yang diterima | PDF, JPEG/PNG/WebP/HEIC, XLSX/XLS/CSV, audio m4a/ogg/mp3/webm |
| GW24 | Berkas jenis lain (mis. .docx, .zip) | **Tahap pertama: ditolak dengan pesan jujur** di App. Telegram menerimanya untuk arsip Drive, tetapi menerima jenis apa pun memperbesar risiko; bisa dibuka di rilis berikut bila owner butuh |
| GW25 | Arsip Drive untuk berkas App | **Ikuti Telegram:** diarsipkan otomatis ke Drive `Hyera/app` (Telegram ke `Hyera/telegram`), sehingga berkas tetap bisa dicari setelah titipan gateway dihapus. *Catatan owner 13 Des:* pencarian Drive (`Drive Search`, seluruh `Hyera` + subfolder) dan indeks pengetahuan (seluruh `Hyera` kecuali `Ekspor`/`_privat`/`_uji`) mencakup **kedua** folder, jadi berkas lama di `Hyera/telegram` tetap ditemukan |
| GW26 | Endpoint internal | Port terpisah hanya di `hyera-net` + token internal baru `GATEWAY_INTERNAL_TOKEN` (spike §9.1: listener kedua, mis. `8081`, tidak dipublikasikan) |
| GW27 | Kill switch | `GATEWAY_UPLOADS_ENABLED` bawaan `0`; chat teks tidak terpengaruh |
| GW28 | Pelaksana gateway | Agen gateway terpisah dengan brief (seperti `gateway-v0.2.0`); Core oleh agen workflow; tanpa mengganggu pekerjaan Aurora |
