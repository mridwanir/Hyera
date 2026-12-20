# 👑 HYERA Roadmap — Era 1 — Namespace B (v1.0–v1.8)

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 7. Era 1 — Namespace B

**Context-Aware Personal Co-Pilot** — target: HYERA mengenal preferensi, memahami konteks yang diizinkan, mendukung berbagai media, dan dapat membantu pekerjaan kompleks dengan konfirmasi. Agent runtime eksternal hanya diadopsi setelah pilot membuktikan manfaat.

### 7.1 🎙️ v1.0 Beatrice — Native Android Production & Multimodal Interaction

**Dependensi:** App v0.1–v0.5 dan gate §15, Alana untuk attachment, Aurel untuk operasional, Amara untuk dashboard wealth yang lengkap. Angela opsional; n8n-only harus tetap berjalan. Beatrice adalah milestone production, bukan awal menulis aplikasi. Flutter Android-first; Telegram tetap aktif; Mini App hanya opsi bila bernilai.

| Sub-versi Core | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.0.0 — Unified Production Release | Sinkronisasi API compatibility, App signed release, Android chat, voice note/STT/TTS, push, dashboard inti, Telegram fallback. | App v1.0.0 dapat diinstal pada HP target, upgrade dan rollback aman, tidak ada P0/P1; cross-channel regression lulus. |
| v1.0.1 — Multimodal Quality | Foto/dokumen/caption sesuai kontrak Alana, aksesibilitas, retry upload, text fallback. | Unsupported/invalid data ditolak; izin mic/file dihormati; angka dan action sama lintas media. |
| v1.0.2 — Interactive Voice | Push-to-talk atau real-time voice jika provider mendukung; latency benchmark, interupsi, transkrip, konfirmasi sebelum action. | Audio dapat dibatalkan/diulang tanpa duplicate write; kehilangan koneksi aman; text tetap tersedia. |
| v1.0.3 — Production Interaction Quality | Observability app, crash recovery, session/device revoke, accessibility, notification routing; evaluasi Mini App opsional. | p50/p95, error rate, battery dan delivery diukur; pengguna dapat mengatur privacy dan fallback. |

**DoD:** Android production usable tanpa Telegram sebagai prasyarat UI; backend tetap satu, Telegram masih dapat dipakai. System Assistant, lock-screen dan always-on wake word bukan gate Beatrice; PoC pada Blair atau exploration track, adopsi conditional.

### 7.2 🧠 v1.1 Bianca — Personalization & Long-Term Memory

**Dependensi:** knowledge retrieval, durable state dan data lifecycle. Semantic memory berbeda dari RAG dokumen serta chat history. Bila Angela go, evaluasi memory/session search/skills Hermes sebagai provider di balik kontrak HYERA. Jangan membangun ulang fitur yang memenuhi acceptance; batas kapasitas, provenance, review, deletion dan export tetap diuji. Postgres conversation/action state tidak diganti otomatis.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.1.0 — User Profile & Preferences | Bahasa, tone, waktu tenang, format jawaban, prioritas, aturan personal; preference registry terstruktur. | Preferensi dapat dilihat, diubah, dihapus; aturan baru mengalahkan preferensi lama; tidak menyimpulkan atribut sensitif tanpa izin. |
| v1.1.1 — Semantic & Episodic Memory | Ekstraksi kandidat fakta/keputusan, timestamp, provenance, confidence, konfirmasi untuk informasi penting; retrieval terarah. | Fakta relevan tersedia setelah window chat terlewati; fakta kadaluarsa/bertentangan diberi penanda; tidak menyimpan semua chat sebagai fakta. |
| v1.1.2 — Procedural Memory | Simpan rutinitas dan SOP personal sebagai aturan eksplisit, versioned dan reversible; gunakan policy precedence. | Instruksi yang diubah tidak menghasilkan dua aturan bertentangan; pengguna dapat menonaktifkan prosedur. |
| v1.1.3 — Voice & Persona Personalization | Pengaturan kecepatan/tone TTS, gaya bilingual opsional, mode fokus vs kasual, consistency tests. | Persona konsisten lintas channel tanpa mengorbankan fakta dan keamanan; pengguna dapat mengembalikan default. |
| v1.1.4 — Memory Governance | Review/correct/delete, TTL, export, consent, selective retrieval, propagation ke index/cache; audit source. | Memory yang dihapus tidak diambil kembali dari index/cache aktif; backup lifecycle dijelaskan; preferensi tidak menimpa otorisasi. |

