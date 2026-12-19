#!/usr/bin/env bash
# Bật nhanh VieNeu-TTS HTTP server + Web UI (mặc định 127.0.0.1:8080).
# Dùng:  ./serve.sh            -> chạy foreground, Ctrl+C để tắt
#        ./serve.sh --port 8081
#        ./serve.sh --idle-timeout 0
#        nohup ./serve.sh > vieneu-server.log 2>&1 &   -> chạy nền
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN="$DIR/target/release/vieneu"

if [[ ! -x "$BIN" ]]; then
  echo "Chưa có binary: $BIN" >&2
  echo "Hãy build trước:  cd \"$DIR\" && cargo build --release --bin vieneu" >&2
  exit 1
fi

# Cho phép người dùng truyền --port/-p để đổi cổng; mặc định 8080
PORT=8080
HOST="127.0.0.1"
args=("$@")
for ((i = 0; i < ${#args[@]}; i++)); do
  case "${args[i]}" in
    --port | -p) PORT="${args[i + 1]:-$PORT}" ;;
    --host | -H) HOST="${args[i + 1]:-$HOST}" ;;
  esac
done

# Cảnh báo nếu cổng đang bị chiếm (không chặn nếu đó chính là server vieneu cũ)
BUSY_PID="$(lsof -ti tcp:"$PORT" -sTCP:LISTEN 2>/dev/null | head -1 || true)"
if [[ -n "$BUSY_PID" ]]; then
  echo "Cổng $PORT đang được giữ bởi PID $BUSY_PID:" >&2
  ps -o pid,tty,stat,command -p "$BUSY_PID" >&2 || true
  echo "Dừng trước bằng:  \"$DIR/stop.sh\" $PORT   (hoặc đổi cổng: ./serve.sh --port 8081)" >&2
  exit 1
fi

echo "Bật VieNeu-TTS server tại http://$HOST:$PORT  (Ctrl+C để tắt)"
exec "$BIN" serve --host "$HOST" --port "$PORT" "$@"
