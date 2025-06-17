# ShowMixer Installation Guide

## Quick Install

1. **Download** `ShowMixer_v2.lua`
2. **Copy** to MPV scripts directory:
   - **Windows:** `%APPDATA%\mpv\scripts\`
   - **Linux:** `~/.config/mpv/scripts/`
   - **macOS:** `~/.config/mpv/scripts/`
3. **Restart MPV** and press `m` to open menu

## Prerequisites

- **MPV 0.33.0+** with Lua support
- **50MB RAM** for large libraries
- **Minimal disk space** for settings

## Configuration

Copy `showmixer.conf` to `script-opts/` directory for custom settings.

## Verification

1. Start MPV with any video
2. Press `m` - menu should appear
3. Check console for "ShowMixer loaded" message

## Troubleshooting

- **Menu not working:** Check key binding conflicts
- **No show detection:** Verify filename formats
- **Performance issues:** Enable performance mode

See full troubleshooting guide for detailed solutions.