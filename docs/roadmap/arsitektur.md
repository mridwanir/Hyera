# 👑 HYERA Roadmap — Arsitektur Evolusioner dan Strategi Teknologi

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 10. Arsitektur evolusioner dan strategi teknologi

### 10.1 Baseline logical architecture (v0.2.4)

Diagram historis; v0.2.5 menambahkan hardening sesuai §3.9. Tidak menyiratkan App/Gateway sudah berjalan.

```mermaid
flowchart TD
    U[Telegram user] --> I[Input validation / STT]
    I --> R[Routing + session context]
    R --> S[Personal Supervisor]
    S --> W[Workspace and Notes Cluster]
    S --> F[Finance and Market Cluster]
    W --> G[Calendar / Tasks / Gmail / Brain Dump]
    F --> H[Cashflow / portfolio / market data]
    F --> V[Deterministic weekly analytics]
    C[Proactive Check-in] --> G
    C --> H
    B[Morning Briefing] --> G
    Q[Weekly Review] --> QR[Build Weekly Review - separate WoW logic]
    Q --> G
    Q --> H
    QR --> T
    Q --> P
    S <--> P[(PostgreSQL Chat Memory)]
    C --> P
    S --> T[Telegram delivery + fallback]
    C --> T
    B --> T
    T --> U
```

Diagram merupakan abstraksi kapabilitas; `QR` dan `V` sengaja terpisah sesuai export v0.2.4. Alur aktual Weekly Review lengkap ada di bagian 3.7. Jalur eksperimen legacy sengaja tidak ditampilkan karena di luar core roadmap.

### 10.2 Target architecture (Era 2–3)

```mermaid
flowchart TD
    U[User: Android / Telegram / Web / Voice] --> G[Unified API / Identity / Intake / Routing]
    E[Schedule and consented events] --> G
    G --> O[Supervisor and Job Planner]
    O --> P[Policy and Approval Gateway]
    P --> H[Hermes runtime - conditional Athena]
    H --> X
    H --> V
    P --> W[Workspace and Goal Specialist]
    P --> F[Finance and Wealth Specialist]
    P --> K[Knowledge and Research Specialist]
    P --> D[Developer and DevOps Specialist]
    P --> C[Context and Planning Specialist]
    P --> HA[Scoped Home Assistant adapter - conditional]
    HA --> IOT[Authorized devices and scenes]
    HA --> V
    W --> X[Scoped integrations / deterministic services]
    F --> X
    K --> X
    D --> Y[Isolated job runner / sandbox]
    C --> X
    X --> V[Result Validation and Evidence]
    Y --> V
    V --> O
    V --> R[User-facing synthesis and status]
    O <--> S[(Memory / Job State / Preferences)]
    P --> A[(Action audit / approvals)]
    X --> A
    Y --> A
    V --> A
```

### 10.3 Technology adoption strategy

| Komponen | Baseline | Arah pengembangan | Keputusan |
| :--- | :--- | :--- | :--- |
| Orchestration | n8n visual editor | Sub-workflow, queue/worker jika perlu, reusable workflows | Tetap backbone utama. |
| LLM | Provider/model dikonfigurasi di workflow | Provider adapter, evaluation, routing | Model dapat diganti; nama model bukan identitas permanen HYERA. |
| Calculation | n8n Code node | Shared deterministic library/service bila kompleks | Kode untuk angka, tanggal, validasi. |
| Memory | PostgreSQL Chat Memory (key efektif berawalan `=`) | Preference, semantic/episodic, procedural memory; Hermes memory/skills opsional | Postgres untuk chat/action state; mapping dan lifecycle terpisah, evaluasi provider. |
| State | Workflow + chat context | Check-in/action/job state tables | Pisahkan lifecycle dari riwayat percakapan. |
| Knowledge | Brain Dump, dokumen/Sheets existing | Drive, extraction, RAG | Read-only dulu; provenance dan permission-aware. |
| Interaction | Telegram | Flutter Android-first, web/Windows, voice devices | Shared identity/state; Mini App opsional. |
| Client stack | Belum ada App | Flutter, Riverpod, GoRouter, Dio, Flutter Secure Storage | Minimal App v0.1–v0.2; plugin media/push kemudian, Drift hanya bila perlu. |
| Unified API | Telegram workflow ingress | Lightweight private gateway (FastAPI kandidat), versioned API, async jobs | Wajib security gate sebelum App v0.2; tidak menunggu Hermes. |
| Native extensions | Belum ada | Kotlin + Pigeon/MethodChannel jika plugin tidak cukup | PoC khusus pada HP target sebelum komitmen system assistant/hotword. |
| Smart home | Belum ada hardware | Home Assistant, BARDI preferred | Brielle/Blair conditional; beli setelah SKU compatibility. |
| Agent runtime | n8n AI Agent / specialist sub-workflows | Hermes Agent (Athena), Agents SDK/API atau custom services sebagai alternatif | CONDITIONAL; PoC Athena, reuse Brianna/Catrine setelah benchmark. |
| MCP | Eksperimen historis; dua export baru `availableInMCP: true` | Personal read-only tool gateway Athena | Scope eksplisit dan autentikasi; jangan mengekspos seluruh instance. |
| System execution | n8n integration nodes | Sandbox/job runner | Wajib approval, least privilege, audit. |
| Privacy mode | Self-hosted workflow + cloud tools/model | Local inference opsional | Self-hosted tidak otomatis berarti semua data lokal. |
| Deployment | Docker Compose (dokumen awal Windows/Ubuntu) | Staging, pinned versions, backup/recovery | Verifikasi konfigurasi aktual sebelum perubahan. |

