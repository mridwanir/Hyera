#!/bin/sh
# check_docs_status.sh — cek status dokumen terhadap Git tag (read-only).
#
# Mencari baris dokumen yang menandai versi yang SUDAH punya tag dengan status
# belum-rilis. Kata kunci:
#   - "menunggu tag", "belum di-tag"      (huruf besar/kecil bebas)
#   - "IN PROGRESS", "PLANNED", "DRAFT"   (huruf besar saja: label status)
# Setiap kata kunci dikaitkan dengan versi terdekat SEBELUM kata itu di baris
# yang sama (mis. "| `v0.3.8` | … | **IN PROGRESS**" → v0.3.8). Khusus
# "menunggu tag <versi>", versi sesudah kata itu yang dipakai. Baris dilaporkan
# hanya bila versi itu sudah punya tag.
#
# Pengecualian:
#   - "DRAFT" hanya dihitung sebagai label status (**DRAFT**, `DRAFT`, atau
#     sel tabel "| DRAFT"), bukan "label `DRAFT`"/"kata `DRAFT`" (label Gmail)
#     atau teks biasa seperti "INBOX dan DRAFT".
#   - Baris yang memuat <!-- check-docs-status: abaikan --> dilewati.
#   - Brief agen (agent-prompt-*.md) dilewati: isinya instruksi, bukan status.
#
# Pemakaian (dari mana saja di dalam repo):
#   sh scripts/check_docs_status.sh              # pindai docs/ dan README.md
#   sh scripts/check_docs_status.sh docs/alana   # pindai path tertentu
#
# Keluaran: <file>:<baris>: [<tag>, …] [<kata kunci>] …potongan teks…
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

cand=$(mktemp 2>/dev/null || echo "/tmp/check_docs_status.c.$$")
out=$(mktemp 2>/dev/null || echo "/tmp/check_docs_status.o.$$")
trap 'rm -f "$cand" "$out"' EXIT HUP INT TERM

# 1. Kandidat: baris .md yang memuat salah satu kata kunci (saring kasar).
# shellcheck disable=SC2086
{
  grep -HrniE --include='*.md' 'menunggu tag|belum di-tag' $paths 2>/dev/null
  grep -HrnE --include='*.md' 'IN PROGRESS|PLANNED|DRAFT' $paths 2>/dev/null
} | grep -v -e 'check-docs-status: abaikan' | grep -vE '(^|/)agent-prompt-[^:]*\.md:' | sort -u > "$cand"

# 2. Kaitkan tiap kata kunci dengan versinya; laporkan bila versi itu ber-tag.
tags=$(git tag | tr '\n' ' ')
awk -v tags="$tags" '
function isver_char(c) { return c ~ /[0-9A-Za-z.-]/ }
# Versi terakhir yang berakhir sebelum posisi pos (0 bila tidak ada).
function last_ver_before(s, pos,    rest, off, found, v, st) {
  rest = s; off = 0; found = ""
  while (match(rest, /(app-design-|app-|gateway-)?v[0-9]+(\.[0-9]+)+/)) {
    st = off + RSTART
    if (st + RLENGTH - 1 >= pos) break
    v = substr(rest, RSTART, RLENGTH)
    # batas kiri: bukan huruf/angka/titik/strip
    if (st == 1 || !isver_char(substr(s, st - 1, 1))) found = v
    off = st + RLENGTH - 1
    rest = substr(s, off + 1)
  }
  return found
}
function check(text, kwre, icase,    rest, off, p, kw, ver, after, hay, rl, pre, post, isstatus) {
  hay = icase ? tolower(text) : text
  rest = hay; off = 0
  while (match(rest, kwre)) {
    p = off + RSTART
    rl = RLENGTH          # simpan: match() berikutnya menimpa RSTART/RLENGTH
    kw = substr(text, p, rl)
    ver = ""
    if (tolower(kw) == "menunggu tag") {
      after = substr(text, p + rl)
      if (match(after, /^[^0-9A-Za-z]{0,3}(app-design-|app-|gateway-)?v[0-9]+(\.[0-9]+)+/)) {
        ver = substr(after, RSTART, RLENGTH); sub(/^[^0-9A-Za-z]+/, "", ver)
      }
    }
    if (kw == "DRAFT") {
      pre = substr(text, 1, p - 1)
      post = substr(text, p + 5, 2)
      isstatus = (pre ~ /\*\*$/ && post ~ /^\*\*/) || (pre ~ /`$/ && post ~ /^`/) || (pre ~ /\|[ ]*$/)
      if (!isstatus || pre ~ /(label|kata)[ ]*`$/) { off = p + rl - 1; rest = substr(hay, off + 1); continue }
    }
    if (ver == "") ver = last_ver_before(text, p)
    if (ver != "" && (ver in T)) { hit[ver] = 1; hitkw = (hitkw == "" ? kw : hitkw) }
    off = p + rl - 1
    rest = substr(hay, off + 1)
  }
}
BEGIN { n = split(tags, a, " "); for (i = 1; i <= n; i++) T[a[i]] = 1 }
{
  # format grep: file:line:text
  f = $0; i1 = index(f, ":"); file = substr(f, 1, i1 - 1); f = substr(f, i1 + 1)
  i2 = index(f, ":"); line = substr(f, 1, i2 - 1); text = substr(f, i2 + 1)
  sub(/\r$/, "", text)
  delete hit; hitkw = ""
  check(text, "menunggu tag|belum di-tag", 1)
  check(text, "IN PROGRESS|PLANNED|DRAFT", 0)
  list = ""
  for (v in hit) list = (list == "" ? v : list ", " v)
  if (list != "") {
    q = index(text, hitkw); s0 = q > 60 ? q - 60 : 1
    printf "%s:%s: [%s] [%s] …%s…\n", file, line, list, hitkw, substr(text, s0, 130)
  }
}' "$cand" | sort -t: -k1,1 -k2,2n > "$out"

if [ ! -s "$out" ]; then
  echo "check_docs_status: tidak ada dokumen yang menyebut versi ber-tag sebagai belum rilis."
  exit 0
fi
cat "$out"
echo "check_docs_status: $(wc -l < "$out" | tr -d ' ') baris perlu ditinjau (versi sudah punya tag)."
exit 1
