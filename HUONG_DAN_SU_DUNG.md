# Hướng dẫn sử dụng VieNeu-TTS-Rust (bản local)

> Tài liệu này tổng hợp cách **build – chạy – dùng CLI / HTTP API / Web UI** và đặc biệt là **cách dừng server đang chạy** cho thư mục dự án này.
> Nội dung được đối chiếu trực tiếp với mã nguồn hiện tại (`crates/vieneu-cli/src/main.rs`, `crates/vieneu-cli/src/server.rs`, `crates/vieneu-cli/src/ui.html`) và trạng thái thực tế trên máy.
> Xem thêm tài liệu gốc đầy đủ tại [`README.md`](README.md).

---

## 1. Trạng thái hiện tại trên máy (lúc kiểm tra)

| Hạng mục | Giá trị |
| :--- | :--- |
| Thư mục dự án (home) | `/Users/levohoang/Documents/VieNeu-TTS-Rust` |
| Máy | macOS 27.2.1 — Apple Silicon (`arm64`), CPU 6 luồng, **không có CUDA** (`CUDA available: false`) |
| Binary đã build | `target/release/vieneu` — **v0.1.1** (~9 MB) |
| ONNX Runtime | `runtime/libonnxruntime.dylib` (bản `1.31.1`) |
| Model Base (`pnnbao-ump/VieNeu-TTS-v3-Turbo`) | **Đã tải** — `models/vieneu-tts-v3-turbo/` |
| Codec MOSS 48 kHz | **Đã tải** — `models/moss-audio-tokenizer-nano/` |
| Từ điển G2P | **Đã có** — `models/sea_g2p.bin` (~63 MB) |
| Model Enhanced (gated) | Chưa tải — cần Accept repo + `HF_TOKEN` |
| Preclean (tách BGM) | Chưa tải (`AudioSet=false, Demucs=false`) |
| FFmpeg helper | **Không có** → chỉ đọc WAV trực tiếp; cần `brew install ffmpeg` nếu muốn dùng `.mp3/.m4a` hoặc xuất `mp3/opus/flac` |
| Giọng đọc | 25 giọng preset + 0 giọng clone (`voices/` chưa được tạo) |
| Server đang chạy | `./target/release/vieneu serve` — PID `46947` (có thể đổi sau mỗi lần chạy lại), lắng nghe `127.0.0.1:8080`, chạy **foreground** trong terminal tty `s005` |
| `/health` | `{"status":"ok","version":"0.1.1","model":"pnnbao-ump/VieNeu-TTS-v3-Turbo","backend":"ONNX / CPU / FP32","model_loaded":true,"idle_timeout_secs":20,"sample_rate":48000,"preset_voices":25,"custom_voices":0}` |

---

## 2. Cấu trúc thư mục

```text
VieNeu-TTS-Rust/
├── Cargo.toml                  # Workspace: sea-g2p + vieneu-tts + vieneu-cli
├── Cargo.lock
├── README.md                   # Tài liệu gốc đầy đủ của dự án
├── HUONG_DAN_SU_DUNG.md        # ← File hướng dẫn này
├── serve.sh                    # Bật nhanh server (127.0.0.1:8080) — alias: vieneu-up
├── stop.sh                     # Tắt nhanh server theo cổng — alias: vieneu-down
├── LICENSE                     # Apache-2.0
├── assets/
│   └── voices_v3_turbo.json    # Danh mục 25 giọng đọc tiếng Việt 3 miền
├── crates/
│   ├── sea-g2p/                # Chuẩn hoá văn bản & G2P tiếng Việt thuần Rust
│   ├── vieneu-tts/             # Thư viện suy luận ONNX, Voice Cloning, tải model HF/ORT
│   └── vieneu-cli/             # Binary CLI `vieneu` + HTTP API Server + Web UI
│       └── src/
│           ├── main.rs         # Định nghĩa toàn bộ lệnh CLI
│           ├── server.rs       # Axum HTTP server (routes /v1/*, /health, /)
│           └── ui.html         # Web UI nhúng qua include_str!("ui.html")
├── docs/
│   └── images/                 # Ảnh hero-4k.png, benchmark-4k.png
├── models/                     # (gitignored) Model ONNX đã tải
│   ├── manifest.json
│   ├── sea_g2p.bin
│   ├── voices_v3_turbo.json
│   ├── vieneu-tts-v3-turbo/    # config.json, onnx_update/, denoiser.onnx, speaker_encoder.onnx
│   └── moss-audio-tokenizer-nano/  # Codec encode/decode 48 kHz (full & streaming)
├── runtime/                    # (gitignored) libonnxruntime*.dylib
├── voices/                     # (gitignored, tự tạo) Hồ sơ giọng clone voices/<id>.json
├── target/release/vieneu       # (gitignored) Binary đã build
└── test_hello.wav              # File WAV thử nghiệm
```

