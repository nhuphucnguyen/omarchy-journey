# Sleep: ~0.6 W overnight drain on deep sleep

- **Date:** 2026-12-26
- **Applies to:** Apple Silicon Macs with an onboard DP-to-HDMI converter (`dp2hdmi-pwren`) running `27.2` display firmware on `linux-aurora 7.3.0.aurora1-100`
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), firmware `27.2` (`apple,firmware-compat = 27.2.0`)

## Symptom

Deep sleep (`apple-sleep`, `mem_sleep = [deep]`) works cleanly with zero
spurious wakeups, but overnight battery drain is ~0.66 W (~1%/hr), higher than
typical M1 Pro Linux deep sleep (~55–125 mW).

### Baseline measurements (`linux-aurora 7.3.0.aurora1-100`, firmware `27.2`)

| Sleep | Duration | Omarchy logged | Settled drain | Avg draw |
|---|---|---|---|---|
| 2026-12-25 afternoon | 5h 33m | 4.5%, 0.6 W | ~3.4–3.7% | ~0.45 W (~35 mA; OCV implies ~60 mA) |
| 2026-12-26 overnight | 8h 21m | 11.9%, 1.0 W | 8.31% (5.52 Wh) | ~0.66 W (~58 mA) |

Both sleeps were uninterrupted (`success=2 fail=0`, wake source `lid` only).

> Note: `/usr/lib/systemd/system-sleep/omarchy-sleep-stats` overstates drain
> because it reads `macsmc-battery/energy_now` at the exact instant of wake
> before the `bq40z651` fuel gauge settles (~1s later, e.g. `50.50%` → `53.87%`
> on 2026-12-26). Use UPower history or read `charge_counter` ~10s after wake
> for A/B comparisons.

## Cause

The onboard DP-to-HDMI converter (`dp2hdmi-pwren`, SMC GPIO 6) draws ~0.6 W
whenever powered, even with no HDMI display plugged in.

In `linux-aurora 7.3.0.aurora1-100`, `apple-dcp` (`appledrm.ko`) only powers
down `dp2hdmi-pwren` on `13.5` display firmware (`dcp_hdmi_converter_managed()`
and `dcp_sleep_dp2hdmi_off()`). This Mac runs `27.2` (`apple,firmware-compat =
27.2.0`), so the rail stays high while awake and across deep sleep.

Confirmed on this machine with HDMI unplugged:

```console
$ sudo grep -i hdmi /sys/kernel/debug/gpio
 gpio-15  (                    |hdmi-hpd            ) in  lo IRQ
 gpio-6   (                    |dp2hdmi-pwren       ) out hi
 gpio-23  (                    |hdmi-pwren          ) out hi
```

Upstream PR #4239 measured the same model (`j314s`, 13.5 firmware) at
57.88 mA (716 mW) in deep sleep without converter power-down vs ~1 mA (12 mW)
with it — matching the ~58 mA overnight figure here.

## Upstream fix & status

- Fixed on `aurora-silicon/linux` `main` in **PR #8245** (merged 2026-12-25),
  not yet in `release/7.3.0-neo` / `7.3.0.aurora1-100`.
- `hdmi-pwren` (`gpio-23`) is intentionally left high so HDMI plug detection
  continues to work.
- **Clamshell / HDMI note:**
  - Awake clamshell mode is unaffected (HPD stays high, so the 10s idle timer
    does not cut power).
  - PR #8245 relies on the 10s awake idle timer and does not drop
    `dp2hdmi-pwren` inside `dcp_s2r_ext_suspend()`, so closing the lid within
    ~10s of a wake or sleeping docked with HDMI attached leaves the rail on.
  - Cold-connect timing on `j314s` + `27.2` (plugging HDMI back in after >10s
    unplugged) is unmeasured — test with the lid open first.

## Check

```bash
# Confirm dp2hdmi-pwren drops low ~10s after HDMI is unplugged
sudo grep -i hdmi /sys/kernel/debug/gpio

# Check kernel logs for converter power management
dmesg | grep -iE "converter powered|dp2hdmi|DP2HDMI"

# Compare settled battery history across a sleep
upower --dump | grep -A10 "History (charge)"
```
