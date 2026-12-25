#!/bin/sh
# Entrypoint robot tes Cloady.
# Cookies YouTube TIDAK ada di image: kalau env COOKIES_TXT diisi
# (isi file cookies.txt satu baris, newline/tab ditulis literal \n dan \t
# supaya panel env tidak memecahnya jadi banyak variabel), tulis ke
# /app/cookies.txt saat runtime saja. printf %b mengembalikan \n/\t
# literal itu jadi baris dan tab asli format Netscape.
set -e
umask 077
cd /app
mkdir -p cache
if [ -n "$COOKIES_TXT" ]; then
  printf '%b' "$COOKIES_TXT" > cookies.txt
  chmod 600 cookies.txt
  echo "[tes-cloady] cookies.txt ditulis dari env COOKIES_TXT"
else
  echo "[tes-cloady] COOKIES_TXT kosong — helper YouTube mungkin gagal auth"
fi
if [ -f cookies.txt ]; then
  chmod 600 cookies.txt
fi
# Cloady kemungkinan tidak punya /dev/snd: pakai ALSA null virtual
# (pola yang sama seperti start-fiona.sh di Zerops).
cat > asound.conf <<'ASOUND'
pcm.!default { type null }
ctl.!default { type null }
ASOUND
export ALSA_CONFIG_PATH=/app/asound.conf
export SDL_AUDIODRIVER=dummy
export HOME=/app
export XDG_RUNTIME_DIR=/tmp
pulseaudio --start --exit-idle-time=-1 2>/dev/null || true
echo "[tes-cloady] mulai: nickname=$EMONBOT_NICKNAME channel=$EMONBOT_CHANNEL host=$EMONBOT_HOST:$EMONBOT_TCP_PORT"
echo "[tes-cloady] streaming=$EMONBOT_STREAMING ffmpeg=$(ffmpeg -version 2>/dev/null | head -1)"
# Health server dijalankan dari folder kosong dan hanya menjawab "ok";
# jangan pernah melayani folder /app karena ada cookies.txt di sana.
mkdir -p /tmp/health-empty
(cd /tmp/health-empty && exec python3 /app/health.py) &
exec ./emon-bot