> Thư mục gốc (`home`) được `vieneu` tự dò theo thứ tự: `--home <dir>` → biến môi trường `VIENEU_HOME` → thư mục cạnh file thực thi (dò ngược tối đa 6 cấp) → thư mục hiện tại (dò ngược tối đa 6 cấp). Trên máy này kết quả là `/Users/levohoang/Documents/VieNeu-TTS-Rust`.

---

## 3. Build & kiểm tra nhanh

Yêu cầu khi build từ mã nguồn: **Rust 1.92+** (Edition 2024). Nếu đã có binary ở `target/release/vieneu` thì có thể bỏ qua bước build.

```bash
cd /Users/levohoang/Documents/VieNeu-TTS-Rust

# Build binary CLI (release)
cargo build --release --bin vieneu

# Xem trợ giúp đầy đủ
./target/release/vieneu --help

# Kiểm tra home, ONNX Runtime, CUDA, trạng thái model, số giọng
./target/release/vieneu info
```

Kết quả `info` mong đợi trên máy này (tóm tắt):

```text
VieNeu-TTS-Rust v0.1.1
Home dir        : /Users/levohoang/Documents/VieNeu-TTS-Rust
Default model   : pnnbao-ump/VieNeu-TTS-v3-Turbo
ONNX Runtime    : .../runtime/libonnxruntime.dylib
CUDA available  : false (CPU threads: 6)
FFmpeg helper   : không có (chỉ đọc WAV trực tiếp)
Voices          : 25 preset + 0 custom cloned (.../models/voices_v3_turbo.json)
Model Base      : true  (.../models/vieneu-tts-v3-turbo)
Model Enhanced  : false (.../models/vienue-v3-turbo-enhanced)
Codec MOSS ONNX : true  (.../models/moss-audio-tokenizer-nano)
```

---

## 4. Tải & quản lý model

```bash
# Tải model mặc định (base — công khai, không cần token) + codec + sea_g2p.bin + ONNX Runtime
./target/release/vieneu download

# Tự chọn ONNX Runtime theo nền tảng/GPU
./target/release/vieneu download --ort auto

# (Tuỳ chọn) Tải bản Enhanced — repo GATED: phải Accept trên HuggingFace + tạo token Read
./target/release/vieneu download --model enhanced --hf-token hf_xxxxxxxxxxxxx
HF_TOKEN=hf_xxxxxxxxxxxxx ./target/release/vieneu download --model enhanced

# Tải cả 2 bản
./target/release/vieneu download --model all --hf-token hf_xxxxxxxxxxxxx

# Tải checkpoint tuỳ chỉnh từ repo HuggingFace khác
./target/release/vieneu download --hf-repo <owner/repo> --hf-rev main

# Dùng mirror HuggingFace
HF_ENDPOINT=https://hf-mirror.com ./target/release/vieneu download
# hoặc: ./target/release/vieneu download --hf-endpoint https://hf-mirror.com
```

> Trên máy này model Base + codec + `sea_g2p.bin` + ONNX Runtime **đã có sẵn**, không cần tải lại.
> Nếu muốn `speak`/`stream`/`clone`/`serve` tự tải model khi `models/` trống, thêm `--auto-download`.

---

## 5. Các lệnh CLI (`./target/release/vieneu <lệnh>`)

### 5.0. Tuỳ chọn chung (dùng được cho mọi lệnh)

| Tham số | Ý nghĩa |
| :--- | :--- |
| `--home <dir>` | Ghi đè thư mục gốc (mặc định tự dò `VIENEU_HOME` / cạnh exe / cwd) |
| `--model <base\|enhanced>` (`-m`) | Chọn checkpoint (mặc định `base`; `enhanced` cần Accept repo + `HF_TOKEN`) |
| `--checkpoint <dir>` | Trỏ tới thư mục checkpoint tuỳ chỉnh chứa `onnx_update/` |
| `--auto-download` | Tự động tải model từ HuggingFace + ORT nếu `models/` còn trống |
| `--cpu` / `--cuda` (hoặc `--gpu`) | Ép chạy CPU / ưu tiên GPU CUDA (mặc định tự dùng CUDA nếu sẵn sàng) |
| `--threads <N>` | Số luồng ONNX intra-op (`0` = tự động) |
| `--idle-timeout <giây>` | Tự giải phóng model khỏi RAM/VRAM khi nhàn rỗi (mặc định `20`; `0` = không tự unload) |
| `--seed <u64>` | Hạt giống ngẫu nhiên để tái lập kết quả |
| `--temp` / `--temperature <f>` | Nhiệt độ lấy mẫu (mặc định `0.8`) |
| `--top-k <N>` | Top-K lấy mẫu (mặc định `25`) |
| `--top-p <f>` | Top-P lấy mẫu (mặc định `0.95`) |
| `--rep-penalty <f>` | Hệ số phạt lặp |
| `--max-chars <N>` | Độ dài tối đa mỗi đoạn trước khi chia nhỏ |
| `--babble-retries <N>` | Số lần thử lại khi đầu ra bị "babble" |
| `--no-denoise` | Tắt khử nhiễu thông minh khi xử lý giọng mẫu |
| `--no-ref-codes` | Không dùng 16-codebook MOSS prompt codes (chỉ giữ `speaker_emb`) |

