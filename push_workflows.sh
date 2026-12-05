#!/bin/bash
set -e

cd /home/hyera-serv/hyera

# 1. Export ke folder sementara di dalam container
docker exec -u node hyera-n8n rm -rf /tmp/n8n_export
docker exec -u node hyera-n8n n8n export:workflow --all --separate --output=/tmp/n8n_export

# 2. Salin ke folder staging lalu rename berdasarkan field "name" di dalam JSON
rm -rf /tmp/n8n_staging && mkdir -p /tmp/n8n_staging
docker cp hyera-n8n:/tmp/n8n_export/. /tmp/n8n_staging/

rm -f /home/hyera-serv/hyera/workflows/*.json

python3 -c '
import glob, json, os, re, shutil

for path in glob.glob("/tmp/n8n_staging/*.json"):
    with open(path, "r", encoding="utf-8") as f:
        data = json.load(f)
    # Workflow yang diarsip (TEMP, uji, versi lama) tidak dipakai lagi: tidak diekspor.
    if data.get("isArchived"):
        continue
    # Metadata project n8n (nama project memuat email akun) tidak ikut ke repo (F-ALANA-31).
    data.pop("shared", None)
    name = data.get("name", os.path.basename(path))
    slug = re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_") + ".json"
    with open(os.path.join("/home/hyera-serv/hyera/workflows", slug), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, separators=(",", ":"))
'

# 3. Commit & Push otomatis
# Hanya folder workflows/ yang di-stage; file lain di checkout server tidak ikut.
git add -A workflows/
MSG=${1:-"chore(workflows): sync n8n workflows from server"}
git commit -m "$MSG" || echo "Tidak ada perubahan workflow."
# Tarik commit docs dari laptop dulu agar push tidak ditolak (server hanya mengubah workflows/).
git pull --rebase origin main
git push origin main --tags
