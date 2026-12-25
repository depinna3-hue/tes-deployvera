# Dockerfile — robot tes "Tes DeployVera" (emon-bot Rust v0.4.1 live, binary
# salinan paket Fiona Zerops; BUKAN build dari source emon-bot yang ada
# kode v0.4.2 batal, dan BUKAN MediaStreamer).
#
# Tujuan: tes Cloady saja — koneksi keluar IPv4 TCP/UDP ke TeamTalk
# tt5.angelsclan.net:60638 + bunyi satu lagu di /gudang bot/, lalu mati.
# TIDAK ada secret/password/cookies asli di image ini. Semua lewat
# environment variable saat deploy (lihat INSTRUKSI-DEPLOY.txt).
#
# Isi image: ubuntu:22.04 + ffmpeg + libssl3 + ca-certificates + Deno
# 2.9.8 (helper YouTube youtubei.js, sama seperti robot live).
# Node.js cadangan sengaja TIDAK dibawa biar image kecil.

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    ffmpeg \
    ca-certificates \
    libssl3 \
    libasound2t64 \
    libpulse0 \
    pulseaudio \
    alsa-utils \
    libasound2-plugins \
    curl \
    python3 \
    unzip \
  && curl -fsSL https://github.com/denoland/deno/releases/download/v2.9.8/deno-x86_64-unknown-linux-gnu.zip -o /tmp/deno.zip \
  && unzip -o /tmp/deno.zip -d /usr/local/bin/ \
  && rm /tmp/deno.zip \
  && deno --version \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Binary robot Rust v0.4.1 (6,5 MB, stripped).
COPY emon-bot ./emon-bot
# Helper YouTube Deno; dependensi di-cache di image supaya runtime
# tidak perlu unduh dari npm.
COPY yt-helper-deno ./yt-helper-deno
RUN deno cache yt-helper-deno/yt.mjs yt-helper-deno/yt-daemon.mjs
# SDK TeamTalk. libTeamTalk5.so sudah di-strip (115 MB -> 29 MB,
# debug symbol saja yang dibuang; sudah dites bisa dimuat).
COPY TEAMTALK_DLL ./TEAMTALK_DLL
COPY TEAMTALK_DLL ./teamtalk5
# Gender wanita + version.txt diisi 0.4.1 supaya robot tes TIDAK
# mengumumkan update di channel.
COPY gender.txt version.txt ./
COPY entrypoint.sh health.py ./
RUN chmod +x emon-bot entrypoint.sh health.py && mkdir -p cache /tmp/health-empty

# Helper Deno (utama, sama seperti robot live).
ENV EMONBOT_YT_HELPER=/app/yt-helper-deno/yt-daemon.mjs
ENV EMONBOT_NODE=deno
ENV EMONBOT_NODE_ARGS="run --allow-all"
ENV DENO_DIR=/app/.deno-cache

# Identitas robot tes (bisa ditimpa env var saat deploy).
ENV EMONBOT_HOST=tt5.angelsclan.net
ENV EMONBOT_TCP_PORT=60638
ENV EMONBOT_UDP_PORT=60638
ENV EMONBOT_NICKNAME="Tes DeployVera"
ENV EMONBOT_CLIENT="Tes DeployVera"
ENV EMONBOT_CHANNEL="/gudang bot/"
ENV EMONBOT_PREFETCH=0
# Unduh dulu baru decode (bukan streaming langsung ffmpeg baca URL
# googlevideo): di MS HOST streaming langsung menghasilkan PCM bisu
# (Kirana 25 Des 2026: 3872 blok, peak 1), sedangkan jalur unduh
# terbukti bunyi di VPS relawan (peak 8028, file cache max 0 dB).
ENV EMONBOT_STREAMING=0

# EMONBOT_USERNAME / EMONBOT_PASSWORD / EMONBOT_CHAN_PASS / COOKIES_TXT
# sengaja TIDAK diisi di sini — isi lewat environment variable Cloady.

CMD ["sh", "./entrypoint.sh"]

HEALTHCHECK --interval=30s --timeout=5s CMD curl -f http://localhost:3000/ || exit 1
EXPOSE 3000
