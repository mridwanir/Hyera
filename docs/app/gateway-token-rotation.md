# 🔑 Rotasi Token Gateway → n8n — Langkah Owner

| Atribut | Keterangan |
| :--- | :--- |
| Tujuan | Mengganti `GATEWAY_N8N_TOKEN` yang pernah tersimpan di riwayat eksekusi `Hyera App Intake` (`F-ALANA-59`), lalu menutup temuan itu |
| Siapa | Owner lewat SSH ke server (`/home/hyera-serv/hyera`) dan editor n8n |
| Waktu | ±10 menit. Chat App tidak bisa dipakai selama langkah 2–4 (pesan yang terkirim saat itu gagal `core_unavailable` dan bisa dikirim ulang). **Telegram tidak terpengaruh.** |
| Rujukan | [gateway-v0.2-deploy.md](gateway-v0.2-deploy.md) §4, [chat-app-server-runbook.md](chat-app-server-runbook.md) §5, [findings.md](../findings.md) `F-ALANA-59` |

Tidak ada secret di dokumen ini. Token baru dibuat langsung di server dan **tidak pernah dikirim ke chat** (termasuk ke Claude atau ChatGPT).

## Yang dirotasi dan yang tidak

| Rahasia | Dipakai di | Rotasi? | Alasan |
| :--- | :--- | :---: | :--- |
| `GATEWAY_N8N_TOKEN` | `.env` server (gateway) dan kredensial Header Auth n8n di node *App Intake Webhook* | **Ya** | Nilainya utuh di header `Authorization` eksekusi lama |
| `GATEWAY_N8N_HMAC_SECRET` | `.env` server, diteruskan ke gateway dan ke n8n (`HYERA_APP_HMAC_SECRET`) | Tidak | Yang tersimpan hanya tanda tangan per permintaan, berlaku 60 detik; secret-nya tidak pernah dikirim. Merotasinya butuh restart n8n. |
| Token sesi App (`hyr_…`) | HP | Tidak | Tidak lewat n8n |

Kredensial Header Auth ini hanya dipakai workflow `Hyera App Intake` (dicek di export `workflows/`).

## 1. Cadangkan `.env`

```bash
cd /home/hyera-serv/hyera
cp .env .env.bak-rotasi && chmod 600 .env.bak-rotasi
```

## 2. Buat token baru langsung di `.env`

```bash
NEW=$(openssl rand -hex 32)
sed -i "s/^GATEWAY_N8N_TOKEN=.*/GATEWAY_N8N_TOKEN=$NEW/" .env
unset NEW
grep -c '^GATEWAY_N8N_TOKEN=' .env      # harus 1
```

## 3. Ganti nilai kredensial di n8n

1. Tampilkan token baru **hanya di layar sendiri**: `grep '^GATEWAY_N8N_TOKEN=' .env`
2. Editor n8n → buka workflow **Hyera App Intake** → node **App Intake Webhook** → di kolom kredensial klik ikon pensil (di export bernama `Header Auth account`).
3. Pastikan *Name* = `Authorization`. Ganti *Value* menjadi `Bearer ` (dengan **satu spasi**) diikuti token baru. **Save** kredensial.
4. Workflow **tidak perlu** di-publish ulang: kredensial dibaca saat eksekusi.
5. Bersihkan layar terminal: `clear`.

## 4. Muat ulang gateway dengan token baru

```bash
docker compose up -d hyera-gateway               # container dibuat ulang dengan .env baru
docker compose ps hyera-gateway                  # healthy
docker logs --tail 20 hyera-gateway              # tidak ada chat_config_incomplete
```

## 5. Uji

1. Dari App di HP: kirim pesan singkat (mis. "tes"). HYERA harus menjawab.
2. Di server:

   ```bash
   docker logs --since 10m hyera-gateway 2>&1 | grep -E 'dispatch_(failed|noack_stop)'   # harus kosong
   ```

3. Kirim satu pesan di Telegram. Hyera harus menjawab normal.

## 6. Hapus cadangan

Cadangan berisi token lama. Hapus setelah langkah 5 lulus:

```bash
shred -u .env.bak-rotasi 2>/dev/null || rm -f .env.bak-rotasi
```

## Bila App gagal menjawab

| Gejala | Penyebab paling mungkin | Perbaikan |
| :--- | :--- | :--- |
| Pesan App gagal "tidak tersedia", log `dispatch_failed` | Nilai kredensial n8n tidak cocok: lupa `Bearer `, spasi ganda, atau token terpotong saat disalin | Ulangi langkah 3 |
| `chat_config_incomplete` di log gateway | Baris token di `.env` rusak/kosong | Periksa `grep -c '^GATEWAY_N8N_TOKEN=' .env`; bila perlu ulangi langkah 2 lalu 3–4 |
| Masih gagal | — | Kembalikan cadangan: `cp .env.bak-rotasi .env`, isi kredensial n8n dengan token lama (`grep` dari `.env`), `docker compose up -d hyera-gateway`; lalu laporkan ke supervisor |

## 7. Lapor

Kabari supervisor cukup dengan "rotasi token gateway selesai, App dan Telegram menjawab" (tanpa nilai apa pun). Supervisor lalu menutup `F-ALANA-59` di [findings.md](../findings.md) dan memeriksa eksekusi App Intake terbaru lewat MCP (status sukses, tanpa data eksekusi tersimpan).

Opsional: eksekusi `Hyera App Intake` sebelum 12 Des 2026 masih menyimpan header lama. Setelah rotasi isinya tidak berguna lagi, tetapi boleh dihapus lewat n8n → *Executions* (filter workflow `Hyera App Intake`).