### 5.1. `voices` — danh sách 25 giọng & giọng clone

```bash
./target/release/vieneu voices                              # 25 giọng preset + voices/*.json
./target/release/vieneu voices --region Nam                 # Lọc miền: Bắc | Trung | Nam
./target/release/vieneu voices --gender nu                  # nam|male|m | nu|female|f
./target/release/vieneu voices --style tin_tuc             # tu_nhien | tin_tuc | doc_truyen
./target/release/vieneu voices --region Bac --gender female
./target/release/vieneu voices --json                       # Xuất JSON đầy đủ
./target/release/vieneu voices --delete <voice_id>          # Xoá hồ sơ giọng clone trong voices/
```

Gọi giọng bằng **tên có dấu** (`"Hải Đăng"`), **slug** (`hai_dang` / `hai-dang`), **bí danh cũ** (`"Minh Quân Pro"`) hoặc **ID giọng clone** đều được.

Bí danh OpenAI TTS trên HTTP API `/v1/audio/speech`:

| OpenAI Voice | Ánh xạ sang VieNeu | Đặc trưng |
| :--- | :--- | :--- |
| `alloy` | Hải Đăng (`hai_dang`) | Nam · Bắc · Tự nhiên (mặc định) |
| `echo` | Minh Đức (`minh_duc`) | Nam · Bắc · Tin tức |
| `fable` | Thanh Bình (`thanh_binh`) | Nam · Bắc · Kể chuyện |
| `onyx` | Đức Trí (`duc_tri`) | Nam · Nam · Đọc truyện |
| `nova` | Ngọc Huyền (`ngoc_huyen`) | Nữ · Bắc · Tự nhiên |
| `shimmer` | Mai Anh (`mai_anh`) | Nữ · Bắc · Tin tức |

### 5.2. `g2p` — kiểm tra chuẩn hoá văn bản, IPA & token BPE

```bash
./target/release/vieneu g2p "Giá SP500 là 4.200,5 điểm. [cười]"
```

Thẻ cảm xúc nội tuyến hỗ trợ trong văn bản: `[cười]`, `[thở dài]`, `[hắng giọng]`.

### 5.3. `speak` — tổng hợp batch ra WAV 48 kHz mono

```bash
./target/release/vieneu speak -v hai_dang -t "Xin chào từ VieNeu Rust!" -o out.wav

# Đọc từ file văn bản
./target/release/vieneu speak -v hai_dang -f input.txt -o out.wav

# Dùng hồ sơ giọng clone đã lưu hoặc file .json rời
./target/release/vieneu speak -v giong_toi -t "Đọc bằng giọng đã nhân bản." -o out.wav
./target/release/vieneu speak --voice-file ./my_profile.json -t "Đọc từ hồ sơ rời." -o out2.wav

# Nghe thử trên macOS
afplay out.wav
```

Tham số riêng: `-v/--voice <tên|slug|id>`, `--voice-file <json>`, `-t/--text <văn bản>` (có thể lặp nhiều lần), `-f/--file <đường dẫn>`, `-o/--out/--output <file.wav>`.

### 5.4. `stream` — tổng hợp cuốn chiếu độ trễ thấp

```bash
./target/release/vieneu stream -v hai_dang -t "Đoạn phát trực tiếp độ trễ thấp." -o stream.wav
./target/release/vieneu stream -v hai_dang -t "..." --raw-stdout > raw.pcm   # PCM thô ra stdout
```

### 5.5. `clone` — nhân bản giọng (Zero-Shot Voice Cloning)

```bash
# 1) Nhân bản + đăng ký vào thư viện voices/<id>.json + đọc thử ngay
./target/release/vieneu clone --ref sample_4s.wav --id giong_toi --name "Giọng Của Tôi" \
  -t "Xin chào, đây là giọng nói đã được nhân bản trực tiếp bằng Rust." -o cloned.wav

# 2) Chỉ đăng ký hồ sơ, chưa sinh audio
./target/release/vieneu clone --ref sample_4s.wav --id giong_toi --name "Giọng Của Tôi"

# 3) Lưu hồ sơ ra file .json ở đường dẫn tuỳ ý
./target/release/vieneu clone --ref sample_4s.wav --save-voice ./my_profile.json

# 4) Dùng lại ngay (không phải mã hoá lại giọng mẫu)
./target/release/vieneu speak  -v giong_toi -t "Đoạn văn mới." -o out.wav
./target/release/vieneu stream -v giong_toi -t "Streaming." -o stream.wav
```

Tham số riêng: `--ref`/`-r <tệp mẫu>` (bắt buộc), `--id`/`--save-id <voice_id>`, `--name <tên hiển thị>`, `--save-voice <profile.json>`, `-t/--text`, `-f/--file`, `-o/--out`.