**DoD:** pengguna dapat mengetahui dan mengendalikan apa yang HYERA ingat; memori tetap akurat dan tidak menjadi sumber kebenaran palsu.

### 7.3 🎛️ v1.2 Bella — Interactive UI & Human Approval

**Dependensi:** basic action policy Alya, action log Aurel, identity Beatrice. Mekanisme konfirmasi sederhana sudah wajib sebelum era ini; Bella memperluas UI dan policy. Jika Hermes digunakan, mapping approval runtime ke action ID/payload hash HYERA wajib diuji; deny-by-default jika approval tidak dapat diteruskan dengan aman.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.2.0 — Telegram Interactive Actions | Inline keyboard, callback handler, approve/reject/snooze, validasi chat/user, expiry, single-use action token. | Callback expired, replay, user berbeda ditolak; klik action valid menghasilkan hasil terverifikasi. |
| v1.2.1 — Approval Gateway | Pending action store dengan target, payload, scope, risiko, expiry; approval terikat hash payload; review sebelum side effect. | Mengubah payload setelah approval memerlukan approval baru; reject/cancel tidak mengeksekusi action. |
| v1.2.2 — Permission Policy & Audit | Action classes, allowlist, read/write scopes, policy enforcement sebelum tool, audit log dan revocation. | Policy deny tidak dapat dilewati prompt/model; tindakan terkait punya jejak approval dan result. |
| v1.2.3 — Interactive Planning & Undo | Preview multi-step plan, konfirmasi per langkah berisiko, status/undo untuk action reversible. | Pengguna dapat menolak sebagian rencana; rollback tidak menyatakan berhasil bila aksi sebenarnya tidak dapat dibalik. |

**DoD:** setiap action berisiko dapat ditinjau, dibatasi, disetujui, ditolak, dan diaudit secara eksplisit. Bella merupakan dependensi wajib untuk execution berisiko di Brianna.

### 7.4 💻 v1.3 Brianna — Personal Developer & DevOps Assistant [NEW]

**Dependensi:** Bella, Aurel, repository allowlist. **Strategi:** read-only → proposal → sandboxed write → controlled deployment. Jika Angela go, prioritaskan evaluasi terminal/sandbox/skills Hermes sebelum membangun executor baru; akses CLI eksternal tetap membutuhkan instalasi, scope, approval dan bukti kelayakan. Jangan memberikan raw shell host kepada LLM.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.3.0 — GitHub Read-Only Intelligence | Akses repository personal yang diizinkan, commits, issues, PR, release, CI status; webhook opsional dengan signature verification. | Data hanya dari repo allowlist; source link dan timestamp benar; tidak ada write. |
| v1.3.1 — Coding Agent Feasibility Pilot | Evaluasi Hermes (jika Angela go), Claude CLI, Antigravity CLI jika tersedia resmi, OpenAI Agents SDK/API atau alternatif; benchmark task nyata, biaya, latensi, reliability. | Minimal satu opsi dibuktikan pada repo dummy; tidak mengasumsikan CLI tersedia atau akses host otomatis; ADR pilih/menolak runtime. |
| v1.3.2 — Controlled Execution Bridge | Isolated worker/container atau job runner, least privilege, command/tool allowlist, directory policy, network restriction, timeout, resource cap, log redaction; approval terikat action. | Percobaan akses di luar repo, secret, command terlarang, dan timeout diblokir; job dapat dihentikan; host production tidak terekspos. |
| v1.3.3 — Code Review & Testing | Agent membaca repo, mengusulkan diff, menjalankan test dalam sandbox, menghasilkan laporan hasil dan failure. | Test log dan diff tersedia; perubahan hanya di branch/worktree sementara; kegagalan test tidak diklaim sukses. |
| v1.3.4 — Approved Change & PR Workflow | Buat branch/commit/PR sesuai persetujuan, CI verification, reviewer gate; larang merge/deploy otomatis secara default. | Approval sesuai diff/target; PR dapat ditelusuri; branch protection dan secret scanning berlaku. |
| v1.3.5 — Durable Developer Jobs | Job state, progress, checkpoint, cancel, retry yang aman, bounded iteration/cost, laporan akhir; opsional controlled deploy terpisah. | Job bisa berhenti dan dilanjutkan tanpa duplikasi side effect; deploy bila diizinkan tetap memakai approval baru dan rollback plan. |

