#!/bin/sh
# Entrypoint robot tes Cloady.
# Cookies YouTube TIDAK ada di image: kalau env COOKIES_TXT diisi
# (isi file cookies.txt), tulis ke /app/cookies.txt saat runtime saja.
set -e
cd /app
mkdir -p cache
if [ -n "$COOKIES_TXT" ]; then
  printf '%s' "$COOKIES_TXT" > cookies.txt
  chmod 600 cookies.txt
  echo "[tes-cloady] cookies.txt ditulis dari env COOKIES_TXT"
else
  echo "[tes-cloady] COOKIES_TXT kosong — helper YouTube mungkin gagal auth"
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
python3 -m http.server ${PORT:-3000} --bind 0.0.0.0 &
exec ./emon-bot
