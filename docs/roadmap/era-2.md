# 👑 HYERA Roadmap — Era 2 — Namespace C (v2.0–v2.5)

> Bagian dari [versioning.md](../versioning.md) (master roadmap HYERA). Dipindah apa adanya pada 8 Desember 2026; nomor bagian tetap sama. Status rilis terkini ada di [status.md](../status.md).

## 8. Era 2 — Namespace C

**Supervised Autonomous Chief of Staff** — target: HYERA mengelola tujuan kompleks melalui specialist agents, mempertahankan job state, memeriksa hasil, dan meminta persetujuan hanya ketika diperlukan. Istilah *Chief of Staff* menggambarkan pengelolaan kehidupan dan proyek pengguna, bukan pengelolaan suatu instansi.

Arsitektur supervisor–specialist sudah ada sejak Alya; Catrine tidak memperkenalkannya kembali. Era ini meningkatkan kualitas orkestrasi, lifecycle pekerjaan, dan tingkat autonomi yang dapat dipertanggungjawabkan. Specialty agents dapat tetap berupa n8n sub-workflow jika memenuhi kebutuhan. Bila Angela go, gunakan kemampuan delegasi dan job runtime Hermes setelah memenuhi contract, evidence, cost dan recovery gate Catrine. Jangan membangun parallel executor hanya untuk menduplikasi kemampuan yang sudah terbukti.

### 8.1 🧩 v2.0 Catrine — Advanced Autonomous Orchestration

**Dependensi:** durable developer jobs, approval gateway, observability, memory governance.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.0.0 — Planner / Executor / Reviewer | Supervisor menyusun plan terstruktur (goal, steps, dependencies, tools, risk, expected output); executor dan reviewer memiliki batas peran. | Plan dapat diperiksa; action di luar scope tidak dijalankan; hasil reviewer mengacu pada bukti, bukan penilaian kosong. |
| v2.0.1 — Shared Agent State | Job ID, step ID, dependency graph, checkpoints, artifact refs, scoped memory; data contract antar-agent. | Beberapa agent dapat bekerja pada satu job tanpa salah konteks; state yang sudah selesai tidak dikerjakan ulang. |
| v2.0.2 — Parallel & Durable Execution | Queue, concurrency cap, per-step timeout, bounded retry, cancel, resume, resource budget, dead-letter handling. | Simulasi restart/timeout/retry tidak menggandakan tindakan eksternal; job gagal dapat dihentikan atau dipulihkan. |
| v2.0.3 — Result Validation & Synthesis | Schema validation, deterministic verification, source provenance, conflict handling, independent review untuk high-impact output. | Hasil tidak valid ditolak/ditandai; final answer membedakan completed, partial, blocked dan failed. |
| v2.0.4 — Runtime Integration & Evaluation | Evaluasi n8n-only vs Hermes (hasil Angela) vs custom runtime/Agents SDK untuk job tertentu; MCP adapter dengan izin terbatas; tracing lintas runtime. | Pilihan teknologi didasarkan pada benchmark, maintainability dan biaya; tidak perlu migrasi jika n8n memenuhi SLO. |

**Job lifecycle usulan:**

```mermaid
stateDiagram-v2
    [*] --> Planned
    Planned --> Running: authorized
    Running --> WaitingApproval: risky action
    WaitingApproval --> Running: approved
    WaitingApproval --> Cancelled: rejected or expired
    Running --> Reviewing: steps completed
    Reviewing --> Completed: evidence validated
    Reviewing --> Running: bounded correction
    Reviewing --> Failed: validation exhausted
    Running --> Blocked: missing dependency
    Blocked --> Running: dependency resolved
    Running --> Failed: retry budget exhausted
    Running --> Cancelled: user cancels
    Blocked --> Cancelled: user cancels
    Completed --> [*]
    Failed --> [*]
    Cancelled --> [*]
```

**DoD:** pekerjaan kompleks memiliki state yang dapat dilanjutkan, batas biaya dan iterasi, audit, approval dan verifikasi. Pengguna dapat mengetahui apa yang sedang dikerjakan serta menghentikannya. Completed berarti hasil terverifikasi, bukan sekadar model berhenti.

### 8.2 💼 v2.1 Celine — Personal Wealth & Financial Specialist

