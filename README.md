# Glass Windows for OpenCode Desktop

An unofficial patch that gives OpenCode Desktop a translucent, glass-like window on Linux. The
desktop shows through the app's surface instead of an opaque slab, the tint follows the active
theme, and the effect switches off with one environment variable.

## What it does

- Makes the window itself transparent (an ARGB visual; `xwininfo` reports depth 32 instead of 24).
- Rewrites only the background tokens that paint a window-sized surface
  (`--background-base`, `--v2-background-bg-deep`, `--v2-background-bg-base`) to the same colour at
  62% opacity, so the wallpaper shows through while text still sits on a steady backdrop.
- Re-resolves those tokens when the theme or the light/dark scheme changes, so glass works with
  every bundled and custom theme rather than a hard-coded colour.
- Stops the renderer's "here is my theme background" report from repainting an opaque colour over
  the glass, and stops it persisting that report, so turning glass off restores the chosen theme.
- Adds a faint 1px inner highlight so the surface reads as a pane of glass rather than a hole.
- Gives each assistant reply a darker pane (`rgb(0 0 0 / 0.34)` on dark schemes, a light one on
  light schemes) so reply text keeps contrast over a busy wallpaper. The pane's negative margins
  cancel its padding, so text stays on the same baseline as user messages.

| Path | Change |
|---|---|
| `packages/desktop/src/main/windows/glass.ts` | new: glass flag, window options, transparent background |
| `packages/desktop/src/main/windows/early.ts` | first window is created transparent |
| `packages/desktop/src/main/windows/appearance.ts` | windows stay transparent; the theme-background report is not painted or persisted |
| `packages/desktop/src/renderer/glass.ts` | new: translucent theme tokens, theme-change observer |
| `packages/desktop/src/renderer/styles.css` | transparent page background, inner edge highlight |
| `packages/desktop/src/renderer/index.html` | window background starts transparent |
| `packages/desktop/src/renderer/index.tsx` | installs the glass surface before the app renders |

## Requirements

- Linux with a compositing window manager (Cinnamon/Muffin, MATE, Xfce with compositing, GNOME).
  Without compositing the window falls back to an opaque surface.
- OpenCode Desktop **2.4.3**.

Electron only blurs the *desktop* behind a window on macOS (`vibrancy`) and Windows 11
(`backgroundMaterial`). On Linux no such API exists, so this patch paints a translucent surface and
leaves any real blur to the compositor. The tint, not a frosted blur, is what you see.

## Install

Tested against OpenCode Desktop **2.4.3**. Apply the patch to the matching source and build:

```bash
curl -L -o opencode.tar.gz \
  https://codeload.github.com/anomalyco/opencode/tar.gz/refs/tags/v2.4.3
mkdir opencode && tar xzf opencode.tar.gz -C opencode --strip-components=1
cd opencode

git apply /path/to/transparency.patch
bun install --frozen-lockfile
OPENCODE_CHANNEL=prod OPENCODE_VERSION=2.4.3 bun run --cwd packages/desktop build
```

### Installing into an existing packaged app

The patch changes the main process and the renderer, so both `out/main` and `out/renderer` are
replaced. Back up `resources/app.asar` first:

1. Extract the installed `resources/app.asar`.
2. Replace `out/main`, `out/preload` and `out/renderer` with the `packages/desktop/out/*` produced
   by the build.
3. Repack with `@electron/asar`, keeping `node_modules` unpacked:

   ```bash
   asar pack ./app ./app.new.asar --unpack-dir "node_modules/{ffi-rs,@yuuang/ffi-rs-linux-x64-gnu,@lydell/node-pty-linux-x64}"
   ```

4. Copy `app.new.asar` over `resources/app.asar` and `app.new.asar.unpacked` over
   `resources/app.asar.unpacked`.
5. Restart the app.

A published application update replaces `app.asar` and removes the customization, so reapply the
patch after an update.

## Tuning

- **Opacity**: `ALPHA` in `packages/desktop/src/renderer/glass.ts` (default `0.62`; lower is more
  transparent).
- **Switch off without rebuilding**: start the app with `OPENCODE_GLASS=0` to get the stock opaque
  window from the same build.
- **Edge highlight**: the `:root[data-glass="on"] #root::after` rule in
  `packages/desktop/src/renderer/styles.css`.
- **Reply pane**: the `[data-slot="session-turn-assistant-content"]` rules in the same file
  (0.34 black on dark schemes, 0.55 white on light ones).

Boot, error and onboarding screens paint their own full-window background, so they stay opaque;
glass applies to the app shell.

## Safety and privacy

- The patch contains no API keys, tokens, passwords, credentials, or local configuration.
- It adds no telemetry, analytics, or network requests.
- It changes colours and window options only; session data, server traffic and permissions are
  untouched.

## Compatibility

This is a patch, not a fork. It is pinned to OpenCode Desktop 2.4.3 because it changes main-process
window creation and renderer internals. A later upstream release may need the patch adapted.

## License

MIT. See [LICENSE](LICENSE). OpenCode is © opencode and contributors and is licensed under the MIT
License; see [LICENSE-OPENCODE](LICENSE-OPENCODE) and [NOTICE](NOTICE). This project is unofficial
and is not affiliated with OpenCode.