> **Mẹo chất lượng:** đoạn mẫu nên dài **3.5–5.0 giây**, 1 người nói, ít vang phòng. Trên máy này **chưa có FFmpeg** nên chỉ dùng `.wav`; muốn dùng `.mp3/.m4a/.ogg/.flac` hãy cài `brew install ffmpeg`. Kết quả `clone` in ra chỉ số `SECS` (≥ 0.80 rất giống · 0.70–0.79 giống tốt · < 0.65 nên đổi mẫu sạch hơn).

### 5.6. `worker` — daemon JSON-lines qua stdin/stdout

```bash
./target/release/vieneu worker                        # mặc định tự unload model sau 20s nhàn rỗi
./target/release/vieneu worker --idle-timeout 0       # giữ nóng model liên tục
```

Chỉ nhận các tuỳ chọn chung (mục 5.0). Dùng khi muốn một tiến trình nền giao tiếp bằng JSON-lines qua stdin/stdout thay vì HTTP.

---

## 6. Chạy HTTP API Server + Web UI (`serve`)

### 6.0. Bật nhanh bằng 1 lệnh (script + alias)

Đã tạo sẵn 2 script trong thư mục dự án: `serve.sh` (bật) và `stop.sh` (tắt):

```bash
./serve.sh                                   # bật server tại 127.0.0.1:8080 (Ctrl+C để tắt)
./serve.sh --port 8081                       # đổi cổng
./serve.sh --idle-timeout 0                  # giữ nóng model, không tự unload
nohup ./serve.sh > vieneu-server.log 2>&1 &  # chạy nền

./stop.sh                                    # tắt server ở cổng 8080
./stop.sh 8081                               # tắt server ở cổng khác
```

Và alias đã thêm vào `~/.zshrc` (mở terminal mới, hoặc `source ~/.zshrc`, là dùng được ngay — từ bất kỳ thư mục nào):

| Gõ | Tương đương | Tác dụng |
| :--- | :--- | :--- |
| `vieneu-up` | `~/Documents/VieNeu-TTS-Rust/serve.sh` | Bật server (foreground, Ctrl+C để tắt) |
| `vieneu-down` | `~/Documents/VieNeu-TTS-Rust/stop.sh` | Tắt server ở cổng 8080 |
| `vieneu-status` | `lsof -nP -iTCP:8080 -sTCP:LISTEN` | Xem server còn chạy không (OFF nếu tắt) |

> Lưu ý: nếu bật nền bằng `nohup ... &`, tiến trình kế thừa `SIGINT = ignore` nên `stop.sh` sẽ tự chuyển sang `SIGTERM` để tắt (vẫn an toàn; server không giữ trạng thái nào). Bật foreground rồi `Ctrl+C` thì luôn là graceful shutdown.

### 6.1. Lệnh `serve` đầy đủ

```bash
# Mặc định: 127.0.0.1:8080, model base, tự unload model sau 20s nhàn rỗi
./target/release/vieneu serve

# Chỉ định host/cổng
./target/release/vieneu serve --host 127.0.0.1 --port 8080      # hoặc -H / -p
./target/release/vieneu serve --host 0.0.0.0 --port 8080        # mở ra LAN (cẩn thận!)

# Đổi thời gian tự giải phóng RAM/VRAM
./target/release/vieneu serve --idle-timeout 120
./target/release/vieneu serve --idle-timeout 0                  # tắt tự unload (giữ nóng model)

# Bật Bearer API Key (hoặc đặt sẵn biến môi trường VIENEU_API_KEY)
./target/release/vieneu serve --api-key "sk-my-secret"

# Dùng model Enhanced (cần đã tải bằng HF_TOKEN)
./target/release/vieneu serve --model enhanced --host 0.0.0.0 --port 8080 --api-key "sk-my-secret"

# Tự tải model nếu models/ còn trống
./target/release/vieneu serve --auto-download
```

Tham số riêng của `serve`: `--host`/`-H`, `--port`/`-p` (1–65535), `--api-key` (lấy mặc định từ `VIENEU_API_KEY`), cộng toàn bộ tuỳ chọn chung ở mục 5.0.

Khi khởi động thành công, server in banner dạng:

```text
VieNeu-TTS-Rust HTTP API v0.1.1 sẵn sàng tại http://127.0.0.1:8080
  Web UI  : http://127.0.0.1:8080/
  Model   : pnnbao-ump/VieNeu-TTS-v3-Turbo (ONNX / CPU / FP32) | load=... ms
  Idle RAM: tự giải phóng sau 20s nhàn rỗi (--idle-timeout 0 để giữ luôn)
  Voices  : 25 preset + 0 custom | Auth: none (open)
  Routes  : GET /, GET /health, GET /v1/models, POST /v1/models/unload, GET /v1/voices, ...
```

