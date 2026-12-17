#!/usr/bin/env bash
# بث قرآن مباشر إلى Telegram عبر RTMPS — نسخة Render الخفيفة (تجربة قصيرة)
# Ultra-lean stream for Render free tier: 640x360, 5fps, 200k video + 64k audio.
# The stream key comes ONLY from the TELEGRAM_STREAM_KEY env var (Render dashboard).
set -u
cd "$(dirname "$0")"

TELEGRAM_STREAM_KEY="${TELEGRAM_STREAM_KEY:-}"
TELEGRAM_RTMP_URL="${TELEGRAM_RTMP_URL:-rtmps://dc4-1.rtmp.t.me/s/}"
RADIO_URL="${RADIO_URL:-https://qurango.net/radio/tarateel}"
IMAGE="${IMAGE:-./background.png}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"
}

if [ -z "$TELEGRAM_STREAM_KEY" ]; then
    echo "خطأ: TELEGRAM_STREAM_KEY فارغ. حط مفتاح البث في Render: الخدمة > Environment > Add Environment Variable." >&2
    echo "ERROR: TELEGRAM_STREAM_KEY is empty. Set it in Render: service > Environment > Add Environment Variable." >&2
    exit 1
fi

if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "خطأ: ffmpeg غير موجود في الصورة." >&2
    exit 1
fi

if [ ! -f "$IMAGE" ]; then
    echo "خطأ: صورة الخلفية غير موجودة: $IMAGE" >&2
    exit 1
fi

# Mask the key anywhere ffmpeg might echo the output URL.
mask() {
    sed "s|${TELEGRAM_STREAM_KEY}|***KEY***|g"
}

delay=5
while true; do
    log "بدء البث (640x360, 5fps, 200k+64k) من $RADIO_URL"
    ffmpeg -hide_banner -loglevel warning \
        -loop 1 -framerate 5 -i "$IMAGE" \
        -reconnect 1 -reconnect_streamed 1 -reconnect_delay_max 10 \
        -i "$RADIO_URL" \
        -vf "scale=640:360" \
        -c:v libx264 -preset veryfast -tune stillimage \
        -b:v 200k -maxrate 200k -bufsize 400k \
        -r 5 -g 10 -pix_fmt yuv420p \
        -c:a aac -b:a 64k -ar 44100 -ac 2 \
        -shortest -f flv "${TELEGRAM_RTMP_URL}${TELEGRAM_STREAM_KEY}" \
        2>&1 | mask
    log "توقف ffmpeg (رمز الخروج ${PIPESTATUS[0]}). إعادة المحاولة بعد ${delay} ثانية..."
    sleep "$delay"
    # Backoff 5 -> 10 -> 20 -> 40 -> 60s max
    delay=$((delay * 2))
    [ "$delay" -gt 60 ] && delay=60
done
