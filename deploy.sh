#!/usr/bin/env bash
# deploy.sh — postavi GAMA HIFZ na Linux server (Ubuntu/Debian) i provjeri da radi.
#
# Upotreba:
#   sudo bash deploy.sh                 # instalira u /opt/gama-hifz i diže servis
#   sudo PREFIX=/srv/hifz bash deploy.sh
#
# Skripta je idempotentna: može se puštati više puta (update = ponovo pokreni).
set -euo pipefail

PREFIX="${PREFIX:-/opt/gama-hifz}"
PORT="${HIFZ_PORT:-8085}"
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SVC_USER="${SVC_USER:-$(id -un)}"

say(){ printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn(){ printf '\033[1;33m[!] %s\033[0m\n' "$*"; }

say "1/6 provjera okruženja"
command -v python3 >/dev/null || { echo "nema python3"; exit 1; }
PYV=$(python3 -c 'import sys;print("%d.%d"%sys.version_info[:2])')
echo "   python: $PYV · izvor: $SRC · cilj: $PREFIX · port: $PORT · korisnik: $SVC_USER"

say "2/6 kopiranje fajlova"
mkdir -p "$PREFIX"
for f in app.py requirements.txt hifz.service README.md LICENSE; do
  [ -f "$SRC/$f" ] && cp -f "$SRC/$f" "$PREFIX/"
done
mkdir -p "$PREFIX/data" "$PREFIX/tools" "$PREFIX/tests"
cp -a "$SRC/tools/." "$PREFIX/tools/" 2>/dev/null || true
cp -a "$SRC/tests/." "$PREFIX/tests/" 2>/dev/null || true
echo "   kopirano: $(ls -1 "$PREFIX" | tr '\n' ' ')"

say "3/6 baza (hifz.db)"
if [ ! -s "$PREFIX/hifz.db" ]; then
  if [ -f "$PREFIX/tools/build_db.py" ]; then
    echo "   nema baze — gradim (može potrajati)"
    ( cd "$PREFIX" && python3 tools/build_db.py ) || warn "build_db nije prošao; aplikacija će raditi bez teksta"
  else
    warn "nema tools/build_db.py — preskačem gradnju baze"
  fi
else
  echo "   baza postoji: $(du -h "$PREFIX/hifz.db" | cut -f1)"
fi

say "4/6 Python zavisnosti"
if [ -f "$PREFIX/requirements.txt" ]; then
  python3 -m pip install --quiet --disable-pip-version-check -r "$PREFIX/requirements.txt" 2>/dev/null \
    && echo "   zavisnosti instalirane" \
    || warn "pip install nije prošao (aplikacija radi i bez ASR/TTS zavisnosti)"
fi

say "5/6 systemd servis"
sed -e "s#WorkingDirectory=.*#WorkingDirectory=$PREFIX#" \
    -e "s#ExecStart=.*#ExecStart=/usr/bin/python3 $PREFIX/app.py#" \
    -e "s#^User=.*#User=$SVC_USER#" \
    "$SRC/hifz.service" > /etc/systemd/system/gama-hifz.service
systemctl daemon-reload
systemctl enable -q gama-hifz.service
systemctl restart gama-hifz.service
sleep 3

say "6/6 provjera"
if curl -fsS -m 8 "http://127.0.0.1:$PORT/" -o /dev/null; then
  echo "   HTML: 200 OK"
else
  echo "   HTML nije odgovorio — zadnjih 15 linija loga:"; journalctl -u gama-hifz -n 15 --no-pager || true; exit 1
fi
if curl -fsS -m 8 "http://127.0.0.1:$PORT/api/sure" -o /tmp/hifz_sure.json; then
  echo "   API:  $(python3 -c 'import json;print(len(json.load(open("/tmp/hifz_sure.json")).get("sure",[])),"sura")' 2>/dev/null || echo ok)"
else
  warn "API /api/sure nije odgovorio (baza možda nije izgrađena)"
fi
if curl -fsS -m 8 "http://127.0.0.1:$PORT/api/search?q=milost" -o /tmp/hifz_search.json; then
  echo "   search: $(python3 -c 'import json;print(json.load(open("/tmp/hifz_search.json")).get("count",0),"pogodaka")' 2>/dev/null || echo ok)"
fi
echo
echo "Gotovo. Servis: systemctl status gama-hifz · log: journalctl -u gama-hifz -f"
echo "Ako je ispred nginx: proxy_pass http://127.0.0.1:$PORT/;  (i /sw.js + /manifest.webmanifest prolaze isto)"
