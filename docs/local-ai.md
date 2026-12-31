# Local AI: Qwen4 on the GPU, desktop lag and a Hyprland crash

- **Date:** 2026-12-30
- **Applies to:** Apple Silicon Macs on Aurora running large models on the GPU; the numbers are for 32 GB
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`, 32 GB), GPU firmware `27.2`,
  `linux-aurora 7.4.0.aurora27-1`, `mesa-aurora 27.0.0_devel.202612232225`, Hyprland 0.57.2
- **Status:** works, but at lily's default memory limit it can crash Hyprland. The lower limit below is **not yet tried**

## Setup

[aurora-lily](https://github.com/aurora-silicon/aurora-lily) (commit `a5f3a7ee`)
serving Qwen4-35B-A3B, the `UD-IQ4_NL` files from
[unsloth/Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF)
(33 GB). lily is built with Rust 1.97.0 in `~/src/aurora-lily`:

```bash
mise exec rust@1.97.0 -- cargo build --release --locked

heap_memory_percent=0.75 ./target/release/lily \
  --model ~/Models/Qwen4-35B-A3B-GGUF/UD-IQ4_NL/Qwen4-35B-A3B-UD-IQ4_NL-00001-of-00002.gguf \
  --mtp-drafts 2 --pin-weights off
```

The GPU memory limit was raised earlier from the default 50% of RAM to 75%, in
`/etc/default/grub.d/90-gpu-mem-limit.cfg`:
`aurora.mem_limit_pct=75 aurora.client_mem_limit_pct=75`.

## Speed

Short tests in the `balanced` power profile, median tokens per second:

| | On battery | Plugged in |
|---|---|---|
| Writing code | 27.1 | 27.9 |
| Writing prose | 24.3 | 22.1 |
| Reading a 2,000–2,600 token prompt | 185–189 | 188–193 |

Being on battery makes no real difference. For comparison, llama.cpp with the
3-bit `UD-Q3_K_XL` wrote at 13–14 on 2026-12-26 (different prompts and settings).

## Crash: closing Chrome took down Hyprland

### Symptom

Chrome was opened while the model was loaded, then closed with Super+Q about
30 seconds later. Hyprland aborted and the session ended.

### Cause

GPU memory ran out. The driver has a limit on GPU memory that can't be
reclaimed, shared by **all programs**:

```console
$ journalctl -k -b | grep 'aurora: GPU memory'
aurora: GPU memory: per-client limit 23899 MiB (0 = none), unreclaimable limits device 21350 MiB, per client 21350 MiB, ...
```

lily set itself a 20.0 GiB target, which left under 1 GiB for Hyprland, Chrome
and everything else on screen. Hyprland's allocations started failing 3 seconds
after Chrome was opened (190 failures logged in that minute):

```
DRM_IOCTL_ASAHI_GEM_CREATE failed: Cannot allocate memory
MESA: error: aurora: out of GPU memory: dropping batch 2, nothing was submitted
```

When the window closed, Hyprland tried to allocate a framebuffer for a snapshot
of it and hit an assertion: `CWindow::unmapWindow` → `makeSnapshotFB` →
`CGLFramebuffer::internalAlloc` → abort. `xdg-desktop-portal-hyprland` crashed at
the same moment, probably as a side effect. The `hyprbars` plugin was loaded, but
is not in the trace.

`free` doesn't show this coming: it still reported about 5 GiB available with
the model loaded.

### Avoiding it

- Stop lily before opening Chrome or other GPU-heavy apps.
- Or cap it with `--memory-limit-gb 16`, which should leave 4–5 GiB of GPU memory
  for the desktop. More of the model is then read from the SSD, so expect it to be
  slower. **Not yet tried.**

### Check

This should print nothing while the model is loaded and other apps are open:

```bash
journalctl -b -t uwsm_hyprland.desktop | grep 'GEM_CREATE failed'
```

## Lag: the mouse pointer stutters while the model works

**Likely cause:** the pointer is drawn by the GPU, so it waits behind the model's
work. The display driver offers no hardware cursor plane on this Mac, only
primary and overlay planes. Aurora
[withholds it on firmware 27 panels that haven't been verified](https://github.com/aurora-silicon/linux/pull/7339),
which may be the reason here. The GPU driver also has an open report of
[slow rendering on firmware 27.2](https://github.com/aurora-silicon/linux/issues/6652).

**Ruled out:** CPU, memory and disk. Programs spent under 1%, 0.5% and 4% of the
time waiting on them while the model was working.

**Tried:** 60 Hz instead of 120 Hz did not improve it much. Turning off blur is
untested. The rest probably needs a driver update.
