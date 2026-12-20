# ADR-LLM-001 — Tiga Konteks Pemakaian Model AI

| Atribut | Keterangan |
| :--- | :--- |
| **Status** | **`Accepted`** untuk konteks 1 dan 2 (keputusan owner D2 + tambahan G.1, 12 Desember 2026). Konteks 3 **`Proposed`**: pemakaian langganan untuk delegasi baru berlaku setelah pilot Brianna `v1.3.1` dan persetujuan owner. Ditulis supervisor 13 Desember 2026. |
| **Acuan** | `HYERA-COLLAB-011` §F D2, §G.1; `HYERA-COLLAB-013` §4; [ADR-ROADMAP-001](ADR-ROADMAP-001-percepatan-dan-capability-mapping.md); [operating-model.md §7](operating-model.md); [keamanan.md §11.2](keamanan.md) |

---

## Konteks

HYERA memakai model AI di tiga situasi yang berbeda risiko, cara bayar, dan aturannya. Tanpa pemisahan, mudah terjadi salah kaprah seperti memakai langganan pribadi untuk otomasi tanpa dasar, atau memakai API key produksi untuk harness uji. Insiden 9 Des 2026 (±2.400 panggilan model dari satu harness uji `v0.3.9` pada key produksi, dibanding 144–342 panggilan sehari biasanya) menunjukkan perlunya aturan tertulis.

## Keputusan

Tiga konteks, masing-masing dengan aturan sendiri:

| Aspek | 1. Inferensi core HYERA | 2. Coding interaktif | 3. Delegasi CLI (masa depan) |
| :--- | :--- | :--- | :--- |
| **Contoh** | Agent PA n8n, sapaan pesan proaktif, OCR, embedding, harness uji n8n | Owner menjalankan Claude Code/Codex di laptop sambil mengawasi; supervisor dan agen worktree; penyusunan brief | HYERA memulai job coding di worker tanpa owner menunggu di depan layar |
| **Siapa memulai** | Sistem (jadwal, pesan masuk) | Owner | HYERA, atas job spec yang disetujui owner |
| **Autentikasi** | **API key** provider | Langganan owner (ChatGPT Business, Claude Pro) | Kandidat utama: Claude Code dengan langganan Pro owner lewat `claude setup-token`, mode **non-`--bare`**. Cadangan: Codex CLI (bersyarat). API key bila langganan tidak memenuhi. |
| **Pemisahan key/proyek** | Proyek provider + key terpisah: **produksi**, **uji agen**, **PoC Angela**; masing-masing dengan batas biaya bulanan | Tidak berlaku | Diputuskan saat pilot |
| **Pengendalian biaya** | Batas bulanan per proyek; harness wajib: satu kasus per jalan Agent, batas jumlah jalan, perkiraan panggilan model sebelum mulai, berhenti saat "Max iterations" | Kuota langganan; putaran eksplorasi boleh model lebih murah, putaran penentu lulus memakai model produksi | Batas per job (`--max-budget-usd` atau setara), batas iterasi, satu job aktif, timeout. Budget/alert provider belum tentu hard limit, jadi penghentian ditegakkan worker. |
| **Data** | Data owner nyata; minimisasi, redaksi secret; dokumen = data tidak tepercaya | Repo owner; tanpa secret, `.env`, keystore | Repo allowlist; tanpa kredensial pribadi, keystore, atau kredensial push |
| **Isolasi** | Server, jaringan Docker privat | Worktree per agen; owner mengawasi | Akun Windows terpisah (G1), folder kerja allowlist, setelan yang menolak hook/MCP proyek, sandbox CLI sebagai lapis kedua |
| **Persetujuan** | Action policy R0–R4 di PA | Owner per langkah (push/merge/tag selalu izin owner) | Dua tingkat: scope/job spec (terikat hash), lalu commit/push setelah review |
| **Jejak** | Riwayat eksekusi n8n (tanpa header/secret), `hyera_action_log` | Git, laporan agen diverifikasi supervisor | Log job, diff, log test, `total_cost_usd`, laporan bukti |

### Aturan yang berlaku sekarang

1. Konteks 1 hanya memakai API key. Langganan tidak dipakai untuk otomasi atau harness n8n.
2. Setiap brief yang menjalankan harness model wajib memuat aturan biaya G.1 (satu kasus per jalan Agent, batas jalan, perkiraan panggilan, berhenti di "Max iterations").
3. Konteks 2 berjalan seperti sekarang. Tidak ada login langganan ke runtime otomasi.
4. Konteks 3 **belum aktif**. Kajian dokumen resmi (Track B) sudah dikerjakan 12 Des 2026 (`HYERA-COLLAB-013` §4); izin pemakaian diminta ke owner saat pilot. Tidak boleh menggabungkan seat atau menghindari batas pemakaian.

### Temuan kajian dokumen (12 Des 2026)

- `claude -p` mendukung output JSON, aturan tool, mode izin non-interaktif, batas anggaran, `total_cost_usd`, dan exit code. `claude setup-token` menyediakan token jangka panjang untuk skrip dengan langganan Pro, dalam batas "pemakaian individual biasa".
- Mode `--bare` **tidak** memakai login langganan (wajib API key) dan direncanakan menjadi default `-p`; delegasi via langganan harus eksplisit memakai mode non-bare dan perubahan default dipantau.
- Mode non-bare menjalankan hook dan server MCP dari folder proyek **tanpa dialog kepercayaan**. Mitigasi wajib: repo allowlist milik owner, setelan worker yang menolak hook/MCP proyek, akun Windows terpisah. Diverifikasi di pilot.
- Codex CLI bisa memakai login ChatGPT, tetapi dokumentasinya merekomendasikan API key untuk otomasi, dan admin workspace Business bisa membatasi pemakaian lokal.

## Alternatif yang dipertimbangkan

| Alternatif | Alasan ditolak |
| :--- | :--- |
| Satu API key untuk semua | Insiden 9 Des 2026: uji agen menghabiskan kuota yang sama dengan produksi. |
| Langganan untuk otomasi n8n | Belum diverifikasi kelayakan dan izinnya; biaya API terkendali lebih mudah diaudit. |
| Login langganan ke runtime otomasi sekarang | Login berhasil tidak membuktikan izin (K2); ditunda ke pilot. |

## Konsekuensi

- **Owner:** tiga API key terpisah (produksi, uji agen, PoC Angela; label key yang sudah dibuat tetap "PoC Athena", ADR-ROADMAP-004) **sudah disiapkan 13 Des 2026**. Pemasangan:
  - key **produksi** = key yang sudah ada di kredensial n8n `OpenAI account` (dipakai 11 workflow) dan `OPENAI_API_KEY` di `.env` server; tidak diganti (keputusan owner 13 Des 2026), cukup dipastikan berada di proyek produksi dengan batas biaya bulanan;
  - key **uji agen** terpasang 13 Des 2026 sebagai kredensial n8n terpisah `OpenAI - uji agen` (`BWHvFrYRnpuY3ctu`); setiap workflow `TEMP` yang memanggil model **wajib** memakai kredensial ini, bukan `OpenAI account`;
  - key **PoC Angela** tidak dipasang di n8n; dipakai di lingkungan PoC Hermes saat Track A dimulai.
  Nilai key tidak pernah ditulis di repo, dokumen, atau chat.
- **Supervisor:** menyalin aturan G.1 ke setiap brief harness; memeriksa pemakaian API setelah putaran uji besar.
- **Revisi:** ADR ini diperbarui setelah pilot Brianna `v1.3.1` (status konteks 3) dan setelah Angela go/no-go (bila Hermes membutuhkan aturan sendiri).
