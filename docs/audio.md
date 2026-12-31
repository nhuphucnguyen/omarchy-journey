# Audio: no sound from the built-in speakers

- **Date:** 2026-12-25
- **Applies to:** Apple Silicon Macs on Aurora with `speakerguardd` v2 — specifically `j314s` speakers (`AID8`), where Aurora leaves protection off by default
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), `aurora-audio 4.1.aurora2-37`

## Symptom

No sound from the speakers. They were listed at 50% and unmuted, but there was
no usable default output:

```console
$ wpctl get-volume @DEFAULT_AUDIO_SINK@
Translate ID error: '-1' is not a valid ID (returned by default-nodes-api)
```

## Cause

Aurora plays through the speakers using a protection service, speakerguardd v2.
It was installed but not switched on. Aurora does not switch it on
automatically for this Mac's speakers (AID8), because it has no loud playback
test on record for them:

```console
$ journalctl -b -u aurora-speaker-upgrade
AID8: no protected playback row (loud step, thermal ramp) is on record for this
speaker yet, so the boot unit leaves the speakers as they are
('aurora-speaker-upgrade run' switches by hand)
```

Until it is switched on, only the raw speaker device exists, and Aurora never
uses that as the default output.

## Fix

Do a dry run first. It does not store or switch anything:

```bash
sudo aurora-speaker-upgrade --check
```

If it passes, switch the protection on:

```bash
sudo aurora-speaker-upgrade
```

This needs internet access to read the speaker tuning from Apple's macOS restore
image (about 26 MB). It also restarts the audio system, so restart any app that
stays silent afterwards.

## Check

```bash
pactl get-default-sink                 # sgv2.voicing.j314
aurora-speaker-stack status            # speakerguardd-v2.service: active=active
sudo aurora-speaker-upgrade status
```

While something is playing, the kernel log shows `Speaker protection granted`.

## Safety

- speakerguardd is alpha software (1.0.0-alpha.2). Start at low volume, and stop
  if you hear crackling or distortion.
- Do not force the raw device
  (`alsa_output.platform-sound.HiFi__Speaker__sink`) as the output. It bypasses
  speakerguardd and leaves only the kernel's basic limit.
- `aurora-speaker-upgrade` has a `revert` command. We have not tried it.

## Notes

- This is system state, so the dotfiles installer does not apply it. Run the commands
  above again after a fresh install.
- The audio packages were upgraded earlier the same day (`aurora-audio`
  4.1.aurora2-36 to -37). We did not confirm whether that is related.