**Dependensi:** Amara, Bernadette (jika predictive data cukup), Catrine. Amara membangun data dan perhitungan; Celine menggunakan fondasi tersebut untuk investigasi dan analisis multi-step. Tidak ada autonomous money movement.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.1.0 — Financial Specialist Agent | Delegasi analisis cashflow, budget, net worth, return dan goal kepada specialist; baca tool deterministik yang sama dengan Amara. | Agent tidak menghitung ulang angka dengan LLM; fakta dan asumsi dapat ditelusuri; hasil konsisten dengan laporan rutin. |
| v2.1.1 — Financial Investigation | Menelusuri anomali pengeluaran, biaya berulang, perbedaan saldo dan gap transaksi; candidate explanations, bukan tuduhan. | Setiap temuan memiliki sumber; pengguna dapat menolak atau memperbaiki matching; tidak ada perubahan ledger tanpa izin. |
| v2.1.2 — Personalized Wealth Research | Ringkasan aset, biaya produk, risiko, diversifikasi dan informasi pasar dari sumber yang diizinkan; bedakan edukasi dengan rekomendasi personal. | Harga/berita mencantumkan timestamp; risiko, ketidakpastian, keterbatasan data dinyatakan; tidak ada buy/sell otomatis. |
| v2.1.3 — Financial Plan Review | Analisis beberapa horizon, kebutuhan dana, skenario cash buffer, target tabungan, trade-off; hasil dapat diteruskan ke Diandra. | Skenario dapat direproduksi dengan asumsi yang sama; pengguna menentukan prioritas dan keputusan akhir. |

**DoD:** HYERA dapat membantu memahami penyebab perubahan keuangan dan opsi perencanaan tanpa mengarang data, memberi kepastian return, atau mengambil alih keputusan finansial.

### 8.3 🔎 v2.2 Clara — Research & Information Intelligence

**Dependensi:** Alana, knowledge memory Bianca, controlled tools Catrine. Web research adalah perluasan yang dapat diujicoba lebih awal bila memang dibutuhkan; keluarga Clara mematangkan research workflow. Bila Angela go, reuse web/browser research Hermes dengan provenance dan untrusted-content policy; Clara berfokus pada kualitas bukti, bukan membuat browser engine baru.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.2.0 — Source-Aware Research Agent | Search/browse sumber publik yang diizinkan, query planning, cross-check, timestamp, sitasi; filter konten tidak terpercaya. | Klaim faktual memiliki rujukan; sumber yang tidak tersedia dilaporkan; prompt injection dari halaman tidak dijalankan. |
| v2.2.1 — Personal Information Briefing | Topik yang dipilih pengguna, market/macro watch, project technology updates, kurasi berdasarkan relevansi; subscription opt-in. | Informasi lama tidak disebut terbaru; sumber berita dibedakan dari interpretasi; frequency dan unsubscribe tersedia. |
| v2.2.2 — Comparative Research | Membandingkan pilihan tools, kursus, produk, atau pendekatan project; kriteria eksplisit, tabel bukti dan ketidakpastian. | Kesimpulan sesuai kriteria pengguna dan rujukan; konflik sumber ditandai; tidak mengklaim telah menguji produk jika belum. |
| v2.2.3 — Durable Research Projects | Multi-step research, evidence store, incremental synthesis, artifact generation, review dan handoff ke personal projects. | Pekerjaan dapat di-resume; referensi tetap tersedia; hasil akhir menunjukkan coverage dan gap penelitian. |

**DoD:** HYERA menghasilkan riset personal yang dapat diperiksa, bukan sekadar ringkasan hasil model tanpa sumber. Pengguna dapat mengendalikan topik dan frekuensi pemantauan.

### 8.4 📋 v2.3 Chloe — Personal Secretary & Task Delegation

**Dependensi:** Astrid, Bianca, Bella, Catrine. Fokus pada koordinasi komitmen pengguna dan pekerjaan yang dapat didelegasikan secara aman kepada agent, bukan pengawasan staf.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.3.0 — Meeting & Conversation Intelligence | Dari rekaman/dokumen yang diperoleh dengan izin: transkripsi, ringkasan, keputusan, kandidat action item, due date dan source refs. | Action item dapat ditelusuri ke sumber; pembicara/tanggal yang tidak jelas tidak ditebak; consent dan retensi berlaku. |
| v2.3.1 — Commitment Follow-Up | Hubungkan komitmen ke project/task/calendar, deteksi overdue, reminder berbasis status, draft follow-up. | Tidak mengirim ulang bila komitmen selesai/dibatalkan; follow-up eksternal memerlukan izin. |
| v2.3.2 — Delegated Personal Jobs | Pengguna memberi tujuan; Chloe membuat job spec, memilih agent/tool, mengatur dependensi dan batas waktu; review sebelum action berisiko. | Delegasi sesuai scope; job status dapat diperiksa; agent tidak memperluas kewenangan sendiri. |
| v2.3.3 — Personal Administration | Draft email, pengelolaan dokumen rutin, checklist persiapan acara, appointment planning dan koordinasi proyek personal. | Pengiriman/pemesanan/pengubahan eksternal mengikuti approval; tidak ada asumsi bahwa draft telah dikirim. |

**DoD:** HYERA dapat mengikuti komitmen dari percakapan hingga eksekusi dan bukti hasil, tanpa mengubah status atau berkomunikasi dengan pihak lain di luar kewenangan pengguna.

