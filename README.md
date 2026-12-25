# aurora-omarchy

My custom configuration for Omarchy on an ARM Mac.

Files under `config/` mirror `~/.config`. To link them into place:

```bash
./install.sh
```

The script is safe to re-run and backs up any file it replaces as
`<file>.bak.<timestamp>`.

## Changes

- `config/hypr/input.lua`: natural touchpad scrolling, like macOS
