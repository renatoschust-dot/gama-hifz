# GAMA HIFZ — Quran memorization (free, offline, standalone)

Self‑hosted application for **hifz** (learning/memorizing the Quran) that runs on a standard server or computer, **without paid services and without API keys**.

- 📖 **114 suras / 6236 verses** — Arabic (Uthmani), translation in **Bosnian** and English
- 🎧 **Audio** (Alafasy, Husary) — public sources (everyayah.com)
- 🗣️ **Bosnian TTS** — 3 engines with automatic fallback: **Google Cloud TTS** (Chirp3‑HD, most natural) → **Gemini TTS** → `edge-tts` (completely free)
- 🎙️ **ASR learning verification** — `faster-whisper` (local, CPU, int8, offline)
- 🤖 **Optional: “advice”** — a short suggestion via **any OpenAI‑compatible endpoint** (e.g., Ollama/vLLM locally, or a free endpoint) — `HIFZ_MOTOR_URL`
- 📱 Works as a **web application on a phone** (single URL)

## Quick start (Linux)

```bash
git clone https://github.com/renatoschust-dot/gama-hifz && cd gama-hifz
python3 -m pip install -r requirements.txt

python3 tools/build_db.py            # gradi hifz.db iz javnih izvora (bez ključeva)
bash tools/install_model.sh          # skida besplatni ASR model (Arabic, int8)

# (opciono) sve snimi lokalno -> posle radi 100% offline i trenutno:
python3 tools/prefetch_media.py --reciters alafasy,husary --tts --tts-engine auto --workers 6

python3 app.py                       # -> http://127.0.0.1:8085
```

As a service:

```bash
sudo cp -r . /opt/gama-hifz
sudo cp hifz.service /etc/systemd/system/
sudo systemctl enable --now gama-hifz
```

## API (headless)

| Route | Description |
|---|---|
| `GET /` | web application |
| `GET /api/sure` | list of suras |
| `GET /api/ajet/<sura>/<ajet>` | text (ar/bs/en) |
| `GET /api/sura/<sura>` | full sura |
| `GET /api/audio?...` | verse audio (proxy/cache) |
| `GET /api/tts_bs?...` | Bosnian TTS (edge-tts) |
| `GET /api/tts_sura?...` | TTS of entire sura |
| `GET /api/savjet` | advice (looks for `HIFZ_MOTOR_URL`) |
| `POST /api/check`, `/api/check_sura`, `/api/check_range` | ASR learning verification |
| `GET /api/progress` | progress |

## Configuration (env)

| Variable | Default | Description |
|---|---|---|
| `HIFZ_PORT` | `8085` | port |
| `HIFZ_MOTOR_URL` | *(empty)* | OpenAI‑compatible `/v1/chat/completions` for “advice” |
| `HIFZ_TTS_ENGINE` | `auto` | `auto` / `cloud` / `gemini` / `edge` |
| `CLOUD_TTS_KEY` | *(empty)* | Google Cloud TTS key (GCP, `texttospeech`) — **most natural voice** |
| `CLOUD_TTS_VOICE` | `hr-HR-Chirp3-HD-Charon` | Cloud voice (bs‑BA does not exist; hr‑HR ≈ Bosnian) |
| `GEMINI_TTS_KEY` | *(empty)* | Gemini TTS key (speaks Bosnian natively) |
| `HIFZ_TTS_VOICE` | `bs-BA-GoranNeural` | edge‑tts voice (free) |

## Requirements

- Python 3.10+
- ~400 MB for the ASR model, ~5 MB for the database
- Runs on **ARM and x86**, without GPU

## License

MIT — see `LICENSE`. The Quran text and translations are downloaded from public sources; audio is linked from public servers (everyayah.com).