### 8.5 🛡️ v2.4 Charlotte — Advanced Agent Evaluation & Governance [NEW]

Jika hybrid aktif, cakup tracing lintas n8n–Hermes, policy enforcement di gateway, provenance skills, budget per job dan evaluasi kegagalan antar-runtime. Governance minimum tetap wajib sejak Alya/Angela.

**Dependensi:** observability Aurel, approval Bella, job lifecycle Catrine, specialist agents. Governance dasar sudah berlaku sejak Alya, bukan baru dimulai di Charlotte.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.4.0 — Evaluation Harness | Dataset intent, tool routing, numeric fidelity, citation, memory retrieval, job completion, refusal/approval; fixture versioned dan repeatable. | Evaluasi dapat dijalankan terhadap kandidat model/prompt/runtime dengan hasil terbandingkan; tidak menggunakan data sensitif tanpa izin. |
| v2.4.1 — Policy Engine Maturity | Central policy evaluation, per-agent tool scope, job budget, deny precedence, policy version; cross-agent identity. | Delegasi tidak memperbesar privilege; deny tetap berlaku saat tool dipanggil dari sub-agent. |
| v2.4.2 — Adversarial & Failure Testing | Uji prompt injection dokumen/web, malicious tool output, replay, privilege escalation, resource exhaustion, stale approval dan database failure. | Tidak ada critical bypass pada skenario wajib; hasil, remediasi, dan residual risk terdokumentasi. |
| v2.4.3 — Agent Release Management | Canary/parallel evaluation untuk perubahan prompt/model; champion-challenger, model rollback, drift monitor dan release gate per specialist. | Kandidat yang regresi tidak dipromosikan; versi sebelumnya dapat dipulihkan; penggunaan data terkontrol. |

**DoD:** peningkatan kemampuan agent dapat dinilai secara konsisten, bukan semata berdasarkan demo. Policy, evaluasi, dan audit diterapkan lintas agent.

### 8.6 🔒 v2.5 Cassandra — Private AI & Local Inference

Jika Angela go, evaluasi provider lokal yang kompatibel dengan Hermes dan n8n, serta uji egress semua tool/backends. Agent runtime self-hosted bukan bukti inferensi atau tool processing sepenuhnya lokal.

**Status:** CONDITIONAL. **Dependensi:** workload dan privacy assessment, hardware feasibility, evaluation Charlotte. Privasi dasar tidak menunggu versi ini. Cassandra tidak menjanjikan 100% offline untuk workflow yang bergantung pada layanan cloud.

| Sub-versi | Micro-goals | Acceptance criteria |
| :--- | :--- | :--- |
| v2.5.0 — Local Inference Pilot | Benchmark local model untuk summarization, classification, private document tasks, tool use; ukur RAM/VRAM, latensi, kualitas dan biaya. | Pilihan model berbasis hasil workload nyata; model yang tidak memenuhi kualitas tetap opsional/nonproduction. |
| v2.5.1 — Data Classification & Inference Routing | Public/private/restricted data labels, redaction, local-only routing bila dipilih, fail-closed bila local tidak tersedia. | Restricted payload tidak keluar ke cloud ketika policy local-only; fallback tidak mengirim data secara diam-diam. |
| v2.5.2 — Private Knowledge Processing | Local embeddings/index, restricted file store, retention, encryption dan access controls; batasi egress. | Dokumen restricted diproses sesuai policy; akses/index dapat dicabut; audit network membuktikan pembatasan yang dinyatakan. |
| v2.5.3 — Hybrid Runtime Optimization | Model routing sesuai sensitivity, task, latency, budget; optional acceleration; quality and resilience tests. | Penggantian model tidak merusak kontrak action; kebijakan privasi lebih utama dari biaya atau latensi. |

**DoD:** tersedia mode pemrosesan yang sesuai kebutuhan privasi dan kapasitas pengguna, atau keputusan ADR yang menjelaskan mengapa local inference belum layak. Istilah *air-gapped* hanya digunakan untuk deployment yang benar-benar terisolasi dari jaringan; bukan sinonim self-hosted.

### 8.7 Era 2 exit gate — Supervised autonomy

- [ ] Multi-step jobs punya plan, checkpoint, budget, cancellation, dan recovery.
- [ ] Specialist outputs dapat diverifikasi; tidak ada angka atau status action fiktif.
- [ ] Policy enforcement berlaku terhadap semua jalur eksekusi dan delegasi.
- [ ] Agent evaluation dan adversarial testing repeatable; tidak ada P0/P1 blocker.
- [ ] Pengguna dapat memeriksa dan menghentikan pekerjaan, serta menarik izin.
- [ ] Data handling untuk setiap provider/runtime sesuai kebijakan; local mode tidak dipaksakan bila tidak layak.
