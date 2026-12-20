# 👑 HYERA (하이라) — Master Product Roadmap & Versioning Specification

> **Hybrid Executive & Routine Assistant**  
> **Product identity:** Personal Intelligent Assistant  
> *Understands your context. Anticipates your needs. Acts with your permission.*

| Atribut | Keterangan |
| :--- | :--- |
| Dokumen | `docs/versioning.md` |
| Revisi roadmap | 30 November 2026 — Alya release reconciliation, Flutter-first App Track dan Ambient Intelligence |
| Baseline produk | Versi yang sudah **RELEASED** per komponen: [status.md](status.md) (sumber status tunggal); riwayat: [CHANGELOG.md](../CHANGELOG.md) |
| Milestone berikutnya | Pekerjaan **IN PROGRESS** dan **PLANNED** berikutnya: [status.md § Sedang berjalan](status.md#sedang-berjalan); urutan prioritas berlaku: [ADR-ROADMAP-001](roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md)–[003](roadmap/ADR-ROADMAP-003-perencanaan-mingguan-lintas-proyek.md) |
| Status sinkron | 8 Desember 2026 — status rilis tidak lagi disalin di file ini (lihat [status.md](status.md)); bagian rinci dipindah ke [roadmap/](roadmap/) tanpa mengubah isi. Isi bab tetap revisi 30 November 2026 kecuali disebut. |
| Platform utama | n8n, Telegram, PostgreSQL, Docker (existing); Flutter-first Android, Unified API, Hermes dan Home Assistant (planned/conditional) |
| Zona waktu operasional | `Asia/Jakarta` (WIB) |
| Status dokumen | Disetujui pemilik proyek (30 November 2026) |
| Horizon | Namespace A–D (`v0.x`–`v3.x`), berbasis kesiapan dan hasil evaluasi, bukan tanggal rilis tetap |

> [!IMPORTANT]
> HYERA adalah asisten kecerdasan **personal**, bukan produk pemerintahan, sistem intelijen instansi, atau platform enterprise. Roadmap ini menggantikan arah pengembangan lama yang masih menempatkan kebutuhan kedinasan sebagai tujuan strategis. Riwayat eksperimen tetap dicatat seperlunya, tanpa menjadi dependensi rilis berikutnya.

## Daftar Isi

- [1. Visi, identitas, dan batasan produk](#1-visi-identitas-dan-batasan-produk)
- [2. Namespace dan versioning governance](#2-namespace-dan-versioning-governance)
- [3. Baseline aktual Alya v0.2.4–v0.2.5](roadmap/baseline-alya.md#3-baseline-aktual-v024-alya)
- [4. Prinsip arsitektur dan tingkat autonomi](#4-prinsip-arsitektur-dan-tingkat-autonomi)
- [5. Master roadmap](#5-master-roadmap)
- [6. Era 0 — Namespace A](roadmap/era-0.md#6-era-0--namespace-a)
- [7. Era 1 — Namespace B](roadmap/era-1.md#7-era-1--namespace-b)
- [8. Era 2 — Namespace C](roadmap/era-2.md#8-era-2--namespace-c)
- [9. Era 3 — Namespace D](roadmap/era-3.md#9-era-3--namespace-d)
- [10. Arsitektur evolusioner dan strategi teknologi](roadmap/arsitektur.md#10-arsitektur-evolusioner-dan-strategi-teknologi)
- [11. Security, privacy, dan action policy](roadmap/keamanan.md#11-security-privacy-dan-action-policy)
- [12. Quality assurance dan release management](roadmap/kualitas.md#12-quality-assurance-dan-release-management)
- [13. Backlog, dependensi, dan prioritas](#13-backlog-dependensi-dan-prioritas)
- [14. Migrasi roadmap dan tata kelola dokumentasi](#14-migrasi-roadmap-dan-tata-kelola-dokumentasi)
- [15. HYERA App — parallel development track](roadmap/app-track.md#15-hyera-app--parallel-development-track)
- Pendamping (13 Desember 2026): [model operasi owner](roadmap/operating-model.md), [ADR-ROADMAP-001](roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md) (urutan kerja, gate wajib, capability mapping), [ADR-LLM-001](roadmap/ADR-LLM-001-konteks-pemakaian-model.md) (tiga konteks pemakaian model)

---

## 1. Visi, identitas, dan batasan produk

HYERA dibangun sebagai lapisan kecerdasan yang membantu satu pengguna mengelola kehidupan sehari-hari, pengetahuan, pekerjaan, proyek personal, keuangan, dan keputusan jangka panjang melalui interaksi yang alami dan proaktif. Target jangka panjang: **Personal & Ambient Intelligent Assistant** — satu identitas, banyak antarmuka (Android, Telegram, web/Windows, voice device), dan kendali lingkungan fisik yang diizinkan. Android-first bukan Android-only. Telegram tetap menjadi channel aktif dan fallback; PWA/web dan perangkat suara adalah client tambahan, bukan assistant terpisah.

Nama **HYERA — Hybrid Executive & Routine Assistant** tetap dipertahankan. Istilah *Executive* mengacu pada kemampuan mengelola prioritas dan keputusan pengguna secara personal, bukan jabatan atau organisasi tertentu. Filosofi Hye (혜) dan Ra (라) dari identitas awal tetap menjadi inspirasi persona: bijaksana, jeli, hangat, elegan, dan mudah diajak berinteraksi. Persona menggunakan bahasa Indonesia yang natural, dengan campuran bahasa Inggris bila relevan, bukan sebagai kewajiban di setiap respons.

### 1.1 Product pillars

| Pilar | Nilai bagi pengguna |
| :--- | :--- |
| Personal Productivity | Mengelola jadwal, komitmen, tugas, proyek, dan tujuan tanpa menambah beban administratif. |
| Personal Finance & Wealth | Mencatat transaksi, memahami arus kas, aset, kewajiban, anggaran, dan risiko secara transparan. |
| Knowledge & Memory | Mengingat hal penting, menemukan dokumen, memahami keputusan sebelumnya, dan menjaga kesinambungan konteks. |
| Proactive & Contextual Intelligence | Menyapa ketika relevan, mengenali kondisi yang membutuhkan perhatian, dan mengurangi notifikasi berulang. |
| Personal Developer Intelligence | Membantu pengembangan proyek, repository, testing, dokumentasi, dan DevOps dengan batas akses yang aman. |
| Multimodal Interaction | Menyediakan pengalaman teks, suara, dokumen, gambar, serta antarmuka interaktif yang konsisten. |
| Supervised Autonomy | Menyusun rencana dan menyelesaikan pekerjaan yang diizinkan, dengan bukti hasil dan kontrol pengguna. |
| Ambient & Device Intelligence | Kontrol lampu, TV, scene, serta reminder melalui speaker rumah dengan izin, state verification dan manual fallback. |
| Trust & Reliability | Melindungi privasi, mengendalikan biaya, menjaga ketersediaan, serta memastikan tindakan dapat diaudit dan dipulihkan. |

### 1.2 Batasan strategis

- **Android-first, cross-platform by design, native capabilities when needed.** Flutter sebagai fondasi aplikasi; platform-specific Kotlin hanya jika plugin tidak memadai.
- **Single-user first.** Multi-device dan multi-platform tidak berarti berubah menjadi produk multi-tenant atau enterprise.
- Mendukung pekerjaan dan proyek pribadi pengguna, tetapi tidak bergantung pada akses sistem tempat pengguna bekerja.
- Bukan pengganti penasihat keuangan berizin. Tidak mengeksekusi transaksi investasi, pembayaran, transfer dana, atau perdagangan aset secara otonom dalam roadmap ini.
- Tidak melakukan pengawasan lokasi terus-menerus secara default, mengakses akun orang lain, atau mengambil data tanpa izin yang sesuai.
- Tidak menjalankan perintah sistem arbitrer, melakukan self-deployment, atau mengubah kebijakan keamanan sendiri tanpa persetujuan manusia.
- Tidak ada klaim bahwa integrasi, model, API, atau akses tertentu pasti tersedia sebelum dilakukan feasibility test.

---

## 2. Namespace dan versioning governance

### 2.1 Aturan penamaan

HYERA mempertahankan tata kelola namespace abjad dan codename yang elegan sesuai identitas awal.

| Major | Namespace | Era | Maturity objective |
| :---: | :---: | :--- | :--- |
| `0` | **A** | Reliable Personal Intelligence | Fondasi, rutinitas, pengetahuan, produktivitas, dan keuangan yang andal. |
| `1` | **B** | Context-Aware Personal Co-Pilot | Personalisasi, multimodal, approval, coding, dan konteks kehidupan. |
| `2` | **C** | Supervised Autonomous Chief of Staff | Perencanaan, delegasi agent, pekerjaan berkelanjutan, evaluasi, privasi. |
| `3` | **D** | Adaptive Personal Intelligence Ecosystem | Optimasi terkontrol, interoperabilitas personal, dan decision support. |

Format resmi:

```text
HYERA v<MAJOR>.<MINOR>.<PATCH> <Codename> — <Release Goal>
Contoh: HYERA v0.2.5 Alya — Production Reliability Gate
Git tag: v0.2.5
```

Skema ini adalah **HYERA Custom Versioning & Namespace Convention**, bukan kepatuhan ketat terhadap Semantic Versioning (SemVer). Angka patch dapat berisi micro-feature, hardening, atau perbaikan; pada SemVer standar, patch umumnya dikhususkan untuk perbaikan kompatibel.

- **Major:** perubahan era dan tingkat kematangan sistem; wajib lulus era gate.
- **Minor:** satu keluarga kemampuan utama dengan satu codename tetap.
- **Patch:** satu paket micro-goals yang dapat diuji, didokumentasikan, dan dirilis secara terpisah.
- **Pre-release:** opsional, misalnya `v0.2.5-rc.1`, untuk kandidat pengujian sebelum tag final.
- Rilis yang sudah terbit tidak diberi nomor ulang atau ditimpa; nomor yang dicadangkan tidak dipakai untuk fitur lain.
- Milestone masa depan boleh disusun ulang melalui keputusan arsitektur (ADR) sebelum dirilis. Penggantian empat codename masa depan (20 Des 2026): [ADR-ROADMAP-004](roadmap/ADR-ROADMAP-004-codename-masa-depan.md). Tidak perlu menaikkan versi aplikasi hanya karena dokumen roadmap direvisi.
- Hotfix memperoleh nomor patch kosong berikutnya dalam seri yang sesuai; hindari mengubah tag lama. Backport harus didokumentasikan.

**Component versioning:** Core mempertahankan `vX.Y.Z` dan namespace A–D. App memiliki tag independen `app-vX.Y.Z` (mis. `app-v0.1.0-alpha.1`), Android build number monotonik terpisah, dan tidak memperoleh codename tersendiri. Gunakan prefix `app-v` secara konsisten (menggantikan contoh awal `android-v` yang belum menjadi tag rilis). API memakai versi kontrak terpisah `/api/v1`; angka ini bukan versi Core. Matriks kompatibilitas Core/API/App wajib pada setiap rilis App. App alpha tidak berarti Core major 1 sudah dirilis. Beatrice menyatukan release readiness Core dan App, bukan memaksa keduanya memakai angka patch sama. Tidak ada nomor rilis lama yang diubah.

### 2.2 Status lifecycle

| Status | Makna |
| :--- | :--- |
| `HISTORICAL` | Rilis atau milestone lampau; detail dapat bergantung pada arsip. |
| `VERIFIED` | Implementasi dan acceptance test dinyatakan valid oleh pemilik proyek. |
| `RELEASED` | Tag/release final telah dikonfirmasi; dapat digabung dengan `VERIFIED`. |
| `NEXT` | Rilis berikutnya yang direkomendasikan, belum dinyatakan selesai. |
| `PLANNED` | Scope masa depan yang masih dapat disesuaikan. |
| `CONDITIONAL` | Membutuhkan pembuktian kelayakan, akses, atau hasil evaluasi. |
| `ARCHIVED / RESERVED` | Eksperimen tidak dilanjutkan sebagai bagian roadmap inti; nomor historis tetap disimpan. |

Status `VERIFIED` tidak otomatis membuktikan tag GitHub sudah diterbitkan. Status tag hanya dicatat berdasarkan bukti release, bukan dugaan.

### 2.3 Disiplin scope

Setiap patch memiliki satu sasaran dominan, daftar perubahan, dependensi, acceptance criteria, anti-scope, dan rencana rollback. Beberapa micro-goals yang saling berkaitan boleh digabung (seperti Expanded v0.2.4) selama kontrak, risiko, serta QA-nya jelas. Backlog tidak otomatis menjadi kewajiban rilis.

---

## 3. Baseline aktual v0.2.4 Alya

Kapabilitas, jadwal, inventory workflow, kontrak data, checklist 11/11, kontrak WoW dan Weekly Review, awalan `=` session key, serta baseline rilis v0.2.5 (riwayat, tidak diperbarui lagi). Rincian: [roadmap/baseline-alya.md](roadmap/baseline-alya.md).

---

## 4. Prinsip arsitektur dan tingkat autonomi

### 4.1 Engineering principles

1. **n8n First, Not n8n Only.** Utamakan visual editor, node native, dan sub-workflow. Adopsi Hermes Agent atau service tambahan hanya jika ada alasan terukur.

   **Build What Is Unique; Adopt What Is Proven.** HYERA adalah produk dan pemilik business rules; Hermes adalah kandidat agent runtime untuk reasoning, skills, memory dan pekerjaan kompleks. Jangan membangun ulang kemampuan upstream yang memenuhi acceptance criteria, dan jangan memindahkan logic yang sudah andal hanya demi mengikuti framework.
2. **Deterministic First, AI Second.** Aritmetika, kalender, validasi, otorisasi, dan aturan bisnis dijalankan oleh kode. Model memahami intent, merangkum, dan menarasikan.
3. **Memory Before Autonomy.** Riwayat chat bukan pengganti task state, knowledge base, atau referensi tindakan.
4. **Governance Before Execution.** Akses tulis dan tindakan eksternal tunduk pada policy, izin terbatas, dan verifikasi hasil.
5. **Selective Context Injection.** Ambil data yang dibutuhkan, minimalkan data yang dikirim ke model, dan hormati batas akses sumber.
6. **Single Source of Truth.** Tasks untuk status task, Calendar untuk agenda, Sheets untuk transaksi yang tercatat, dan sumber portofolio untuk valuasi investasi. State internal tidak boleh diam-diam menimpa sumber resmi.
7. **Proactive, Not Intrusive.** Prioritaskan notifikasi relevan, pilihan mute/snooze, dan penghentian follow-up yang sudah ditangani.
8. **Observable by Design.** Setiap tindakan punya status dan korelasi eksekusi; jangan mengklaim sukses sebelum sumber mengonfirmasi.
9. **Portability & Reversibility.** Data, konfigurasi, dan workflow dapat diekspor dan dipulihkan; hindari ketergantungan vendor yang tidak perlu.
10. **Minimal Stack, Progressive Adoption.** App v0.1–v0.2 hanya Flutter/Dart, Riverpod, GoRouter, Dio, Flutter Secure Storage sebagai stack client inti. Tambah package, local DB, runtime atau gateway fisik hanya saat kebutuhan dan gate jelas.
11. **One Intelligence, Multiple Interfaces.** Identitas, state, policy, idempotency dan data authoritative berada di backend. Security/contract gate sebelum native chat; perangkat suara memiliki scope tersendiri.
12. **Value Before Features.** Ukur nilai bagi pengguna; jangan menambah cluster, tool, atau provider hanya demi kompleksitas arsitektur.

### 4.2 Autonomy maturity model (internal)

| Level | Kematangan | Target |
| :--- | :--- | :--- |
| L0 | Conversational — menjawab tanpa tools. | Terlampaui. |
| L1 | Tool-enabled — membaca dan bertindak sesuai instruksi eksplisit. | Terlampaui. |
| L2 | Scheduled proactive — memulai check-in berdasarkan aturan dan menindaklanjuti balasan. | **Baseline v0.2.4.** |
| L3 | Context-aware — menggunakan preferensi, tujuan, pengetahuan, dan sinyal aktivitas dengan izin. | Akhir Era 1. |
| L4 | Supervised autonomous — merencanakan, menjalankan, memeriksa, dan memulihkan pekerjaan multi-step. | Akhir Era 2. |
| L5 | Governed adaptive ecosystem — mengoordinasikan rutinitas personal dan mengusulkan optimasi sistem secara terkontrol. | Visi Era 3. |

HYERA sudah memiliki arsitektur supervisor–specialist sejak v0.2.2 dan elemen awal L3 sejak v0.2.4. Model kematangan ini tidak mengukur kesadaran AI dan bukan standar sertifikasi eksternal. Autonomi tidak sama dengan kewenangan tanpa batas.

---

## 5. Master roadmap

```mermaid
flowchart TD
    subgraph A[Namespace A - Reliable Personal Intelligence]
        A1[0.1 Agnes] --> A2[0.2.5 Alya - released] --> A3[0.3 Alana] --> A4[0.4 Astrid] --> A5[0.5 Aurel] --> A6[0.6 Amara] --> A7[0.7 Angela - conditional]
    end
    subgraph B[Namespace B - Context-Aware Personal Co-Pilot]
        B0[1.0 Beatrice] --> B1[1.1 Bianca] --> B2[1.2 Bella] --> B3[1.3 Brianna] --> B4[1.4 Brenda] --> B5[1.5 Belvina] --> B6[1.6 Bernadette] --> B7[1.7 Beverly] --> B8[1.8 Blair]
    end
    subgraph C[Namespace C - Supervised Autonomous Chief of Staff]
        C0[2.0 Catrine] --> C1[2.1 Celine] --> C2[2.2 Clara] --> C3[2.3 Chloe] --> C4[2.4 Charlotte] --> C5[2.5 Cassandra]
    end
    subgraph D[Namespace D - Adaptive Personal Intelligence Ecosystem]
        D0[3.0 Danielle] --> D1[3.1 Diana] --> D2[3.2 Diandra]
    end
    A7 --> B0
    B8 --> C0
    C5 --> D0
    subgraph APP[Parallel App Track - Android first]
        P1[App 0.1 Foundation] --> P2[App 0.2 Chat] --> P3[App 0.3 Media] --> P4[App 0.4 Proactive] --> P5[App 0.5 Dashboard]
    end
    A2 --> P1
    P5 --> B0
```

Diagram menunjukkan urutan milestone yang direkomendasikan, bukan ketergantungan wajib semua fitur opsional. Eksperimen yang gagal feasibility dapat diarsipkan tanpa menghambat era gate selama tujuan inti tercapai.

| Versi | Codename  | Sasaran utama                                                   | Status                                   |
| :---- | :-------- | :-------------------------------------------------------------- | :--------------------------------------- |
| v0.1  | Agnes     | Personal assistant foundation                                   | HISTORICAL                               |
| v0.2  | Alya      | Memory, modularity, financial analytics, proactive intelligence | v0.2.4 VERIFIED; v0.2.5 RELEASED         |
| v0.3  | Alana     | Knowledge & document intelligence; App foundation paralel       | RELEASED sampai v0.3.13                  |
| v0.4  | Astrid    | Goals, projects & productivity                                  | IN PROGRESS (v0.4.0 live, belum tag)     |
| v0.5  | Aurel     | Reliability, reporting & operational resilience                 | PLANNED                                  |
| v0.6  | Amara     | Personal finance & wealth planning                              | PLANNED                                  |
| v0.7  | Angela    | Hybrid agent runtime integration — n8n + Hermes                 | CONDITIONAL (PoC dan gate keamanan)      |
| v1.0  | Beatrice  | Native Android production & multimodal interaction              | PLANNED                                  |
| v1.1  | Bianca    | Personalization & long-term memory                              | PLANNED                                  |
| v1.2  | Bella     | Interactive actions & approval gateway                          | PLANNED                                  |
| v1.3  | Brianna   | Personal developer & DevOps assistant                           | PLANNED                                  |
| v1.4  | Brenda    | Multi-platform personal hub                                     | PLANNED                                  |
| v1.5  | Belvina   | Life telemetry & context awareness                              | CONDITIONAL (sumber data)                |
| v1.6  | Bernadette   | Predictive intelligence & early warning                         | CONDITIONAL (kualitas data)              |
| v1.7  | Beverly   | Smart Home & IoT Intelligence                                   | CONDITIONAL (hardware dan compatibility) |
| v1.8  | Blair     | Ambient Voice & Hardware Interaction                            | CONDITIONAL (voice/device PoC)           |
| v2.0  | Catrine   | Advanced multi-agent orchestration                              | PLANNED                                  |
| v2.1  | Celine    | Personal wealth research & financial specialist                 | PLANNED                                  |
| v2.2  | Clara     | Research & information intelligence                             | PLANNED                                  |
| v2.3  | Chloe     | Personal secretary & task delegation                            | PLANNED                                  |
| v2.4  | Charlotte | Agent evaluation & governance                                   | PLANNED                                  |
| v2.5  | Cassandra | Private AI & optional local inference                           | CONDITIONAL                              |
| v3.0  | Danielle  | Governed self-optimization                                      | PLANNED                                  |
| v3.1  | Diana     | Personal data interoperability                                  | PLANNED                                  |
| v3.2  | Diandra    | Personal strategic decision intelligence                        | PLANNED                                  |

**Codename tambahan:** Amara, Angela, Brianna, Belvina, Charlotte, Beverly, Blair (25 codename total). Brenda dan Bernadette bergeser karena belum merupakan rilis aktual pada baseline. Empat codename masa depan diganti 20 Des 2026 tanpa mengubah nomor atau isi keluarga ([ADR-ROADMAP-004](roadmap/ADR-ROADMAP-004-codename-masa-depan.md)). Semua sub-versi masa depan di bawah ini adalah usulan rancangan, bukan fitur yang telah diimplementasikan.

---

## 6. Era 0 — Namespace A

v0.1 Agnes sampai v0.7 Angela beserta exit gate Era 0. Rincian: [roadmap/era-0.md](roadmap/era-0.md).

---

## 7. Era 1 — Namespace B

v1.0 Beatrice sampai v1.8 Blair beserta exit gate Era 1. Rincian: [roadmap/era-1.md](roadmap/era-1.md).

---

## 8. Era 2 — Namespace C

v2.0 Catrine sampai v2.5 Cassandra beserta exit gate Era 2. Rincian: [roadmap/era-2.md](roadmap/era-2.md).

---

## 9. Era 3 — Namespace D

v3.0 Danielle sampai v3.2 Diandra beserta exit gate Era 3. Rincian: [roadmap/era-3.md](roadmap/era-3.md).

---

## 10. Arsitektur evolusioner dan strategi teknologi

Arsitektur logis baseline dan target, strategi adopsi teknologi, Angela, batas data dan state. Rincian: [roadmap/arsitektur.md](roadmap/arsitektur.md).

---

## 11. Security, privacy, dan action policy

Action policy minimum (R0–R4) dan baseline privasi serta keamanan. Rincian: [roadmap/keamanan.md](roadmap/keamanan.md).

---

## 12. Quality assurance dan release management

Acceptance gate G0–G5, metrik kualitas, regression matrix v0.2.5, severity, dan alur rilis. Rincian: [roadmap/kualitas.md](roadmap/kualitas.md).

---

## 13. Backlog, dependensi, dan prioritas

### 13.1 Rekonsiliasi enam Brain Dump asli

| Brain Dump | Status / target baru | Keputusan |
| :--- | :--- | :--- |
| 23 Nov — Membaca total aset dan investasi | Existing capability; enhancement Amara v0.6.2–v0.6.3 | `Read Portfolio Summary` tersedia sejak fondasi Finance. Total aset lintas kas/investasi dan net worth baru dianggap lengkap jika data saldo, valuasi, dan kewajiban mendukung. Jangan ulang pembangunan tool hanya untuk mapping sheet. |
| 23 Nov — Catatan teknis release v0.1.4 | HISTORICAL | Arsip sebagai release reference; bukan fitur baru. |
| 24 Nov — Baca folder Google Drive dan jalankan coding CLI | Alana v0.3.4; Angela v0.7.x (pilot); Brianna v1.3.1–v1.3.5 | Pisahkan akses baca dokumen dari eksekusi sistem. Evaluasi reuse Hermes; CLI membutuhkan Bella dan sandbox; Antigravity/CLI/provider pilihan masih conditional. |
| 24 Nov — Rutin tanya progres dan update Google Tasks | VERIFIED v0.2.4 | Sudah terakomodasi. Astrid memperluas goal/project awareness dan adaptive check-in. |
| 25 Nov — GitHub dan Google Maps activity | Brianna v1.3.0; Belvina v1.5.x | GitHub read-only lebih dulu; sinyal ke konteks personal sesudah consent dan state. Lokasi opt-in, akses Timeline tidak dijamin. |
| 25 Nov — Financial awareness / transaksi belum tercatat | VERIFIED v0.2.4 | Check-in sudah tersedia; Amara memperluas data integrity, rekonsiliasi dan budgeting. |

### 13.2 Dependency map — critical paths

| Target | Prasyarat wajib | Tidak perlu ditunggu |
| :--- | :--- | :--- |
| v0.2.5 Alya (RELEASED) | Gate ditutup 30 Nov, snapshot dan restore evidence | Live MCP legacy, integrasi baru. |
| App v0.1 | Alya lock, mock UI, ADR API/identity, HTTPS/auth staging | Angela, Alana selesai, Home Assistant, Drift, Kotlin custom. |
| App v0.2 | App v0.1 security & contract gate PASS; authenticated gateway, idempotency/reply binding | Hermes, IoT, long-term memory. |
| Beatrice | App v0.5 readiness, cross-channel QA, signed release | Wake word, native assistant PoC, Hermes go, IoT hardware. |
| Beverly / Blair | SKU/device feasibility, permission, safety & privacy gate | Seluruh rumah terotomasi, local LLM. |
| Alana Drive | File/knowledge access policy, read-only credential | Autonomous CLI, web dashboard. |
| Astrid goal tracking | Task/calendar identity, action state | Full long-term memory, life telemetry. |
| Amara net worth | Account mapping, balance/valuation/liability data, rekonsiliasi | Predictive ML, specialist agent baru. |
| Angela Hermes | Alya lock untuk PoC; private auth, scoped read-only gateway, session mapping, evaluation/rollback untuk production | Migrasi Supervisor, legacy MCP, Bella untuk pilot read-only tanpa terminal. |
| Bianca semantic memory | Consent, lifecycle, provenance, structured retrieval; evaluasi hasil Angela bila go | Local LLM; tidak harus vector DB eksternal. |
| Brianna CLI | Bella approval, sandbox, Aurel security, repo permission | Semua konektor personal lainnya. |
| Belvina location | Consent, official API feasibility, purpose/retention limits | Maps Timeline otomatis; Telegram pin cukup untuk MVP. |
| Bernadette forecasting | Histori memadai, baseline evaluation, quality checks | Local inference, enterprise data. |
| Catrine autonomy | Durable state, scoped tools, approval, evaluation baseline; hasil Angela jika memilih Hermes | Wajib migrasi ke Hermes atau OpenAI Agents SDK/API. |
| Cassandra local-only | Data classification, hardware/model evaluation, enforceable egress policy | Klaim air-gapped atau seluruh layanan offline. |
| Danielle optimization | Evaluation, staging, approved change, rollback | Self-modification tanpa review. |

### 13.3 Prioritas terdekat

> **HISTORIS (per 8 Desember 2026).** Tabel ini tidak diperbarui lagi. Status terkini ada di [status.md](status.md); urutan prioritas yang berlaku ditetapkan [ADR-ROADMAP-001](roadmap/ADR-ROADMAP-001-percepatan-dan-capability-mapping.md)–[003](roadmap/ADR-ROADMAP-003-perencanaan-mingguan-lintas-proyek.md).

| Prioritas | Pekerjaan | Alasan |
| :--- | :--- | :--- |
| P0 / DONE | v0.2.5 Alya release | 10/10 selesai; pertahankan regression baseline. |
| P0 / DONE | v0.3 Alana `v0.3.0`–`v0.3.6` (PDF Intake & Policy Hardening, Cashflow Correction, XLSX/CSV, OCR, Google Drive, hotfix kategori & latensi, konfirmasi andal + adapter App) | Semua di-tag 3–7 Des 2026, `0` P0/P1 saat rilis. Rincian: [alana.md §6](alana/alana.md#6-peta-progresi-sub-versi-alana-v030--v038--backlog) dan [CHANGELOG.md](../CHANGELOG.md). |
| P0 / DONE | App v0.1 `app-v0.1.0`–`app-v0.1.4` + `gateway-v0.1.0`/`gateway-v0.2.0` + redesign `app-design-v1.0` | Flutter shell, pairing QR + token opaque, chat teks nyata ke Core lewat job async (tag 3–7 Des 2026). `ADR-APP-001`/`002` `Accepted`; `003`–`005` masih `Proposed`. Gate `APP-G04`/`G07` PASS, `G05`/`G06`/`G08` sebagian ([docs/app/README.md](app/README.md)). |
| P0 / DONE | Core `v0.3.7` Alana — konfirmasi deterministik (`F-ALANA-46`) & Document Export | Di-tag `v0.3.7` 8 Des 2026; bukti di [v0.3.7-design.md](alana/v0.3.7-design.md). |
| P0 / DONE | `app-v0.1.5` — gate fondasi `APP-G01`–`G08` & UX chat (`F-APP-18`/`19`) | Di-tag `app-v0.1.5` 8 Des 2026; seluruh gate PASS dan `ADR-APP-001`–`005` `Accepted` ([checklist](app/app-v0.1.5-gate-checklist.md)). |
| P1 / NEXT | App v0.2 conversational interface | Prasyarat gate `app-v0.1.5` terpenuhi; satu identity dan policy lintas channel. Chat teks dasar sudah tersedia sejak `app-v0.1.4`. |
| P1 / NEXT | Core `v0.3.8` Alana — Personal Knowledge Retrieval (RAG) | evaluasi lexical/hybrid vs PGVector lebih dulu. |
| P2 / DISCOVERY | Android system assistant PoC dan Home Assistant satu perangkat | Terisolasi, opsional; tidak menghalangi chat MVP. |
| P1 / DISCOVERY | Angela Hermes PoC setelah Alya lock | Uji build vs adopt sedini mungkin secara terisolasi; tidak menunda Alana dan tidak mengubah production. |
| P1 / CONDITIONAL | v0.7 Angela production read-only bridge | Hanya setelah PoC, keamanan, compatibility, benchmark dan rollback lulus. |
| P1 | v0.4 Astrid goal/project intelligence | Hubungkan rutinitas harian dengan target jangka panjang. |
| P1 | Aurel reliability dan Amara wealth planning | Tingkatkan keandalan dan manfaat finansial tanpa menunggu autonomi. |
| P2 | Bianca memory, Bella approval, Brianna read-only developer | Tingkatkan konteks dan kemampuan coding secara bertahap. |
| P2 / CONDITIONAL | Belvina telemetry dan Bernadette forecasting | Bergantung akses, kualitas data, dan manfaat yang terbukti. |
| P3 / LATER | Era C–D advanced autonomy dan adaptive ecosystem | Prasyarat governance, state, evidence dan feasibility lebih besar. |

Roadmap tidak menetapkan estimasi hari kerja atau target tanggal tanpa kapasitas developer, data pengujian dan akses API. Gunakan release gate sebagai dasar sequencing. Jika ada kebutuhan penting, micro-goal berisiko rendah dapat dipercepat dengan ADR tanpa mengubah visi keluarga versi.

---

## 14. Migrasi roadmap dan tata kelola dokumentasi

### 14.1 Perubahan dari roadmap sebelumnya

| Roadmap lama | Roadmap baru |
| :--- | :--- |
| Executive/government intelligence sebagai tujuan utama | Personal Intelligent Assistant sebagai satu-satunya product direction. |
| v0.2.2 WoW revenue variance | v0.2.2 tool clustering; v0.2.4 cashflow WoW & proactive intelligence. |
| SQLite/Redis sebagai rencana chat memory | PostgreSQL chat memory aktual; database n8n sendiri diaudit terpisah. |
| v0.2.3 Live MCP sebagai milestone yang akan dilanjutkan | ARCHIVED / RESERVED; tidak lagi menjadi dependensi. |
| Evening Wrap-Up & Task Nudge sebagai rutinitas aktif | Nonaktif; Check-in terpadu menggantikan fungsi operasional terkait. |
| v0.3 Alana terbatas PDF/Excel | Document intake, OCR, Drive, export, knowledge retrieval. |
| v0.4 Astrid calendar sync dan reminder | Goal/project intelligence, commitment, review, adaptive check-in. |
| v0.5 Aurel official reports | Personal reporting, resilience, observability, security. |
| Wealth planning belum memiliki keluarga versi sendiri | **v0.6 Amara** — personal finance and wealth planning. |
| Roadmap sebelumnya tidak memiliki strategi Hermes | **v0.7 Angela** — hybrid runtime integration, PoC dapat dimulai setelah Alya lock; optional adoption. |
| Blueprint WoW lama: week_offset, delta_pct null dan Weekly Review Senin 07:00 | Export aktual: mode minggu_ini/minggu_lalu, perubahan berupa string, Weekly Review Minggu 22:00 dan kalkulasi mandiri. |
| Session key didokumentasikan tanpa prefix | Pertahankan awalan literal `=` pada reply binding, backup/restore dan mapping runtime. |
| v1.0 Beatrice memperkenalkan STT | STT sudah existing; Beatrice fokus Android production, TTS, multimodal; Mini App opsional. |
| v1.1 Bianca hanya voice tone | Voice persona + long-term memory dan preference governance. |
| v1.2 Bella approval pertama | Approval UI lanjutan; action policy dasar sudah di Alya. |
| v1.3 Brenda / v1.5 Bridget (kini Bernadette, ADR-ROADMAP-004) | **v1.3 Brianna** baru, Brenda bergeser ke v1.4, **v1.5 Belvina** baru, Bernadette bergeser ke v1.6. |
| v2.0 Catrine memperkenalkan multi-agent | Advanced orchestration: planner, durable jobs, shared state, review. |
| v2.1 Celine Tax & Revenue Scout | Personal Wealth & Financial Specialist. |
| v2.2 Clara analisis ekonomi untuk instansi | Personal research, market and information intelligence. |
| v2.3 Chloe sekretaris dan delegasi staf | Personal secretary, commitment tracking dan agent job delegation. |
| v2.4 belum terdefinisi | **v2.4 Charlotte** — advanced agent evaluation & governance. |
| v2.5 Cassandra 100% air-gapped sebagai target absolut | Private AI/local inference conditional dan data routing yang dapat diuji. |
| v3.0 Danielle enterprise self-evolving | Governed personal self-optimization. |
| v3.1 Diana cross-agency interoperability | Personal interoperability & portability. |
| v3.2 Daphne (kini Diandra, ADR-ROADMAP-004) strategic policy simulator | Personal strategic decision intelligence. |
| Android sebelumnya dimulai di Beatrice | App v0.1–v0.5 paralel setelah Alya; Beatrice production. |
| Kotlin-only / seluruh stack sejak awal | Flutter-first, lima komponen inti; Kotlin hanya native bridge setelah PoC. |
| Belum ada milestone ambient | v1.7 Beverly + v1.8 Blair, Home Assistant dan perangkat BARDI conditional. |

Penomoran masa depan ini adalah rancangan baru berdasarkan izin pemilik proyek untuk menambah versi/codename. Tidak ada tag yang sudah terbit diberi nomor ulang.

### 14.2 Peran dokumen

```text
HYERA/
├── README.md                   # Ringkasan produk, kemampuan, arsitektur, setup
├── CHANGELOG.md                # Riwayat rilis aktual dan catatan migrasi
├── docs/
│   ├── versioning.md           # Pintu masuk roadmap: visi, governance, prinsip, master roadmap, prioritas, tata kelola (file ini)
│   ├── roadmap/                # Rincian roadmap yang dipindah dari file ini (isi apa adanya, nomor bagian tetap)
│   │   ├── baseline-alya.md    # §3 baseline v0.2.4–v0.2.5 (riwayat)
│   │   ├── era-0.md … era-3.md # §6–§9 rincian per era dan codename
│   │   ├── arsitektur.md       # §10 arsitektur dan strategi teknologi
│   │   ├── keamanan.md         # §11 action policy, privasi, keamanan
│   │   ├── kualitas.md         # §12 gate, metrik, regression, rilis
│   │   └── app-track.md        # §15 HYERA App parallel track
│   ├── status.md               # Sumber status tunggal: versi, tag, matrix kompatibilitas
│   ├── findings.md             # Daftar temuan lintas komponen
│   ├── aturan-pengembangan.md  # SOP kerja, Git, privasi, QA, multi-agen, sinkron rilis
│   ├── alya/                   # Blueprint dan rancangan v0.2.x Alya (arsip)
│   ├── alana/                  # Blueprint v0.3.x Alana, rancangan per rilis, brief agen
│   └── app/                    # Blueprint App, ADR-APP-001–005, rancangan gateway, kontrak API, progres, desain
├── apps/hyera_app/             # Client Android Flutter
├── services/gateway/           # HYERA Gateway (FastAPI /api/v1)
├── db/migrations/              # Migrasi PostgreSQL Core dan gateway (+ rollback)
├── scripts/                    # Skrip bantu dokumentasi (read-only)
├── workflows/                  # Ekspor n8n tersanitasi (dari server)
├── tests/                      # Logika deterministik, unit test, fixture sintetis
└── docker-compose.yml          # Konfigurasi deployment
```

Pohon di atas mengikuti file yang benar-benar ada per 8 Desember 2026. Rencana lama yang belum dibuat: `docs/backlog.md`, `docs/adr/` (ADR App ada di `docs/app/`), `docs/angela/README.md`, dan `.env.example`; isi yang dulu direncanakan untuk `architecture.md`, `security.md`, dan `evaluation.md` kini ada di `docs/roadmap/arsitektur.md`, `keamanan.md`, dan `kualitas.md`.

### 14.3 Source-of-truth rules

1. Untuk fakta implementasi dan release: workflow export aktual, Git tag, execution/test evidence, dan konfirmasi pemilik proyek.
2. Untuk arah produk: `docs/versioning.md` setelah disetujui pemilik proyek.
3. Untuk detail implementasi per codename: blueprint terkait, dengan ADR ketika berbeda dari roadmap.
4. Untuk release history: `CHANGELOG.md` dan tag; jangan memasukkan feature planned seolah implemented.
5. Untuk ide: backlog/Brain Dump; status berpindah menjadi planned hanya setelah scope dan dependensi disepakati.

### 14.4 Catatan basis dokumen

Revisi ini disusun dari:

- `README.md` versi unggahan 25 November 2026 — identitas HYERA, struktur proyek, platform, roadmap awal.
- `versioning.md` versi unggahan 25 November 2026 — namespace, codename, historical milestones dan tujuan era lama.
- `codename_alya_README.md` — blueprint v0.2.x, keputusan PostgreSQL, routing/clustering, WoW dan production gate.
- Enam export workflow v0.2.2 yang sebelumnya ditinjau — Personal Assistant, dua specialist cluster, Morning Briefing, Evening Wrap-Up dan Task Nudge.
- Rekap HYERA hingga v0.2.4 Alya dan klarifikasi pemilik proyek 26 November 2026 — status 11/11 valid, max iterations berbeda, serta product scope personal.
- `Hyera Weekly Review (v0.2.4 Alya).json` — 11 node, cron Minggu 22:00 WIB, output plain text, kalkulasi mandiri, memory expression.
- `Hyera Tool - WoW Analytics.json` — 3 node, input mode, output string, baseline nol berbentuk teks.
- Klarifikasi pemilik 27 November 2026 — tambahan satu tool Finance dan awalan literal `=` pada session key.
- Dokumentasi upstream Hermes Agent (API Server, MCP, Configuration, Security; tautan pada Angela) — dasar feasibility, bukan bukti integrasi HYERA.
- `alya.md` revisi 30 November 2026 — status release v0.2.5, 10 micro-goals, latency, failure semantics, backup dan regression.
- Keputusan pemilik 30 November 2026 — Flutter minimal stack, security/contract gate sebelum App v0.2, native capability PoC, Dart-first; Android phone, laptop Windows, server Ubuntu i7 gen 8 RAM 8 GB, rencana BARDI dan multi-interface.
- Referensi teknis Flutter dan Android pada §15.9 (ditinjau 30 November 2026); package/API/hardware wajib divalidasi kembali saat implementasi.

Rincian masa depan, acceptance criteria, codename tambahan, dan rancangan state adalah proposal arsitektur. Ketersediaan provider/API, biaya, performa, hardware, serta kelayakan setiap integrasi harus divalidasi pada milestone terkait. Tidak ada pengujian langsung instance n8n atau perubahan workflow dalam proses penyusunan roadmap ini.

---

## 15. HYERA App — Parallel Development Track

Strategi App paralel, stack minimal, Unified API, kontrak v1 dan gate `APP-G01`–`G08`, roadmap App v0.1–v0.5, QA dan rilis. Rincian: [roadmap/app-track.md](roadmap/app-track.md).

---

## Next actionable milestone

**Core v0.3 Alana — Knowledge & Document Intelligence + App v0.1 Flutter Foundation (parallel).**

1. Bekukan snapshot v0.2.5 yang telah dirilis; pertahankan 11/11 baseline, 10/10 hardening dan kontrak session/finance.
2. Tulis blueprint App v0.1 dan ADR-APP-001–005; siapkan mock API dan Flutter shell pada Windows, menggunakan stack minimal.
3. Implementasikan gateway staging terautentikasi dan adapter shared core dengan synthetic data; uji APP-G01–G08 sebelum membuka native chat real.
4. Setelah gate lulus, lanjut App v0.2; Core Alana berjalan tanpa menunggu Hermes/HA. Native capability PoC terpisah bila ada waktu/kapasitas; tidak menghalangi fitur inti.
5. Dokumentasikan evidence, tag komponen dan compatibility matrix; revisi README setelah master roadmap disetujui.

> **North Star:** One intelligence, multiple interfaces. HYERA semakin memahami kehidupan pengguna dan membantu dunia digital maupun fisik secara personal, terukur, dapat dipulihkan, dan berada di bawah kendali pengguna.