**Web UI** (đã thêm trong bản local này, phục vụ tại `/` và `/index.html` từ `crates/vieneu-cli/src/ui.html`):
- Thanh trạng thái kết nối (`Đang kết nối...` → `OK`) + nút **giải phóng RAM/VRAM** ngay trên giao diện.
- Thư viện giọng: tìm kiếm theo tên/ID/bí danh, lọc theo **vùng miền / giới tính / phong cách**, nghe thử giọng, xoá giọng clone.
- Tab **Đọc văn bản**: nhập văn bản (có nút chèn nhanh `[cười]`, `[thở dài]`, `[hắng giọng]`), chọn định dạng trả về, tinh chỉnh `temp / top-p / top-k / seed`, nghe và tải file, lịch sử 5 bản gần nhất.
- Tab **Nhân bản giọng**: đặt tên, ID, chọn tệp mẫu (`.wav/.mp3/.m4a/.ogg/.flac`), bật/tắt khử nhiễu.
- Nếu server bật `--api-key`, Web UI hiện form nhập API Key (riêng `/`, `/index.html`, `/health` được phép truy cập không cần token).

---

## 7. ⭐ Dừng server đang chạy

> Server hiện tại (lúc kiểm tra): tiến trình `./target/release/vieneu serve`, **PID 46947**, lắng nghe **127.0.0.1:8080**, đang chạy **foreground** trong terminal tty `s005` (`STAT = S+`). PID sẽ đổi mỗi lần chạy lại → hãy dùng lệnh tìm PID động bên dưới thay vì ghi nhớ số 46947.

### 7.1. Cách 1 — `Ctrl + C` tại terminal đang chạy server (khuyến nghị)

Chuyển tới cửa sổ terminal đang chạy `./target/release/vieneu serve` và bấm **`Ctrl + C`**.

Hoặc nhanh hơn — dùng script có sẵn (tự tìm PID theo cổng, gửi SIGINT, fallback SIGTERM/SIGKILL):

```bash
./stop.sh          # hoặc gõ alias: vieneu-down
```

Server dùng `with_graceful_shutdown(tokio::signal::ctrl_c())` nên sẽ tắt êm (đóng kết nối đang dở) và in:

```text
Đang tắt VieNeu HTTP server...
```

### 7.2. Cách 2 — Tìm PID rồi dừng từ terminal khác (macOS / Linux)

```bash
# 1) Tìm tiến trình đang giữ cổng 8080
lsof -nP -iTCP:8080 -sTCP:LISTEN
# hoặc tìm theo tên lệnh:
pgrep -fl "vieneu serve"
# hoặc: ps aux | grep "[v]ieneu serve"

# 2A) Dừng ÊM — SIGINT, y hệt Ctrl+C, kích hoạt graceful shutdown
kill -INT <PID>
#    ví dụ với PID hiện tại: kill -INT 46947

# 2B) Dừng theo cổng mà không cần nhớ PID
lsof -ti tcp:8080 | xargs kill -INT

# 2C) Dừng ngay lập tức — SIGTERM (không chạy graceful shutdown, không in thông báo tắt)
kill <PID>

# 2D) Ép dừng — chỉ dùng khi 2A/2B/2C không ăn thua
kill -9 <PID>

# 2E) Dừng TẤT CẢ tiến trình "vieneu serve" (cẩn thận nếu bạn chạy nhiều instance)
pkill -f "vieneu serve"
```

Giải thích nhanh:

| Lệnh | Tín hiệu | Hành vi |
| :--- | :--- | :--- |
| `Ctrl + C` / `kill -INT <PID>` | `SIGINT` | Graceful shutdown, in `Đang tắt VieNeu HTTP server...` |
| `kill <PID>` | `SIGTERM` | Tiến trình kết thúc ngay (không qua graceful handler) |
| `kill -9 <PID>` | `SIGKILL` | Hệ điều hành ép dừng tức thời (không dọn dẹp) |

### 7.3. Cách 3 — Chạy nền (background) kèm PID file để dừng sau này

Nếu muốn server không chiếm terminal, chạy nền và lưu PID:

```bash
cd /Users/levohoang/Documents/VieNeu-TTS-Rust

# Khởi động nền, ghi log và PID
nohup ./target/release/vieneu serve --host 127.0.0.1 --port 8080 \
  > vieneu-server.log 2>&1 &
echo $! > vieneu-server.pid

# Xem log
tail -f vieneu-server.log

# Dừng server đã chạy nền
kill -INT "$(cat vieneu-server.pid)"     # êm (SIGINT)
# hoặc: kill "$(cat vieneu-server.pid)"  # SIGTERM
rm -f vieneu-server.pid
```

> Lưu ý: nếu server được chạy nền bằng `nohup ... &` thì `Ctrl + C` không áp dụng; luôn dừng qua PID file hoặc `lsof -ti tcp:8080 | xargs kill -INT`.

### 7.4. Cách 4 — Windows (PowerShell / CMD)

```powershell
# Tìm tiến trình theo cổng
netstat -ano | findstr :8080
# hoặc:
Get-Process | Where-Object { $_.ProcessName -like "*vieneu*" }

# Dừng theo PID
taskkill /PID <PID> /F
# hoặc dừng theo tên ảnh tiến trình
taskkill /IM vieneu.exe /F
```

