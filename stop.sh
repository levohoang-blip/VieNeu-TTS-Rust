#!/usr/bin/env bash
# Dừng nhanh VieNeu-TTS HTTP server đang chạy (mặc định cổng 8080).
# Dùng:  ./stop.sh           -> dừng server ở cổng 8080 (SIGINT, tắt êm như Ctrl+C)
#        ./stop.sh 8081      -> dừng server ở cổng khác
set -euo pipefail

PORT="${1:-8080}"
PIDS="$(lsof -ti tcp:"$PORT" -sTCP:LISTEN 2>/dev/null | tr '\n' ' ' || true)"
PIDS="${PIDS% }"

if [[ -z "$PIDS" ]]; then
  echo "Không có server nào đang lắng nghe cổng $PORT."
  exit 0
fi

echo "Đang dừng PID: $PIDS (cổng $PORT)..."
# shellcheck disable=SC2086
kill -INT $PIDS 2>/dev/null || true

# Chờ tối đa ~1 giây cho graceful shutdown (SIGINT = giống Ctrl+C).
# Lưu ý: nếu server được bật nền bằng `nohup ... &` thì SIGINT bị kế thừa ở trạng thái
# ignore nên bước dưới sẽ tự chuyển sang SIGTERM.
for _ in $(seq 1 10); do
  sleep 0.1
  if ! lsof -ti tcp:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "✅ Đã dừng server (cổng $PORT) — tắt êm bằng SIGINT."
    exit 0
  fi
done

# shellcheck disable=SC2086
kill $PIDS 2>/dev/null || true
sleep 0.5

if ! lsof -ti tcp:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "✅ Đã dừng server (cổng $PORT) — bằng SIGTERM."
  exit 0
fi

echo "⚠️  Vẫn chưa tắt — gửi SIGKILL..."
# shellcheck disable=SC2086
kill -9 $PIDS 2>/dev/null || true
sleep 0.5

if lsof -ti tcp:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "❌ Không dừng được tiến trình trên cổng $PORT. Kiểm tra tay: lsof -nP -iTCP:$PORT -sTCP:LISTEN" >&2
  exit 1
fi
echo "✅ Đã dừng server (cổng $PORT) — bằng SIGKILL."
