# Touch ID: unlock the screen and use sudo with a fingerprint

- **Date:** 2026-12-30
- **Applies to:** Apple Silicon Macs with Touch ID on Aurora, where Omarchy's own fingerprint setup says the Mac is unsupported (M1 family)
- **Tested on:** MacBook Pro 14-inch (M1 Pro, 2021, `j314s`), Omarchy 4.6.1, kernel `7.4.0-aurora27`, `aurora-sep` 1-36

## Problem

Every unlock, `sudo` and admin dialog needed the password typed in.

## Cause

No finger was enrolled, and Omarchy's fingerprint setup doesn't offer to do it
here. `/usr/lib/omarchy-mac/touchid-eligibility` rules out every M1-family Mac
(`unsupported:m1-family` in `/run/omarchy-mac/touchid`).

Aurora's newer driver does support this Mac. `aurora-sep status` shows the
sensor online and matching usable, and the `aurora-sep` package already puts
the fingerprint first for `sudo` and polkit. Only enrolling and the lock screen
were left.

## Fix

Run these in a terminal. The sensor is the power button: touch it lightly,
without pressing it down.

1. Enroll. Keep touching and lifting until it says `enroll-completed`:

   ```bash
   sudo fprintd-enroll -f right-index-finger "$USER"
   sudo fprintd-enroll -f left-index-finger "$USER"    # optional
   ```

2. Type the password once more, now that a finger is enrolled:

   ```bash
   sudo -k && sudo true
   ```

   Touch ID waits for the first password after a restart. The password typed
   for step 1 doesn't count, because no finger was enrolled yet. Without this
   step, `fprintd-verify` says `verify-password-required-after-boot`.

3. Turn it on for the lock screen:

   ```bash
   omarchy-apply-lock
   ```

   This creates `/etc/pam.d/omarchy-lock-fingerprint`. It only does so once a
   finger is enrolled.

## Check

```bash
aurora-sep status        # no FAIL lines
fprintd-list "$USER"     # lists the enrolled fingers
fprintd-verify           # touch once: verify-match
```

Then lock with Super + Ctrl + L and touch the sensor. The password still works.

## Where the password is still needed

- Disk unlock, the login screen, `su` and SSH.
- Once after each restart, before Touch ID works. Typing it at the login screen
  should be enough. `require_password_after_boot` in `/etc/aurora/touchid.conf`
  controls this.

## If Touch ID stops working

Too many failed touches, or about two days without an unlock, turn Touch ID off
until the password is entered. Omarchy's lock screen password doesn't turn it
back on, because `/etc/pam.d/omarchy-lock-password` doesn't include Aurora's
`pam_aurora_touchid.so`. This does:

```bash
sudo -k && sudo true    # type the password
```

To see what happened:

```bash
journalctl -b | grep -iE "touch id|touchid|fprintd"
```

## Undo

```bash
fprintd-delete "$USER"
omarchy-apply-lock      # removes the lock screen part when no finger is enrolled
```

## Notes

- **macOS on the same Mac:** both systems share the Secure Enclave's storage.
  Aurora's notes (`/usr/share/doc/aurora-sep/XART-SAFETY.md`) say setup on an
  M1 Pro can rewrite a record that macOS also reads. Touch ID and saved
  passwords in macOS have not been checked here since.
- **After an Omarchy update:** nothing to re-apply is expected. If the lock
  screen stops taking a finger, run `omarchy-apply-lock` again.