Nếu chạy trực tiếp trong cửa sổ PowerShell/CMD thì `Ctrl + C` cũng là cách dừng êm.

### 7.5. Kiểm tra server đã dừng chưa

```bash
# Không còn dòng nào là đã dừng
lsof -nP -iTCP:8080 -sTCP:LISTEN

# Hoặc gọi thử health — phải báo lỗi kết nối
curl -sS --max-time 3 http://127.0.0.1:8080/health
# → curl: (7) Failed to connect to 127.0.0.1 port 8080 ...

# Kiểm tra không còn tiến trình
pgrep -fl "vieneu serve" || echo "Không còn tiến trình vieneu serve"
```

### 7.6. Phân biệt "dừng server" với "giải phóng RAM"

| Thao tác | Server còn chạy? | Model còn trong RAM/VRAM? |
| :--- | :---: | :---: |
| `Ctrl + C` / `kill -INT` / `kill` | ❌ Không | ❌ Đã giải phóng cùng tiến trình |
| `POST /v1/models/unload` | ✅ Có | ❌ Giải phóng ngay, request tổng hợp sau tự nạp lại |
| Chờ quá `--idle-timeout` (mặc định 20s) không có request | ✅ Có | ❌ Tự giải phóng, request sau tự nạp lại |
| `--idle-timeout 0` | ✅ Có | ✅ Giữ nóng liên tục |

Ví dụ gọi `/v1/models/unload`:

```bash
curl -X POST http://127.0.0.1:8080/v1/models/unload
```

> `GET /health` và `GET /v1/voices` **không** đánh thức model đã unload; chỉ request tổng hợp (`/v1/audio/speech`, `/v1/audio/clone`, `/v1/g2p`) mới nạp lại.

### 7.7. Nếu gặp lỗi cổng bị chiếm khi khởi động lại

Triệu chứng:

```text
Không mở được cổng 127.0.0.1:8080: Address already in use (os error 48)
```

Xử lý — chọn 1 trong 2 cách:

```bash
# Cách A: dừng tiến trình đang giữ cổng rồi chạy lại
lsof -ti tcp:8080 | xargs kill -INT
./target/release/vieneu serve --host 127.0.0.1 --port 8080

# Cách B: đổi sang cổng khác
./target/release/vieneu serve --host 127.0.0.1 --port 8081
```

---

## 8. HTTP API (chuẩn OpenAI) & ví dụ

### 8.1. Bảng endpoints

| Method & Route | Mô tả |
| :--- | :--- |
| `GET /` , `GET /index.html` | Web UI (không cần API key) |
| `GET /health` | Trạng thái server/model/backend/`model_loaded`/`idle_timeout_secs`/`sample_rate`/số giọng (không cần API key) |
| `GET /v1/models` | Danh sách model chuẩn OpenAI |
| `POST /v1/models/unload` | Giải phóng model khỏi RAM/VRAM ngay (không dừng server) |
| `GET /v1/voices` | Danh sách 25 giọng preset + giọng clone đã lưu |
| `GET /v1/voices/{id}` | Chi tiết 1 giọng (tên, slug, bí danh hoặc ID clone) |
| `POST /v1/voices/clone` | Đăng ký giọng mẫu (multipart `audio=@file` + `id`, `name`, hoặc JSON `audio_base64`) → lưu `voices/<id>.json` |
| `DELETE /v1/voices/{id}` | Xoá hồ sơ giọng clone |
| `POST /v1/audio/speech` | Tổng hợp chuẩn OpenAI (`voice`, `input`, `response_format`, `stream`, ...) |
| `POST /v1/audio/clone` | Nhân bản + đọc ngay trong 1 request (trả header `X-SECS`) |
| `POST /v1/g2p` | Chuẩn hoá văn bản, tách câu, IPA, `token_ids` |

> Khi bật `--api-key`, mọi route `/v1/*` yêu cầu header `Authorization: Bearer <key>` (trừ `/`, `/index.html`, `/health`). Định dạng trả về hỗ trợ `wav`, `pcm`; `mp3`/`opus`/`flac` cần FFmpeg.

### 8.2. Ví dụ `curl`

