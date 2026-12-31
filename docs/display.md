# External monitor over USB-C: no signal

- **Date:** 2026-12-26
- **Applies to:** Aurora kernels without [aurora-silicon/linux#7592](https://github.com/aurora-silicon/linux/pull/7592)
- **Machine:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), display firmware `27.2`,
  `linux-aurora 7.3.0.aurora1-100`, Dell U2720QM connected directly over USB-C
- **Status:** patched driver built, **not yet tried on this machine**

## Symptom

The monitor's USB hub works, but there is no picture. The kernel log shows:

```
apple-dcp 28cc00000.dcp: DPTXPort: firmware reports link fault 23 on target 0:0
apple-dcp 28cc00000.dcp: dcp_dptx_connect: timed out waiting for port 0 link configuration
apple-dcp 28cc00000.dcp: Type-C DPTX reconnect failed after 5 attempts: -110
```

## Likely cause

The driver waits 2 s for the DisplayPort link. A similar Dell monitor needed
about 3 s, so every attempt was dropped too early
([#6531](https://github.com/aurora-silicon/linux/issues/6531), same monitor model
on an M5 Pro). #7592 raises the wait to 8 s on the retries. The "link fault 23"
lines are not in that report, so the cause here may be different.

## Build

The source is `~/Work/aurora-linux`, a shallow clone at the commit the installed
kernel was built from (`1ce5def3908e`, tag `installed-7.3.0.aurora1-100`). The fix
is a commit on branch `local/7.3.0.aurora1-100`, also saved as
[aurora-dp-altmode-link-wait.patch](../patches/aurora-dp-altmode-link-wait.patch).

The matching kernel headers and clang 23.1.7 are unpacked, not installed, under
`~/.cache/aurora-appledrm/root`. To rebuild:

```bash
cd ~/.cache/aurora-appledrm
export PATH=$PWD/root/usr/bin:$PATH LD_LIBRARY_PATH=$PWD/root/usr/lib
rm -rf build && cp -r ~/Work/aurora-linux/drivers/gpu/drm/apple build
make -C root/usr/lib/modules/$(uname -r)/build M=$PWD/build ARCH=arm64 LLVM=1 LOCALVERSION= -j7 modules
llvm-strip --strip-debug -o appledrm.ko build/appledrm.ko
```

An unpatched build made this way has the same machine code as the shipped driver.

## Install

```bash
./display-driver.sh install
```

It keeps the current startup image in the boot menu as `linux-aurora-stock`,
installs the driver to `/usr/lib/modules/<kernel>/updates/`, rebuilds the startup
image, and checks that the image holds the patched driver. Then restart.

## Check

```bash
journalctl -k -b | grep -E '28cc00000|289c00000' | grep -v 'link fault' | tail
cat /sys/class/drm/card1-DP-*/status
```

## Undo

If the screen stays black, pick `linux-aurora-stock` in the boot menu. Then:

```bash
./display-driver.sh undo
```

After that works, remove the extra menu entry with
`sudo limine-entry-tool --remove-uki linux-aurora-stock`.

## After a kernel update

The patched driver only applies to the kernel it was built for. A new kernel uses
its own driver, so check whether it includes #7592 before building again.
