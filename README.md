# Glass Windows for OpenCode Desktop

An unofficial translucent, glass-like window for OpenCode Desktop on Linux.

There are two implementations in this repository:

- **OpenCode Desktop 2.6+ (Rune):** `rune/opencode-glass`, a compositor-opacity
  launcher that works with the native Rune window on X11. This is the current
  port; it needs no rebuilding and no app-file patching.
- **OpenCode Desktop 2.5.1 and earlier (Electron):** `transparency.patch`, the
  legacy source patch described below. It is kept for reference and is not used
  by the Rune desktop app.

## OpenCode Desktop 2.6+ (Rune) — compositor glass

Rune itself supports transparent windows (and uses them for plugin auxiliary
windows), but OpenCode Desktop currently creates its main window opaque and does
not expose transparency to GUI plugins. So a plugin-only glass port cannot make
the desktop show through the main window yet.

The practical X11 port is a small launcher, `rune/opencode-glass`. It starts
OpenCode through the normal desktop binary and applies the standard X11
`_NET_WM_WINDOW_OPACITY` property to every `ai.opencode.desktop` window. It also
re-applies the setting when new windows appear. No installed app files are
modified, and the effect works immediately.

### Install

Requires Linux X11 with a compositing window manager (Cinnamon/Muffin, MATE,
Xfce with compositing, GNOME) plus `wmctrl` and `xprop`. On Debian/Ubuntu/Mint:

```sh
sudo apt install wmctrl x11-utils
sh rune/install.sh
```

This installs:

- `~/.local/bin/opencode-glass`
- `~/.local/share/applications/ai.opencode.desktop.desktop` pointing the app
  launcher at `opencode-glass`

To apply it to an already-running OpenCode window without restarting:

```sh
OPENCODE_GLASS_BIN=/bin/true opencode-glass
```

Restart OpenCode from the app menu afterward and it will launch with glass
applied automatically. If the app menu still launches the system entry, log out
and back in (or refresh the Cinnamon menu) so it picks up the local desktop
override.

### Tuning

| Variable | Default | Effect |
|---|---|---|
| `OPENCODE_GLASS_OPACITY` | `0.85` | Whole-window opacity, clamped to `0.05`–`1.0`. Lower is more transparent. |
| `OPENCODE_GLASS=0` | off | Launch the stock opaque window. |
| `OPENCODE_GLASS_BIN` | `/usr/bin/opencode` | OpenCode binary to launch. |

`OPENCODE_GLASS` is read from the launcher's environment. To change the default
for app-menu launches, edit `OPACITY=${OPENCODE_GLASS_OPACITY:-0.85}` in
`~/.local/bin/opencode-glass` or export the variable in your desktop session.

To adjust the currently running window live:

```sh
ID=$(wmctrl -lx | awk 'tolower($0) ~ /ai\.opencode\.desktop/ {print $1; exit}')
xprop -id "$ID" -f _NET_WM_WINDOW_OPACITY 32c -set _NET_WM_WINDOW_OPACITY 0xcccccccc
```

### What to expect

On X11 there is no cross-app backdrop blur API, so this gives a tinted
translucent window rather than a frosted blur (the same limitation as the old
Electron patch). Unlike the old patch, compositor opacity applies to the whole
window, including text and panels; it cannot make only the background tokens
translucent. It is a quick, reversible way to get the glass look while the
proper Rune source-level port is evaluated.

### Uninstall

Remove the desktop override and launcher, then relaunch OpenCode from the system
entry (or run `OPENCODE_GLASS=0 opencode-glass` once):

```sh
rm -f ~/.local/bin/opencode-glass \
  ~/.local/share/applications/ai.opencode.desktop.desktop
```

## Legacy Electron patch (2.5.1)

> **This section applies to OpenCode Desktop 2.5.1 and earlier.** The Electron
> app is no longer the active desktop implementation. The legacy patch is kept
> in `transparency.patch` for reference.

The old patch gave OpenCode Desktop a translucent, glass-like window on Linux.
The desktop showed through the app's surface instead of an opaque slab, the tint
followed the active theme, and the effect switched off with one environment
variable.

### What it did

- Made the window itself transparent (an ARGB visual; `xwininfo` reports depth
  32 instead of 24).
- Rewrote only the background tokens that paint a window-sized surface
  (`--background-base`, `--v2-background-bg-deep`, `--v2-background-bg-base`) to
  the same colour at 62% opacity, so the wallpaper showed through while text sat
  on a steady backdrop.
- Re-resolved those tokens when the theme or the light/dark scheme changed.
- Stopped the renderer's theme-background report from repainting or persisting an
  opaque colour over the glass.
- Added a faint 1px inner highlight.
- Gave each assistant reply a darker pane for contrast over a busy wallpaper.

| Path | Change |
|---|---|
| `packages/desktop/src/main/windows/glass.ts` | new: glass flag, window options, transparent background |
| `packages/desktop/src/main/windows/early.ts` | first window is created transparent |
| `packages/desktop/src/main/windows/appearance.ts` | windows stay transparent; theme-background report is not painted or persisted |
| `packages/desktop/src/renderer/glass.ts` | new: translucent theme tokens, theme-change observer |
| `packages/desktop/src/renderer/styles.css` | transparent page background, inner edge highlight |
| `packages/desktop/src/renderer/index.html` | window background starts transparent |
| `packages/desktop/src/renderer/index.tsx` | installs the glass surface before the app renders |

### Install (Electron 2.5.1)

Apply the legacy patch to the matching source and build:

```bash
curl -L -o opencode.tar.gz \
  https://codeload.github.com/anomalyco/opencode/tar.gz/refs/tags/v2.5.1
mkdir opencode && tar xzf opencode.tar.gz -C opencode --strip-components=1
cd opencode

git apply /path/to/transparency.patch
bun install --frozen-lockfile
OPENCODE_CHANNEL=prod OPENCODE_VERSION=2.5.1 bun run --cwd packages/desktop build
```

### Installing into an existing packaged Electron app

1. Extract the installed `resources/app.asar`.
2. Replace `out/main`, `out/preload` and `out/renderer` with the
   `packages/desktop/out/*` produced by the build.
3. Repack with `@electron/asar`, keeping `node_modules` unpacked.
4. Copy the new asar over `resources/app.asar`.
5. Restart the app.

A published application update replaces `app.asar` and removes the
customization, so reapply the patch after an update.

### Legacy tuning

- **Opacity**: `ALPHA` in `packages/desktop/src/renderer/glass.ts` (default `0.62`).
- **Switch off without rebuilding**: start with `OPENCODE_GLASS=0`.

## Safety and privacy

- The Rune launcher contains no API keys, tokens, passwords, credentials or
  local configuration. It only sets an X11 window property.
- The legacy patch changes colours and window options only; session data, server
  traffic and permissions are untouched.
- Neither implementation adds telemetry, analytics or network requests.

## Compatibility

- **Rune launcher:** OpenCode Desktop 2.6+ on Linux X11 with a compositing
  window manager; tested against OpenCode Desktop 2.6.1 on Cinnamon/Muffin.
- **Legacy patch:** OpenCode Desktop 2.5.1 on Electron, pinned to that source
  because it changes main-process window creation and renderer internals.

## License

MIT. See [LICENSE](LICENSE). OpenCode is © opencode and contributors and is
licensed under the MIT License; see [LICENSE-OPENCODE](LICENSE-OPENCODE) and
[NOTICE](NOTICE). This project is unofficial and is not affiliated with OpenCode.