```bash
# Kiểm tra server
curl http://127.0.0.1:8080/health
curl http://127.0.0.1:8080/v1/models
curl http://127.0.0.1:8080/v1/voices
curl http://127.0.0.1:8080/v1/voices/hai_dang

# Tổng hợp giọng nói (batch WAV)
curl -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H "Content-Type: application/json" \
  -d '{"model":"tts-1-hd","voice":"hai_dang","input":"Xin chào, đây là VieNeu-TTS!","response_format":"wav"}' \
  --output hello.wav

# Streaming (WAV cuốn chiếu)
curl -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H "Content-Type: application/json" \
  -d '{"voice":"hai_dang","input":"Đọc theo kiểu streaming.","response_format":"wav","stream":true}' \
  --output stream.wav

# Đăng ký giọng clone (multipart/form-data)
curl -X POST http://127.0.0.1:8080/v1/voices/clone \
  -F "name=Giọng Của Tôi" \
  -F "id=giong_toi" \
  -F "audio=@sample_4s.wav"

# Đọc bằng giọng clone đã lưu
curl -X POST http://127.0.0.1:8080/v1/audio/speech \
  -H "Content-Type: application/json" \
  -d '{"voice":"giong_toi","input":"Đây là câu nói dùng giọng clone đã lưu.","response_format":"wav"}' \
  --output cloned.wav

# Nhân bản + đọc ngay (1 request, không lưu hồ sơ, trả kèm header X-SECS)
curl -D - -X POST http://127.0.0.1:8080/v1/audio/clone \
  -F "input=Nhân bản nhanh trong một lệnh gọi duy nhất." \
  -F "audio=@sample_4s.wav" \
  --output oneshot_clone.wav

# Xoá giọng clone
curl -X DELETE http://127.0.0.1:8080/v1/voices/giong_toi

# G2P (chuẩn hoá + IPA + token_ids)
curl -X POST http://127.0.0.1:8080/v1/g2p \
  -H "Content-Type: application/json" \
  -d '{"text":"Giá SP500 là 4.200,5 điểm."}'

# Nếu bật --api-key, thêm header:
#   -H "Authorization: Bearer sk-my-secret"
```

### 8.3. Dùng với OpenAI SDK (Python)

```python
from openai import OpenAI

client = OpenAI(base_url="http://127.0.0.1:8080/v1", api_key="not-needed")
with client.audio.speech.with_streaming_response.create(
    model="tts-1-hd",
    voice="hai_dang",  # "Hải Đăng", "hai_dang", "alloy", hoặc ID giọng clone "giong_toi"
    input="Xin chào, đây là giọng tiếng Việt gọi qua OpenAI SDK!",
    response_format="wav",
) as resp:
    resp.stream_to_file("hello.wav")
```

---

## 9. Biến môi trường

| Biến | Tác dụng |
| :--- | :--- |
| `VIENEU_HOME` | Thư mục gốc chứa `models/`, `runtime/`, `voices/` (ưu tiên sau `--home`) |
| `VIENEU_MODEL` | `base` (mặc định) hoặc `enhanced` — tương đương `--model` |
| `VIENEU_IDLE_TIMEOUT` (hoặc `VIENEU_IDLE_TIMEOUT_SECS`) | Số giây nhàn rỗi trước khi tự giải phóng model (mặc định `20`; `0` = tắt) |
| `VIENEU_API_KEY` | Bearer API key cho `serve` — tương đương `--api-key` |
| `HF_TOKEN` | Token HuggingFace để tải model gated (`enhanced`) |
| `HF_ENDPOINT` | Đổi endpoint/mirror HuggingFace |

Ví dụ:

```bash
VIENEU_IDLE_TIMEOUT=120 ./target/release/vieneu serve
VIENEU_API_KEY="sk-my-secret" ./target/release/vieneu serve --port 8080
VIENEU_MODEL=enhanced ./target/release/vieneu speak -v hai_dang -t "Xin chào" -o out.wav
```

---

## 10. Xử lý sự cố thường gặp

| Triệu chứng | Nguyên nhân | Cách xử lý |
| :--- | :--- | :--- |
| `Không mở được cổng 127.0.0.1:8080: Address already in use` | Đã có server/tiến trình giữ cổng | `lsof -ti tcp:8080 \| xargs kill -INT` rồi chạy lại, hoặc `--port 8081` |
| `--port phải là số từ 1 đến 65535.` | Giá trị port không hợp lệ | Dùng số nguyên 1–65535 |
| `Tham số không hỗ trợ cho 'serve': ...` | Gõ sai tên tham số | Đối chiếu mục 5.0 và 6 |
| Thiếu model / lỗi không tìm thấy `onnx_update/` | Chưa tải model | `./target/release/vieneu download` (hoặc thêm `--auto-download`) |
| `Model không hợp lệ ...` | `--model` sai | Chỉ dùng `base`, `enhanced`, hoặc đường dẫn chứa `onnx_update/` |
| Lỗi tải model `enhanced` (HTTP 401/403) | Repo gated chưa Accept / thiếu token | Accept trên HuggingFace + tạo token Read + `--hf-token` / `HF_TOKEN` |
| Không dùng được `.mp3/.m4a` hoặc xuất `mp3/opus/flac` | Máy chưa có FFmpeg | `brew install ffmpeg` (macOS) / `sudo apt-get install -y ffmpeg` (Linux) |
| macOS báo "cannot be opened because the developer cannot be verified" | Gatekeeper (khi tải bản release qua trình duyệt) | `xattr -dr com.apple.quarantine .` trong thư mục giải nén |
| `CUDA available: false` nhưng máy có GPU NVIDIA | Thiếu CUDA/cuDNN hoặc ORT bản CPU | `./target/release/vieneu download --ort cuda12` (hoặc `cuda13`); không có CUDA sẽ tự fallback CPU |
| Gọi `/v1/*` trả `401 Unauthorized` | Server đang bật API key | Thêm `-H "Authorization: Bearer <key>"` |
| Lần gọi đầu tiên sau khi nhàn rỗi chậm hơn | Model đã bị unload theo `--idle-timeout` (20s) | Bình thường; dùng `--idle-timeout 0` nếu muốn luôn giữ nóng |
| RAM tiến trình cao (~1–1.5 GB) khi vừa tổng hợp xong | Model còn trong RAM trong thời gian chờ idle | Chờ hết `idle-timeout` hoặc `POST /v1/models/unload` |

