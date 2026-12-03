# ADR-APP-003 — Identitas Terpadu, Pemetaan Sesi & Preservasi Key `=`

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Proposed`** *(mode riwayat diputuskan owner 4 Des 2026; implementasi dan uji pemetaan di `gateway-v0.2.0` sebelum `Accepted`)* |
| **Tanggal** | 1 Desember 2026 |
| **Acuan** | [versioning.md §3.8](../versioning.md#38-session-key-compatibility--awalan-), [§15.3](../versioning.md#153-unified-api-shared-identity-dan-staging-architecture) |

---

## Konteks
HYERA saat ini menyimpan riwayat percakapan Telegram di tabel PostgreSQL `hyera_chat_histories` (window 12 pesan untuk konteks LLM) dengan kekhasan **awalan literal `=` pada session key** (contoh: `=session:personal:<chatId>`), serta mengikat pesan Check-in dan Weekly Review pada `hyera_checkin_state` menggunakan nilai `effective_session_key` yang sama persis.

## Keputusan yang Diusulkan
1. **Model Identitas Terpadu (Single-Owner Multi-Channel):**
   * `hyera_users`: satu identitas pemilik internal (`hyera_user_id`).
   * `hyera_channel_accounts`: memetakan akun terpercaya (`telegram:<chat_id>` atau perangkat `android:<device_id>`) ke `hyera_user_id`.
   * `hyera_devices`: mencatat perangkat Android terdaftar beserta status aktif/revoke.
   * `hyera_conversations`: canonical `conversation_id` yang memetakan thread ke `legacy_effective_session_key` tanpa pernah mengubah atau menghapus awalan `=`.
2. **Aturan Preservasi Key `=` (Byte-for-Byte):**
   * Lookup ke `hyera_chat_histories` dan `hyera_checkin_state` **wajib** memakai nilai persis `=session:personal:<chatId>` (termasuk awalan `=`).
   * Tidak melakukan bulk rename maupun penghapusan awalan `=` di tabel produksi `v0.2.5`.
   * Client App **tidak pernah** mengirim `effective_session_key` atau `chat_id` secara langsung; resolver di server yang menerjemahkan `conversation_id` terotorisasi menjadi key internal.
3. **Proyeksi Riwayat Tampilan Client (`hyera_messages`):**
   * `hyera_chat_histories` tetap menjadi working memory LLM (window 12 pesan).
   * Tampilan riwayat chat terpaginasi di App (`GET /api/v1/conversations/{id}/messages`) disajikan dari proyeksi `hyera_messages` yang bersih — catatan internal `[Konteks balasan]` dan `[Konfirmasi tertunda]` **tidak pernah** dikirim ke UI client (`APP-G05`).

## Keputusan Terbuka yang Membutuhkan Masukan Owner
* **Mode riwayat awal `App v0.2`:** apakah thread default Android langsung berbagi percakapan dengan `=session:personal:<TELEGRAM_CHAT_ID>` sejak awal (melalui sinkronisasi `hyera_messages`), atau dipisahkan ke thread tersendiri pada rilis alpha pertama sampai uji lintas-channel `APP-Q02` lulus?

## Keputusan Owner (4 Desember 2026)
* **Mode riwayat awal (GW4):** "Riwayat chat: 1 memori dengan telegram". Thread default Android (`personal-default`) memakai `=session:personal:<TELEGRAM_CHAT_ID>` yang sama secara byte-for-byte. Diterapkan di `gateway-v0.2.0` ([gateway-v0.1-design.md §10](gateway-v0.1-design.md#10-garis-besar-gateway-v020-untuk-app-v014-dirinci-terpisah)); belum ada pesan yang mengalir di `app-v0.1.3`.