**DoD:** HYERA mampu membantu proyek development personal secara aman, dari pembacaan repo hingga proposal perubahan yang diuji. Integrasi provider tertentu tidak menjadi syarat jika opsi lain memenuhi tujuan.

**Anti-scope:** SSH bebas ke host, penggunaan token administrator, auto-merge ke main, akses repo tempat kerja tanpa izin, menyebarkan secret, atau self-modification production.

**Catatan worker dan penegakan push (13 Desember 2026, [ADR-ROADMAP-001](ADR-ROADMAP-001-percepatan-dan-capability-mapping.md), [ADR-LLM-001](ADR-LLM-001-konteks-pemakaian-model.md)):**

- **Rumusan:** Brianna = *controlled orchestration of existing coding CLIs*. HYERA tidak membangun coding agent; job spec, approval, antrean, isolasi, dan pengumpulan bukti tetap dibangun HYERA.
- **Worker target (G1, disetujui owner 13 Des 2026):** laptop owner dengan **akun Windows terpisah**, tanpa akses keystore rilis Android, kredensial pribadi, dan kredensial push; hanya folder kerja allowlist. Tidak dipasang sebelum prasyarat `v1.3.2` (D5).
- **Push dicegah secara teknis:** akun worker tidak punya token atau SSH key remote. HYERA atau owner yang push setelah review dan persetujuan terpisah.
- **Commit dibatasi:** aturan tool CLI + hook di workspace worker; HYERA memeriksa tidak ada commit baru sebelum review. Kerja hanya di branch/worktree sementara (`v1.3.3`).
- **Pilot `v1.3.1`:** Claude Code (langganan Pro, mode non-`--bare`) sebagai jalur utama, Codex CLI sebagai pembanding; repo dummy, interaktif. Setelan worker wajib menolak hook dan server MCP dari folder proyek.

### 7.5 🖥️ v1.4 Brenda — Multi-Platform Personal Hub

**Dependensi:** Android production Beatrice, profile Bianca, approval Bella. Flutter shared codebase diuji untuk web Windows terlebih dahulu; desktop executable opsional dengan Windows SDK/toolchain jika diperlukan. Nomor v1.3 lama dipindahkan karena belum dirilis. Jika Angela go, evaluasi channel adapter Hermes tanpa mengaktifkan dua pemilik bot atau jadwal; satu identity dan action gateway tetap wajib.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.4.0 — Personal Web Dashboard | Timeline, goals, tasks, financial overview, knowledge search, job status; responsive web, read-only terlebih dahulu. | Angka/status identik dengan sumber; sesi terautentikasi; logout dan revoke session berfungsi. |
| v1.4.1 — Cross-Channel State | Shared user ID, thread mapping, preference sync, pagination, idempotency lintas Telegram/Android/Web; channel adapter. | Berpindah channel mempertahankan konteks yang diizinkan; pesan dan action tidak dieksekusi ganda. |
| v1.4.2 — Scoped Access & Notification Preferences | Pengelolaan sesi/perangkat, pemilihan channel, quiet hours, optional limited roles bila memang diperlukan; bukan platform multi-user. | Akses perangkat dicabut segera; notifikasi tidak diduplikasi; default single-owner tetap aman. |
| v1.4.3 — Personal Control Center | Pengaturan memory, privacy, approval, workflow toggles, biaya dan export dari dashboard; audit konfigurasi. | Pengguna dapat mengelola pengaturan tanpa mengedit prompt; perubahan policy sensitif memerlukan autentikasi ulang/konfirmasi. |

**DoD:** channel baru tidak membuat sumber data atau memory terfragmentasi; pengaturan dan status konsisten.

### 7.6 🧭 v1.5 Belvina — Life Telemetry & Context Awareness [NEW]

Jika Angela go, Hermes dapat menalar sinyal terkurasi; pengumpulan data, consent, retention dan korelasi ID tetap dikelola HYERA. Tidak ada akses lokasi/aktivitas mentah tanpa scope.