---

## 11. Ghi chú phát triển

### 11.1. File `.DS_Store` của macOS (đã xử lý)

`.DS_Store` là file ẩn do **Finder** tự tạo trong mọi thư mục được mở bằng Finder (chứa vị trí icon, chế độ xem, kích thước cửa sổ...). File này là nhị phân và bị Finder ghi lại liên tục, nên nếu bị git theo dõi thì `git status` luôn báo `M .DS_Store` dù bạn không sửa gì — **không phải lỗi build/code**, chỉ là "nhiễu" của hệ điều hành.

Repo này trước đây vẫn **tracked** `.DS_Store` và `crates/.DS_Store` (và `.gitignore` không có `.DS_Store`), nên các commit "chore: remove DS_Store" chỉ sửa nội dung file (`Bin 8196 -> 8196 bytes`) chứ chưa thực sự bỏ theo dõi. Đã sửa bằng:

```bash
git rm --cached .DS_Store crates/.DS_Store   # bỏ khỏi git index, vẫn giữ file trên đĩa
# thêm ".DS_Store" vào .gitignore (đã có trong repo)
```

> Nếu chạy `git rm .DS_Store` (không có `--cached`) khi file đang bị Finder sửa, git báo:
> `error: the following file has local modifications: .DS_Store (use --cached to keep the file, or -f to force removal)` — hãy dùng `--cached`.

Kiểm tra lại:

```bash
git ls-files | grep -i ds_store              # phải rỗng (không còn tracked)
git check-ignore -v .DS_Store crates/.DS_Store   # → .gitignore:27:.DS_Store
git status --short                           # sẽ thấy: D  .DS_Store / D  crates/.DS_Store / M .gitignore
git commit -m "chore: stop tracking macOS .DS_Store files"
```

Tuỳ chọn áp dụng cho **mọi repo** trên máy:

```bash
echo ".DS_Store" >> ~/.gitignore_global
git config --global core.excludesFile ~/.gitignore_global
```

### 11.2. Trạng thái git lúc kiểm tra ban đầu (trước khi commit Web UI)

```text
 M crates/vieneu-cli/src/main.rs      # sửa nhỏ phần trợ giúp/banner
 M crates/vieneu-cli/src/server.rs    # thêm route GET / và /index.html phục vụ Web UI
?? crates/vieneu-cli/src/ui.html      # Web UI mới (chưa được git theo dõi)
```

Sau khi sửa mã nguồn, build lại rồi khởi động lại server:

Sau khi sửa mã nguồn, build lại rồi khởi động lại server:

```bash
cargo build --release --bin vieneu
lsof -ti tcp:8080 | xargs kill -INT        # dừng server cũ (nếu đang chạy)
./target/release/vieneu serve --host 127.0.0.1 --port 8080
```

---

## 12. Bảng tra nhanh (cheat sheet)

```bash
# --- Kiểm tra ---
./target/release/vieneu info
./target/release/vieneu voices

# --- Đọc thử ---
./target/release/vieneu speak -v hai_dang -t "Xin chào!" -o out.wav && afplay out.wav

# --- Bật/tắt nhanh (alias đã thêm vào ~/.zshrc) ---
vieneu-up          # bật server 127.0.0.1:8080 (Ctrl+C để tắt)
vieneu-down        # tắt server
vieneu-status      # xem server còn chạy không

# --- Hoặc dùng script trong thư mục dự án ---
./serve.sh         # bật server
./stop.sh          # tắt server

# --- Hoặc gọi trực tiếp binary ---
./target/release/vieneu serve --host 127.0.0.1 --port 8080
# Mở Web UI: http://127.0.0.1:8080/

# --- DỪNG server ---
# (a) Ctrl + C ở terminal đang chạy server
# (b) hoặc từ terminal khác:
lsof -nP -iTCP:8080 -sTCP:LISTEN            # xem PID
kill -INT <PID>                             # dừng êm
lsof -ti tcp:8080 | xargs kill -INT         # dừng theo cổng
pkill -f "vieneu serve"                     # dừng tất cả instance

# --- Kiểm tra đã dừng ---
lsof -nP -iTCP:8080 -sTCP:LISTEN            # phải rỗng
curl --max-time 3 http://127.0.0.1:8080/health   # phải Connection refused

# --- Chỉ giải phóng RAM, KHÔNG dừng server ---
curl -X POST http://127.0.0.1:8080/v1/models/unload
```


