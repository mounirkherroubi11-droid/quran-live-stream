# Quran live stream — Render free web service (short test only)
# Build context = this render/ folder (contains background.png copy).
FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg python3 ca-certificates \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY background.png /app/background.png
COPY health.py /app/health.py
COPY stream-render.sh /app/stream-render.sh
RUN chmod +x /app/stream-render.sh

# Render injects $PORT (default 10000). Health server binds it;
# ffmpeg stream loop runs in the foreground.
ENV PORT=10000
EXPOSE 10000

CMD ["sh", "-c", "python3 /app/health.py & exec /app/stream-render.sh"]