**Status:** CONDITIONAL untuk sumber telemetry. **Dependensi:** consent, profile, goals, GitHub read-only, permission UI, data lifecycle.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.5.0 — Context Event Registry | Normalisasi sinyal Calendar, Tasks, Finance, GitHub dan project activity; event timestamp, source, consent scope, confidence. | Event dapat ditelusuri dan didedup; commit tidak otomatis berarti task selesai. |
| v1.5.1 — Cross-Source Context | Kaitkan event dengan goal/project yang diizinkan; contextual suggestions, provenance, freshness; jangan mengasumsikan korelasi adalah sebab-akibat. | Saran mencantumkan alasan dan sumber; konflik data tidak diselesaikan dengan dugaan. |
| v1.5.2 — Opt-In Mobility Context | Telegram location pin yang dibagikan pengguna, lokasi agenda, estimasi perjalanan melalui API resmi bila tersedia; uji kelayakan Maps/Timeline tanpa asumsi akses otomatis. | Lokasi hanya digunakan dalam scope izin, waktu dan retensi terbatas, delete/revoke berfungsi; tidak ada continuous tracking default. |
| v1.5.3 — Context-Aware Proactivity | Event-triggered suggestions, notification budget, quiet hours, acknowledgement, snooze, stale-context rejection. | Tidak mengirim notifikasi jika kebutuhan sudah ditangani; pengguna dapat menolak kategori sinyal; tidak mengganggu rutinitas. |
| v1.5.4 — Personal Activity Review | Ringkasan aktivitas mingguan yang dapat dipilih: project, agenda, pengeluaran, pencapaian; bukan surveillance score. | Ringkasan mencerminkan event yang tersedia, memperlihatkan gap data, dan dapat dimatikan. |

**DoD:** HYERA memahami konteks yang sengaja diberikan atau diizinkan, bukan memonitor seluruh aktivitas secara diam-diam. Integrasi lokasi dapat dihilangkan tanpa menggagalkan seluruh keluarga versi.

### 7.7 📈 v1.6 Bernadette — Predictive Personal Intelligence & Early Warning

**Status:** CONDITIONAL pada histori dan kualitas data. **Dependensi:** Amara, Astrid, Belvina (hanya sinyal relevan). Nomor v1.5 lama digeser dan fokus diubah menjadi personal.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.6.0 — Forecasting Baseline | Proyeksi cashflow, budget burn, kebutuhan tabungan atau beban jadwal dengan metode sederhana; train/test chronological split, benchmark naïve. | Model dibanding baseline dan hanya dipakai jika berguna; hasil menyatakan horizon, asumsi, dan error historis. |
| v1.6.1 — Personal Anomaly Detection | Deteksi pengeluaran tidak lazim, jadwal overload, atau deviasi target berdasarkan threshold dan data historis; user feedback. | Alert menunjukkan data dan alasan; perubahan kebiasaan tidak dilabeli masalah secara otomatis; false positive diukur. |
| v1.6.2 — Early Warning & Scenario Preview | Peringatan potensi shortfall budget/goal, workload conflict, cash buffer; scenario sederhana dengan rentang. | Forecast tidak dianggap kepastian; data kurang menampilkan no forecast; tidak ada keputusan finansial otomatis. |
| v1.6.3 — Calibration & Drift Monitoring | Backtest, calibration, drift, perbandingan error dan feedback; fallback rule-based jika model memburuk. | Model dapat dinonaktifkan atau diganti; versi data/model tercatat; kualitas lebih buruk tidak dipromosikan. |

**DoD:** prediksi memberi nilai tambah yang terukur dibanding metode sederhana, tetap transparan, dan tidak memicu tindakan berisiko tanpa pengguna.

### 7.8 🏠 v1.7 Beverly — Smart Home & IoT Intelligence [NEW / CONDITIONAL]

**Tujuan:** membawa HYERA ke lingkungan fisik melalui Home Assistant sebagai abstraction layer. BARDI preferred brand, bukan lock-in; pemilik belum memiliki ekosistem smart device, pembelian bertahap. Kompatibilitas Tuya/Smart Life, Zigbee, Matter, local API atau IR berbeda per SKU; cek sebelum membeli. Native App tidak menjadi hub yang harus selalu menyala.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.7.0 | Home Assistant Container pilot di Ubuntu; private API adapter, resource budget, entity allowlist. | Staging tidak mengganggu n8n; auth/revoke, restart dan backup diuji. |
| v1.7.1 | Registrasi satu smart bulb BARDI yang sudah diverifikasi, ruangan, capability, state/freshness. | On/off aktual dapat diperiksa; offline tidak dianggap off; manual control tetap berjalan. |
| v1.7.2 | Smart lighting, plug berdaya sesuai rating, TV/media via integration yang didukung; IR status tidak pasti. | Perintah tepat entity; jika state tidak dapat diverifikasi tampilkan sent/unknown, bukan sukses pasti. |
| v1.7.3 | Flutter Home Control UI, read state, authorized commands, scenes dan routine yang ditetapkan pengguna. | Chat/App dan physical switch konsisten; policy backend; tidak ada duplicate action atau stale toggle. |
| v1.7.4 | Context-aware routines opt-in, manual override, quiet hours, scheduler ownership. | Tidak ada duplikasi automation n8n/HA; shutdown/disable dapat dilakukan pengguna. |
| v1.7.5 | Safety, reliability dan device permission gate. | Uji outage cloud/LAN, auth invalid, stale entity, device revoke, manual recovery; 0 P0/P1. |