### 10.3a Arsitektur target Athena — hybrid runtime (conditional)

```mermaid
flowchart TD
    U[Telegram user] --> N[HYERA n8n - identity and routing]
    S[HYERA schedules] --> N
    N --> R[Routine workflow / deterministic logic]
    N --> B[Hermes bridge - scoped request]
    B --> H[Hermes isolated agent profile]
    H --> M[Read-only MCP gateway / API]
    M --> R
    R --> G[Google Workspace and Sheets]
    R --> V[Validated result]
    H --> V
    V --> N
    N --> T[Telegram response]
    N <--> P[(Postgres chat / action state)]
    H <--> K[(Hermes session / reviewed skills)]
```

Akses Hermes ke gateway tidak mengizinkan pemanggilan ulang Supervisor atau bridge. n8n adalah pemilik ingress, schedule, write dan delivery. Hermes tidak memiliki bot production atau cron duplikat. Untuk pekerjaan kompleks yang kelak membutuhkan write, Hermes mengusulkan action terstruktur, lalu policy/approval dan executor n8n atau sandbox yang disetujui melakukan eksekusi sekali. Jalur tersebut baru boleh diaktifkan setelah Bella/Brianna lulus.

| Domain | Owner | Hermes role (jika go) |
| :--- | :--- | :--- |
| Telegram, proactive schedules | n8n | Tidak mengirim/menjadwalkan rutinitas secara independen |
| Cashflow / WoW / Tasks / Calendar | n8n + sumber data existing | Konsumsi hasil read-only; tidak menghitung ulang angka atau mutate |
| Research / planning | n8n Supervisor sebagai entrypoint | Agent runtime untuk tugas kompleks yang didelegasikan |
| Conversation / reply binding | Postgres + n8n | Session terpisah, mapped; tidak menulis langsung chat history |
| Skills / agent memory | Hermes profile terisolasi | Review, provenance, scoped retrieval; tidak mengganti policy |
| Authorization / audit | HYERA policy gateway | Approval upstream tambahan, bukan pengganti enforcement HYERA |

**Fallback:** Hermes unavailable → n8n tetap berjalan; bila tugas membutuhkan Hermes, beri status blocked/partial dan opsi retry eksplisit. Jangan menjalankan ulang write yang hasilnya ambigu. Gunakan feature flag dan circuit breaker; rollback berarti menonaktifkan route bridge, bukan menghapus riwayat/ledger. Pindah Supervisor ke Hermes hanya melalui ADR terpisah setelah bukti nilai, compatibility dan migration test tersedia.

### 10.4 Kapan memecah n8n menjadi custom service?

Buat ADR jika setidaknya satu kondisi nyata ditemukan: test unit sulit direproduksi dalam Code node, job multi-step membutuhkan checkpoint/recovery yang rumit, latency/resource SLO tidak tercapai, reusable logic dipakai banyak workflow, atau sandbox khusus tidak dapat diisolasi dengan aman dalam n8n. Catat alternatif (termasuk tetap menggunakan n8n), benchmark, biaya maintenance, risiko, migrasi, dan rollback. Jangan memigrasikan seluruh sistem hanya untuk menggunakan framework agent terbaru.

### 10.5 Data ownership & state boundaries

| Data | Source of truth / aturan |
| :--- | :--- |
| Calendar / task | Provider yang dipilih pengguna; simpan referensi dan hasil, bukan status duplikat tanpa sinkronisasi. |
| Cashflow / portfolio | Ledger dan sumber valuasi terverifikasi; pemisahan transaksi, saldo, harga, snapshot. |
| Working memory | Postgres chat memory per user/session dengan key efektif persis (termasuk `=`); window terbatas tidak sama dengan seluruh pengetahuan personal. |
| Hermes session / skill state (future) | Storage Hermes terisolasi, mapping session eksplisit di HYERA; bukan pengganti ledger, task state, action log, atau chat history; consent dan lifecycle terpisah. |
| Semantic / episodic memory | Facts/events yang memiliki provenance dan lifecycle; user-editable, tidak otomatis otoritatif. |
| Procedural memory | Aturan pengguna yang eksplisit, versioned, tunduk pada security policy. |
| Knowledge / documents | File asli dan metadata sumber; index turunan dapat dibangun ulang. |
| Check-in / action / job state | Dedicated state internal dengan ID stabil, TTL yang relevan, status dan audit. |
| Telemetry | Sinyal opt-in yang dibatasi tujuan, akses, freshness dan retention. |
