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
| **Superwhisper Offline** | Both in one model (`Cohere Transcribe 2`) | Local GPU | — | ~2.11 GB | Not downloaded yet; unlimited |
| **Hex (`hex-bin 3.9.1-1`)** | Separate picker (default: English Parakeet) | Local Vulkan/CPU | — | ~680 MB default | Not installed; native Omarchy adapter (`omarchy-install-dictation-hex`) |
| **`tinyasr`** *(CPU)* | Separate packs (`en-ru-uk.tzf`, `vi.tzf`) | **74× RT** (`0.14s` / `10.24s`) | ~120 MiB per model | `263 MiB` | Tested via custom Rust CLI in `~/Work/tries/tinyasr-try` |
| **`omarchy-mlx` + Whisper v3 Turbo** *(GPU)* | Both with `--language vi` | **3.7–3.9× RT** warm (`6.83s` / `26.41s`) | `1.6 GiB` idle, `2.2–2.5 GiB` peak | **~2.7 GiB** | Tested in `~/.venvs/mlx`; `~3%` of 1 CPU core |

## Notes from what we tried

### Superwhisper
- Default Omarchy binding `Alt+Space` (`Option+Space`) toggles dictation; holding `RightAlt` is push-to-talk; `Escape` cancels.
- Free tier works out of the box (signed build, no separate license needed). Usage is tracked in `~/.config/superwhisper/cloud-usage.json`.

### Hex (`anomalyco/hex`)
- Available in the `[omarchy]` repo as `hex-bin 3.9.1-1` (`aarch64`). Do **not** install `extra/hex` (unrelated hexdump tool).
- Downloads `parakeet-unified-en-0.6b-Q8_0.gguf` (~680 MB) into `~/.local/share/hex` during `omarchy-install-dictation-hex`. Not tried yet.

### `tinyasr` (`dkaraush/tinyasr` @ `c2e03f2`)
- Zero-dependency Rust library (no built-in CLI or Hyprland dictation daemon; PyPI `0.2.0` has no Linux `aarch64` wheel).
- Sparse clone in `~/Work/tries/tinyasr` with `en-ru-uk.tzf`, `vi.tzf`, `silero_vad.onnx`, and `tinylid.bin`; test CLI in `~/Work/tries/tinyasr-try`.
- Built with `mise x rust@1.97.0 -- cargo build --release`. Loads both models + VAD + LID in `0.20s` and runs at ~74× realtime on CPU.
- **Gotcha:** `pw-record ... -` without `--raw` outputs big-endian Sun AU (`.snd`) bytes instead of raw `f32le` PCM.
- **Mixed speech:** `tinylid` chooses one language per clip. `vi.tzf` handles English words decently, though less accurately than `en-ru-uk.tzf`. Full mixed `en`+`vi` would need per-segment VAD + LID routing.

```bash
~/Work/tries/tinyasr-try/target/release/tinyasr-try --lang auto
~/Work/tries/tinyasr-try/target/release/tinyasr-try --lang both --words
~/Work/tries/tinyasr-try/target/release/tinyasr-try --lang vi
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
rm -rf ~/Work/tries/tinyasr ~/Work/tries/tinyasr-try
rm -rf ~/.venvs/mlx ~/.cache/mlx-whisper-turbo \
  ~/.cache/huggingface/hub/models--mlx-community--whisper-large-v3-turbo \
  ~/.cache/huggingface/hub/models--openai--whisper-large-v3-turbo
```
