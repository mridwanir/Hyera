#!/bin/sh
# check_docs_status.sh — cek status dokumen terhadap Git tag (read-only).
#
# Untuk setiap tag yang ada (`git tag`), cari baris dokumen yang menyebut versi
# itu bersama teks status belum-rilis: "menunggu tag", "belum di-tag" (huruf
# besar/kecil bebas), atau label "DRAFT" (huruf besar saja, agar "Email Draft"
# dan "draft PA" n8n tidak ikut). Bila baris memuat "menunggu tag <versi>",
# baris itu hanya dihitung untuk <versi> tersebut.
#
# Hasilnya daftar kandidat dokumen yang statusnya tertinggal. Baris riwayat yang
# memang benar (mis. kronologi di CHANGELOG atau rancangan lama) bisa ikut
# muncul; nilai sendiri sebelum mengubah apa pun.
#
# Pemakaian (dari mana saja di dalam repo):
#   sh scripts/check_docs_status.sh              # pindai docs/ dan README.md
#   sh scripts/check_docs_status.sh docs/alana   # pindai path tertentu
#
# Keluaran: <file>:<baris>: [<tag>] [<kata kunci>] …potongan teks…
# Exit code: 0 bila tidak ada temuan, 1 bila ada, 2 bila bukan repo git.
# Skrip ini tidak mengubah file, index, atau ref apa pun (hanya berkas sementara
# di direktori temp yang dihapus saat selesai).

set -u

if ! root=$(git rev-parse --show-toplevel 2>/dev/null); then
  echo "check_docs_status: bukan repository git" >&2
  exit 2
fi
cd "$root" || exit 2

if [ "$#" -gt 0 ]; then
  paths="$*"
else
  paths="docs README.md"
fi

ikw='menunggu tag|belum di-tag'   # tanpa beda huruf besar/kecil
ckw='DRAFT'                       # huruf besar saja

cand=$(mktemp 2>/dev/null || echo "/tmp/check_docs_status.c.$$")
out=$(mktemp 2>/dev/null || echo "/tmp/check_docs_status.o.$$")
trap 'rm -f "$cand" "$out"' EXIT HUP INT TERM

# 1. Kandidat: semua baris .md yang memuat salah satu kata kunci.
# shellcheck disable=SC2086
{
  grep -rniE --include='*.md' "$ikw" $paths 2>/dev/null
  grep -rnE --include='*.md' "$ckw" $paths 2>/dev/null
} | sort -u > "$cand"
: > "$out"

# 2. Per tag: kandidat yang menyebut versi itu sebagai token utuh.
for tag in $(git tag); do
  esc=$(printf '%s' "$tag" | sed 's/\./\\./g')
  # Batas kiri: bukan huruf/angka/titik/strip, agar v0.1.0 tidak cocok dengan
  # app-v0.1.0 atau gateway-v0.1.0. Batas kanan: bukan angka.
  tagre="(^|[^0-9A-Za-z.-])${esc}([^0-9]|\$)"
  grep -E "$tagre" "$cand" | while IFS= read -r hit; do
    loc=$(printf '%s' "$hit" | cut -d: -f1-2)
    text=$(printf '%s' "$hit" | cut -d: -f3-)
    # "menunggu tag <versi>" menunjuk versi tertentu: lewati bila bukan tag ini.
    named=$(printf '%s' "$text" | grep -oiE 'menunggu tag[^0-9A-Za-z]{0,3}[A-Za-z-]*v[0-9][0-9.]*[0-9]' |
      sed -E 's/^menunggu tag[^0-9A-Za-z]{0,3}//I')
    if [ -n "$named" ] && ! printf '%s\n' "$named" | grep -qxF "$tag"; then
      if ! printf '%s' "$text" | grep -qiE 'belum di-tag' && ! printf '%s' "$text" | grep -qE "$ckw"; then
        continue
      fi
    fi
    kw=$( { printf '%s' "$text" | grep -oiE "$ikw"; printf '%s' "$text" | grep -oE "$ckw"; } | head -n 1)
    snip=$(printf '%s' "$text" | grep -oiE ".{0,60}(${ikw}|${ckw}).{0,60}" | head -n 1)
    printf '%s\t%s\t%s\t%s\n' "$loc" "$tag" "$kw" "$snip" >> "$out"
  done
done

if [ ! -s "$out" ]; then
  echo "check_docs_status: tidak ada dokumen yang menyebut versi ber-tag sebagai belum rilis."
  exit 0
fi

# 3. Satu baris keluaran per lokasi; tag yang disebut di baris itu digabung.
sort -t"$(printf '\t')" -k1,1 "$out" | awk -F'\t' '
  $1 != loc { if (loc != "") print loc ": [" tags "] [" kw "] …" snip "…"; loc = $1; tags = $2; kw = $3; snip = $4; n++; next }
  { tags = tags ", " $2 }
  END { if (loc != "") print loc ": [" tags "] [" kw "] …" snip "…" }
' | sort -t: -k1,1 -k2,2n > "$cand"
cat "$cand"
echo "check_docs_status: $(wc -l < "$cand" | tr -d ' ') baris perlu ditinjau (versi sudah punya tag)."
exit 1