**Anti-scope:** akses bebas kamera/lock/heater atau peralatan berbahaya, exposing HA token ke App, mengganti kontrol manual, membeli banyak perangkat sebelum PoC. Home Assistant maupun BARDI belum diuji pada server ini. PoC satu perangkat boleh lebih awal setelah snapshot Alya, tanpa integrasi production permanen sebelum gate.

### 7.9 🔊 v1.8 Blair — Ambient Voice & Hardware Interaction [NEW / CONDITIONAL]

**Dependensi:** Beatrice voice, Bella authorization, gateway terautentikasi, Beverly untuk integrasi fisik. Bedakan speaker output (pengumuman) dari voice satellite (mic + speaker). Android wake word berbeda dari wake word pada perangkat rumah.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v1.8.0 | Voice satellite/Assist pipeline pilot; TTS ke satu speaker yang didukung. | Pengumuman agenda/reminder dari scheduler tunggal; volume dan privacy mode dapat diatur. |
| v1.8.1 | Push-to-talk dan device identity, room context, limited voice scopes. | Suara tamu tidak otomatis diberi akses personal; aksi sensitif membutuhkan konfirmasi perangkat terautentikasi. |
| v1.8.2 | Multi-room announcements, delivery state, quiet hours, fallback Android/Telegram. | Notifikasi privat tidak dibacakan di ruang publik; tidak ada pengiriman ganda yang tidak diminta. |
| v1.8.3 | PoC Android default assistant (`VoiceInteractionService`), foreground mic service, lock screen, native widget lanjutan melalui Pigeon/MethodChannel bila plugin tidak cukup. | Matriks HP/OS/OEM aktual, izin, screen-off, Doze, reboot, battery, revoke; keputusan go/no-go terpisah untuk masing-masing fitur. |
| v1.8.4 | PoC wake word rumah dan Android terpisah, local STT/TTS bila layak; opt-in mic, hardware mute, fallback tombol. | False accept/reject, latency, power/thermal dan privacy diuji; tidak menjanjikan always-on pada semua perangkat. |
| v1.8.5 | Ambient production gate; prototype hardware custom opsional. | Hasil voice dan action dapat diverifikasi; outage/degraded mode aman; manual control dan rollback teruji. |

**DoD:** minimal satu voice endpoint rumah yang aman dan berguna jika hardware tersedia; fitur system assistant/hotword Android hanya diadopsi bila PoC lulus, bukan kewajiban semua perangkat. Jika gagal, pertahankan push-to-talk, notification action, widget standar dan speaker terjadwal. Jangan meminta pengguna menonaktifkan proteksi Android secara massal untuk memaksa fitur.

### 7.10 Era 1 exit gate — Context-aware co-pilot

- [ ] Preferensi dan memori dapat ditinjau, dikoreksi, dan dihapus.
- [ ] Approval gateway dan action policies diuji terhadap replay, stale action, dan akses tidak sah.
- [ ] Android production dan web/Windows sesuai target Brenda; channel, voice dan knowledge memakai state yang konsisten.
- [ ] Beverly/Blair punya keputusan go/no-go berbasis hardware, privasi dan safety; bila diaktifkan wajib lulus gate masing-masing. Hotword opsional tidak memblokir personal assistant digital.
- [ ] Developer execution dibatasi sandbox atau tetap read-only jika belum layak; tidak ada bypass approval.
- [ ] Sinyal telemetry bersifat opt-in; data freshness dan ketidakpastian forecast ditampilkan.
- [ ] Pemilik proyek menyetujui kesiapan menuju autonomous multi-agent; tidak ada P0/P1 blocker.
