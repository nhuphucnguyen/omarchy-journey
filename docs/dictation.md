# Dictation (ASR): English + Vietnamese comparison

- **Date:** 2026-12-31
- **Applies to:** Apple Silicon Macs on Aurora running Omarchy
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`, 32 GB),
  `linux-aurora 7.4.0.aurora27-1`, `mesa-aurora` / `vulkan-aurora 1:27.0.0_devel.202612232225`,
  `superwhisper-bin 1:1.5.1-1`
- **Status:** using **Superwhisper Cloud** for now (free tier: 10,000 words / 30 days)

## Summary

| Option | `en` + `vi` | Speed | Memory | Disk | Notes |
|---|---|---|---|---|---|
| **Superwhisper Cloud** *(active)* | Both in one model + cleanup | Cloud | `297 MiB` / `348 MiB` peak | 3.2 MB local VAD | `Alt+Space` toggle, hold `RightAlt` push-to-talk; 10k words / 30 days free |
| **Omarchy Dictation (`omarchy-dictation 1.5.0-1`)** *(CPU)* | Both in one model, detected by itself (mixed speech not tested) | **18× RT** (`26.1s` / `481s`) | `619 MiB` peak | `469 MiB` | Installed, not the default; most accurate local option so far |
| **Superwhisper Offline** | Both in one model (`Cohere Transcribe 2`) | Local GPU | — | ~2.11 GB | Not downloaded yet; unlimited |
| **Hex (`hex-bin 3.9.1-1`)** | Separate picker (default: English Parakeet) | Local Vulkan/CPU | — | ~680 MB default | Not installed; native Omarchy adapter (`omarchy-install-dictation-hex`) |
| **`tinyasr`** *(CPU)* | Separate packs (`en-ru-uk.tzf`, `vi.tzf`) | **74× RT** (`0.14s` / `10.24s`) | ~120 MiB per model | `263 MiB` | Tested via custom Rust CLI in `~/Work/tries/tinyasr-try` |
| **`miskal-en-lm`** *(CPU)* | English only | **41× RT** (`11.66s` / `481s`, 3 threads) | `104 MiB` peak | `69 MiB` | Lowercase, no punctuation; tested in `~/Work/tries/miskal-try` |
| **`omarchy-mlx` + Whisper v3 Turbo** *(GPU)* | Both with `--language vi` | **3.7–3.9× RT** warm (`6.83s` / `26.41s`) | `1.6 GiB` idle, `2.2–2.5 GiB` peak | **~2.7 GiB** | Tested in `~/.venvs/mlx`; `~3%` of 1 CPU core |

## English accuracy: Omarchy Dictation, `miskal` and `tinyasr`

Same 73 LibriSpeech clips (`481s` of read-aloud English, the `clean` validation split of
`hf-internal-testing/librispeech_asr_dummy`), CPU only. All were scored after Whisper's English text
normalizer, so punctuation, capitals and number style don't count as errors.

| | Omarchy Dictation `1.5.0` | `miskal-en-lm` | `miskal-en` | `tinyasr` (`en-ru-uk.tzf`, beam 4) |
|---|---|---|---|---|
| Word errors (WER) | **3.36%** | 6.82% | 7.68% | 9.58% |
| Character errors (CER) | **1.14%** | 2.85% | 2.93% | 3.68% |
| Clips with no errors | **46 / 73** | 31 / 73 | 28 / 73 | 22 / 73 |
| Speed, 3 threads | 18× RT (own thread count, more than 3 cores) | 41× RT | 58× RT | **71× RT** |
| Speed, 1 thread | — | 19.5× RT | 26.5× RT | **38× RT** |
| Peak memory | `619 MiB` | `104 MiB` | `98 MiB` | `127 MiB` |
| Download | ~410 MB | 7.7 MB | **5.9 MB** | ~35 MB |
| Punctuation and capitals | **Yes** | No | No | **Yes** |
| Vietnamese | **Yes**, detected by itself (not tested) | No | No | **Yes** (`vi.tzf`) |

`miskal-en-lm` against `tinyasr`, clip by clip: better on 33, worse on 13, tied on 27.

### On our own voice

One quiet `16s` English clip (average `-35 dB`), so a hint rather than a measurement:

- **Omarchy Dictation:** got "AI agent" right and took out a false start, but left a stray "So making." behind.
- **`tinyasr`:** also got "AI agent" right. It dropped a few words at the original volume and got them back with `+15 dB`.
- **`miskal`** (both models): wrote "ai asian will be venture" for "AI agent will eventually".
- **`tinyasr` with `vi.tzf`:** wrote "really court" for "record". On the all-English JFK sample it lost the first half.

### Finding

- **Omarchy Dictation** is the most accurate of the local options tested, and the one to try first if we leave Superwhisper Cloud.
- **`tinyasr`** beats `miskal` for dictation: better on our own voice, with punctuation and a Vietnamese pack.
- **Decision (2026-12-31):** no change. Superwhisper Cloud stays the default.

**Limits:** the clips are a few people reading books aloud. Omarchy Dictation's speech model was tuned partly on
LibriSpeech, which may flatter its score. Vietnamese and mixed `en`+`vi` speech are still untested here, and
they decide whether anything local can replace Superwhisper Cloud.

## Notes from what we tried

The `tinyasr` and `miskal` test folders in `~/Work/tries` were removed on 2026-12-31 after these tests, so their
commands below need a fresh setup first. The `tinyasr-try` CLI was our own small wrapper and has to be rewritten.

### Superwhisper
- Default Omarchy binding `Alt+Space` (`Option+Space`) toggles dictation; holding `RightAlt` is push-to-talk; `Escape` cancels.
- Free tier works out of the box (signed build, no separate license needed). Usage is tracked in `~/.config/superwhisper/cloud-usage.json`.

### Omarchy Dictation ([`omacom/omarchy-dictation`](https://github.com/omacom/omarchy-dictation))
- Omarchy's own offline dictation: Cohere Transcribe 2.0 Nano plus a cleanup model that removes "um"s and false starts. 14 languages, including English and Vietnamese. No account, GPU or background service.
- Merged into Omarchy's development branch on 2026-12-27. Omarchy 4.6.1 has no menu entry or `Alt+Space` adapter for it, but the package is in the `[omarchy]` repo for `aarch64`: `omarchy pkg add omarchy-dictation`.
- **Gotcha:** the cleanup can remove words you meant. On the JFK sample it dropped "ask not", leaving "what your country can do for you".
- Names and terms it gets wrong can go in `~/.config/omarchy-dictation/words`, one per line. Not tried yet.

```bash
dictate file file.wav    # 16 kHz mono s16
dictate start echo; read -p "Speak, then press Enter "; dictate stop
```

### Hex (`anomalyco/hex`)
- Available in the `[omarchy]` repo as `hex-bin 3.9.1-1` (`aarch64`). Do **not** install `extra/hex` (unrelated hexdump tool).
- Downloads `parakeet-unified-en-0.6b-Q8_0.gguf` (~680 MB) into `~/.local/share/hex` during `omarchy-install-dictation-hex`. Not tried yet.

### `tinyasr` (`dkaraush/tinyasr` @ `c2e03f2`)
- Zero-dependency Rust library (no built-in CLI or Hyprland dictation daemon; PyPI `0.2.0` has no Linux `aarch64` wheel).
- Sparse clone in `~/Work/tries/tinyasr` with `en-ru-uk.tzf`, `vi.tzf`, `silero_vad.onnx`, and `tinylid.bin`; test CLI in `~/Work/tries/tinyasr-try`.
- **Rebuilt later the same day** for the comparison above: the first clone and CLI were gone. The current CLI only takes 16 kHz mono s16 WAV files and one language (`en` or `vi`), and the clone has no `tinylid.bin`. Mic input, `--lang auto`, `--lang both` and `--words` were in the first CLI only.
- Built with `mise x rust@1.97.0 -- cargo build --release`. Loads both models + VAD + LID in `0.20s` and runs at ~74× realtime on CPU.
- **Gotcha:** `pw-record ... -` without `--raw` outputs big-endian Sun AU (`.snd`) bytes instead of raw `f32le` PCM.
- **Mixed speech:** `tinylid` chooses one language per clip. `vi.tzf` handles English words decently, though less accurately than `en-ru-uk.tzf`. Full mixed `en`+`vi` would need per-segment VAD + LID routing.

```bash
# Prints file, audio seconds, inference seconds and text
~/Work/tries/tinyasr-try/target/release/tinyasr-try --lang en --threads 3 file.wav
~/Work/tries/tinyasr-try/target/release/tinyasr-try --lang vi --threads 3 file.wav
```

### `miskal 0.3.0` ([`freyavoice/miskal-en`](https://huggingface.co/freyavoice/miskal-en))
- Tiny English-only model with a Rust CPU engine (Apache 2.0). PyPI has a Linux `aarch64` wheel, and NumPy is the only dependency.
- `miskal-en` is 5.9 MB; `miskal-en-lm` adds a language model (7.7 MB total) and is more accurate but slower.
- Output is lowercase, with numbers as words and no punctuation, so dictation would need a cleanup step. It sometimes invents spellings (`luns`, `threst`).
- Live mode works on piped audio (an `11s` clip took `5.9s`). It updates every `0.32s` of audio and cuts segments at `8s`, which can split a word. Not tried with the microphone yet.

```bash
cd ~/Work/tries/miskal-try
uv venv .venv && uv pip install --python .venv/bin/python miskal==0.3.0
export MISKAL_HOME=$PWD/models
.venv/bin/miskal run -m miskal-en-lm -t 3 file.wav
pw-record --raw --rate=16000 --channels=1 --format=s16 - | .venv/bin/miskal live -m miskal-en-lm
```

### `omarchy-mlx v0.7.58` + `mlx-audio 0.6.13` + `whisper-large-v3-turbo`
- Installed the prebuilt `cp314-linux_aarch64` wheel (411.5 MiB, SHA-256 verified) into `~/.venvs/mlx` rather than the older Omarchy repo package (`0.7.40-5`).
- Installed `mlx-audio` with `--no-deps` so upstream `mlx` doesn't overwrite `mlx-omarchy`.
- `mlx-omarchy-info` confirmed both the **M1 Pro GPU** (Borealis, Mesa 27.0.0-devel, Vulkan 1.4.370, 21,350 MiB unified heap) and **ANE** (`apple,t6000-ane`, `/dev/accel/accel0`, module loaded).
- **Gotcha:** `mlx-community/whisper-large-v3-turbo` ships only `config.json` and `weights.safetensors`. Symlinked the Hugging Face tokenizer/processor JSON files from `openai/whisper-large-v3-turbo` into `~/.cache/mlx-whisper-turbo` so `mlx_audio.stt.generate` can load it.
- **Mixed speech:** omitting `--language` picked `en` from the first sentence and translated the Vietnamese sentence into English (`avg_logprob -0.60`). Passing `--language vi` kept both English and Vietnamese verbatim (`avg_logprob -0.28`).
- **Benchmark** on a `26.41s` mixed `en`+`vi` clip (`/tmp/test.wav`, `--language vi`):
  - Load: `1.02s`
  - Cold: `8.67s` (`3.0× RT`), `0.25s` CPU (`3%` of 1 core), `2,161 MiB` MLX peak / `2,508 MiB` RSS
  - Warm: `6.83s–7.14s` (`3.7–3.9× RT`), `0.21–0.24s` CPU (`3%` of 1 core), `2,188 MiB` MLX peak / `2,518 MiB` RSS (`~1.8 GiB` `MemAvailable` drop)
  - Disk: `1.1 GiB` (`~/.venvs/mlx`) + `1.6 GiB` (`~/.cache/huggingface`)
- `mlx-omarchy-parakeet` (ANE encoder + GPU decoder) was not downloaded or tested; Parakeet v3 covers 25 European languages only (no Vietnamese).

```bash
pw-record --rate=16000 --channels=1 --format=s16 /tmp/test.wav
~/.venvs/mlx/bin/mlx_audio.stt.generate \
  --model ~/.cache/mlx-whisper-turbo \
  --audio /tmp/test.wav \
  --output-path /tmp/test-out \
  --language vi \
  --verbose
```

## Cleanup (if removing the experiments later)

```bash
omarchy pkg drop omarchy-dictation
rm -rf ~/Work/tries/tinyasr ~/Work/tries/tinyasr-try ~/Work/tries/miskal-try
rm -rf ~/.venvs/mlx ~/.cache/mlx-whisper-turbo \
  ~/.cache/huggingface/hub/models--mlx-community--whisper-large-v3-turbo \
  ~/.cache/huggingface/hub/models--openai--whisper-large-v3-turbo
```
