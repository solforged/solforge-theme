# solforge-theme

Dark and light desktop themes built from a single Python token table, paired
with 3840×2160 orthographic wireframe wallpapers and a small desktop shell for
Hyprland on NixOS.

Two families are included:

- **Solforge** — warm oxblood, dark sheet or parchment, gold, and muted red,
  anchored to [solforged.io](https://solforged.io).
- **Orrery** *(trial)* — midnight blue and vellum with gold and steel-blue
  accents, adapted from Tessera's archived v1 theme.

| Solforge Dark | Solforge Light |
| --- | --- |
| ![Solforge Dark](previews/solforge-dark.png) | ![Solforge Light](previews/solforge-light.png) |

| Orrery Dark | Orrery Light |
| --- | --- |
| ![Orrery Dark](previews/orrery-dark.png) | ![Orrery Light](previews/orrery-light.png) |

## Palettes

Each variant is defined once in `generate.py` under `FAMILIES`. `generate.py`
enforces WCAG 2.1 contrast thresholds on every run:

- Primary foreground on background: at least 7:1 (13.9:1 to 15.7:1 across the
  four variants).
- Foreground on selection and every syntax/ANSI accent (ANSI 1–6 and 9–14) on
  every surface (`bg`, `bg_alt`, `bg_hl`, `chrome`, `widget`, `sel`, and diff
  backgrounds): at least 4.5:1.
- `muted` (ANSI 8) on chrome and editor surfaces: at least 4.5:1, so terminals
  enforcing a 4.5:1 minimum contrast keep it rather than substituting black or
  white.
- Background ink on solid accent badges (cursor, incremental search, status
  tags): at least 4.5:1.
- Dux Shell text roles (`surfaceText`, `surfaceVariantText`, `outline`,
  `primary`, `error`, `warning`, and others) on `surface`, the surface
  containers, `surfaceVariant`, `selectedContainer`, and `softPrimaryContainer`,
  plus its filled pairs (`primaryText` on `primary` and the two container
  on-colors): at least 4.5:1.

Background-side ANSI anchors (`ansi0`, plus `ansi15` in light mode) stay lower
contrast by design so terminal blacks and dim grays remain muted. In light
mode, bright ANSI colors (9–14) are darker and higher contrast than 1–6.

| Role | Solforge Dark | Solforge Light | Orrery Dark | Orrery Light |
| --- | --- | --- | --- | --- |
| `background` | `#130807` | `#f6f1e6` | `#0e121a` | `#f8f5ee` |
| `foreground` | `#ece1ce` | `#2a2120` | `#e6e1d6` | `#1f1b15` |
| `accent` | `#dfb15a` | `#765411` | `#d8aa55` | `#80560a` |
| `rubric` | `#de8a70` | `#863f3d` | `#d97a6b` | `#9e3426` |
| `selection` | `#441c16` | `#e9d4c6` | `#1f2c43` | `#e2d8c2` |

## Generated outputs

| Target | Path | Notes |
| --- | --- | --- |
| Palettes | `palettes/<family>-{dark,light}.toml` | Flat palette tokens (including Hyprland border gradients) for NixOS/Home Manager modules (Hyprland, Ghostty, imv, Zathura). |
| Wallpapers | `wallpapers/<family>-{dark,light}/` | Five 4K PNG plates (`1-fucina.png` through `5-oculus.png`). |
| Neovim | `nvim/colors/<family>.lua` | Holds both variants; `vim.o.background` selects dark or light. |
| Obsidian | `obsidian/<family>/` | `theme.css` and `manifest.json` sharing the layout in `obsidian.py`. Supports Obsidian's accent picker via HSL `--accent-h/s/l`. |
| omp | `omp/<family>-{dark,light}.json` | oh-my-pi theme JSON with a matching `terminal` block. Tern reads these too, for its whole window. |
| Dux Shell | `dux/<family>.json` | Custom theme with `dark` and `light` objects in Dux's format. Surface tiers are raw palette keys, so Dux must pin its host, card, chip, and nested surfaces to them. Text roles clear 4.5:1 on each. |
| GTK 3 | `gtk/<family>-{dark,light}.css` | Goes at the end of adw-gtk3's `gtk-3.0/gtk.css`, one theme per mode, so a new `gtk-theme` switches open apps. Brave follows it with Settings → Appearance → Use GTK. |
| GTK 4 | `gtk/<family>.css` | For `~/.config/gtk-4.0/gtk.css`. Holds both modes, so open apps switch with `color-scheme`. |
| KDE apps | `kde/<family>-{dark,light}.colors` | For `~/.config/kdeglobals`, which KDE apps read when they start, outside Plasma too. |
| hyprlock | `hyprlock/<family>-{dark,light}.conf` | Lock screen in the shell's style, sized for a 4K panel. Set `$wallpaper`, then `source` it. |
| Solforge Shell | `shell/palettes.json` | Color roles for all four themes. Every text role clears 4.5:1 on the sheet and on a selected row. |
| Previews | `previews/<family>-{dark,light}.png` | 2560×1440 mock desktop over plate 1 (`fucina`). |

### Installing

On NixOS and macOS, consume this repository as a flake input (`flake = false`)
and read `palettes/`, `wallpapers/`, `nvim/`, `omp/`, `gtk/`, `kde/`, `hyprlock/`, and `dux/` directly (or
import `drawings.py` and `generate.py` to render custom wallpaper resolutions).

For manual symlinks:

```sh
# Neovim
ln -s ~/src/solforge-theme/nvim/colors/solforge.lua ~/.config/nvim/colors/

# Obsidian
ln -s ~/src/solforge-theme/obsidian/solforge <vault>/.obsidian/themes/Solforge

# omp, and Tern through it
ln -s ~/src/solforge-theme/omp/solforge-*.json ~/.omp/agent/themes/
```

Replace `solforge` with `orrery` to try Orrery.

## Wallpapers

`drawings.py` builds five 3840×2160 SVG plates rendered to PNG inside each
`wallpapers/<slug>/` directory:

| Plate | File | Subject |
| --- | --- | --- |
| `TAV. 0` | `1-fucina.png` | Star forge over a solar pole; plan and vane elevation |
| `TAV. I` | `2-specchio.png` | Burning mirror on a worm-driven mount; parabola, anvil, gnomon, and sun-path studies |
| `TAV. II` | `3-orologio.png` | Weight-driven clock train with anchor escapement; enlarged teeth, lantern pinion, and verge and foliot |
| `TAV. XXVI` | `4-vacui.png` | Hollow rhombicuboctahedron after Pacioli's *De divina proportione*; six smaller solids, golden spiral, and unfolded cube |
| `TAV. III` | `5-oculus.png` | Eye in section; camera obscura, visual pyramid, and escape-wheel iris |

The gridded sheet bleeds edge-to-edge with no outer border so it does not clip
against desktop bars, docks, or 16:10 and MacBook Pro crops. Labels and the
plate footer sit inside the central horizontal band (`x` within `300..3560`) and
above the bottom dock, and strokes are scaled (`1.2px` floor) to stay legible
on 4K displays at 1.25× scaling.

Labels render in **Ioskeley Mono Term** (falling back to **Ioskeley Mono** and
`monospace`). To change the monospace font, update `FONT` in `drawings.py`,
`--font-monospace-theme` in `obsidian.py`, and `fontDirectories` in `flake.nix`,
then regenerate.

## Shell

`shell/` is a [Quickshell](https://quickshell.org) desktop shell drawn like an
annotated plate: a bar, a system panel laid out as a title block, a Tailscale and
Mullvad sheet, a menu, a calendar with media controls, notifications, a ruler for
volume and brightness, the clipboard history, screenshots and recordings, and the
wallpaper. It needs Hyprland started through UWSM.

```sh
nix run ~/src/solforge-theme                       # Start it
nix run ~/src/solforge-theme -- ipc call menu toggle
nix run ~/src/solforge-theme -- ipc call panel toggle
nix run ~/src/solforge-theme -- ipc call panel open network  # Or bluetooth, audio, nix
nix run ~/src/solforge-theme -- ipc call tailscale toggle
nix run ~/src/solforge-theme -- ipc call tailscale mullvad   # Toggle Mullvad / exit node
nix run ~/src/solforge-theme -- ipc call tailscale connect   # Connect or disconnect
nix run ~/src/solforge-theme -- ipc call notices toggle
nix run ~/src/solforge-theme -- ipc call day toggle     # Calendar and media
nix run ~/src/solforge-theme -- ipc call power toggle   # Lock, suspend, restart, ...
nix run ~/src/solforge-theme -- ipc call style toggle   # Theme, wallpaper, night light
nix run ~/src/solforge-theme -- ipc call capture toggle # Screenshots, text, colors, video
nix run ~/src/solforge-theme -- ipc call capture take region   # Or screen, text, color
nix run ~/src/solforge-theme -- ipc call capture record region # Or screen, sound; then stop
nix run ~/src/solforge-theme -- ipc call clipboard toggle
nix run ~/src/solforge-theme -- ipc call keys toggle    # Keyboard shortcuts
nix run ~/src/solforge-theme -- ipc call awake toggle   # Hold off the idle lock
nix run ~/src/solforge-theme -- ipc call wallpaper next
nix run ~/src/solforge-theme -- ipc call media toggle   # Or next, previous
nix run ~/src/solforge-theme -- ipc call brightness change 5   # Or -5
nix run ~/src/solforge-theme -- ipc call theme toggle   # Switch light and dark
nix run ~/src/solforge-theme -- ipc call theme pick orrery     # Or solforge
nix run ~/src/solforge-theme -- ipc call nightlight toggle
```

The menu searches apps, actions, and the settings written in `repo`. Best matches
come first, then the apps you opened last; settings always come after apps and
actions. Enter opens a setting at its line. Restarting, shutting down, and logging
out ask for a second Enter.

The style menu shows what each theme and wallpaper looks like before you pick it. The
picks last; night light ends with the shell.

In the capture menu, a region is what you drag over, or the window you click. Pictures
go to `~/Pictures/screenshots` and the clipboard, videos to `~/Videos/recordings`. A
click on the notice opens them. While it records, the bar says so, and a click there
stops it. Recording with sound takes what the speakers play, never the microphone. Text
is read as English.

In the bar, the clock opens the calendar, the wireframe network, Bluetooth, and volume
icons open the Control Center directly to those views (scroll on volume steps it, right
click mutes), any status words open the Control Center overview, the Tailscale word
opens its exit-node sheet (right click toggles Mullvad or the last exit node on demand),
and a tray icon opens that app's own menu; Left and Right go to the next app's. Tray
icons are drawn in one color, so they show on a light bar too. What is playing appears
beside the clock, and a click pauses it. It leaves the bar five minutes after it stops.

In the Control Center, the Generation/Revision header drills into the full NixOS view
(`a` rebuild, `b` roll back, `c` open config), Network/Bluetooth/Audio drill into inline
pickers with terminal TUI escape hatches (`nmtui`, `bluetui`, `wiremix`), Volume and
Brightness use interactive rulers, and Restart/Shut down confirm on a second click or
Enter. Use arrows to move across sections and step focused rulers, and Escape or Left to
go back from a drill-in.

In the Tailscale sheet, Space toggles Mullvad (or the last chosen exit node), R
refreshes status, and picking an exit location switches directly to it or turns it off.
Toggling without sudo requires `tailscale set --operator=$USER`.

In the calendar, Left, Right, and the wheel change the month, Home goes back to this
one, and Space plays or pauses.

Notifications pop up for six seconds, or as long as the app asks. Urgent ones stay
until you deal with them. Click opens one and right click dismisses it; the rest wait
in a list until the shell stops. Only one program can receive notifications, so
start this shell before any other that does. If it stops, the other takes over.

The clipboard history keeps the last 100 texts and pictures for up to 14 days, as files
only you can read in `~/.cache/solforge-shell/clipboard`. Whatever a password manager
marks as sensitive is left out.

Brightness is the monitor's own, set over its cable with DDC/CI, so the monitor has to
support that and `/dev/i2c-*` has to be writable for you.

To use keys, bind them to the Hyprland globals `solforge:menu`, `solforge:power`,
`solforge:style`, `solforge:capture`, `solforge:clipboard`, `solforge:keys`,
`solforge:panel`, `solforge:tailscale`, `solforge:notices`, and `solforge:day`, or to the
commands above. `solforge:capture-region`, `-screen`, `-text`, and `-color` capture right
away, and `solforge:record` starts and stops a recording. The list of shortcuts shows the
bindings that have a description.

The rules it is drawn by:

- One sheet. Space and hairlines separate things, not boxes inside boxes.
- Quiet until it matters. At rest the right bar shows only the quiet wireframe
  network, Bluetooth, and volume icons; words appear only for alerts, attention
  states, or pending Nix edits.
- Each color has one job. Gold marks where you are, red means something failed or
  is urgent, and everything else is ink or dim ink. Red is always named in words too.
- State what is known. A fact that cannot be read shows as `—`, and long text
  wraps instead of being cut.

It uses Berkeley Mono when `Berkeley Mono Variable` is installed and Ioskeley
Mono Term otherwise, and follows the desktop's `color-scheme` preference.

Settings are optional and live in `~/.config/solforge-shell/config.json`:

| Key | Default | Meaning |
| --- | --- | --- |
| `family` | `"solforge"` | `"solforge"` or `"orrery"`, until you pick one in the style menu |
| `repo` | `"~/src/nix-config"` | Checkout compared with the running system |
| `terminal` | `["tern", "-e"]` | Prefix that runs a command in a terminal |
| `rebuild` | `["nh", "os", "switch", repo]` | Asks for Enter before it runs |
| `rollback` | `["nh", "os", "rollback"]` | Asks for Enter before it runs |
| `open` | `["tern", repo]` | Opens the config |
| `edit` | `["tern"]` | Opens a setting; gets `FILE:LINE` added |
| `lock` | `["loginctl", "lock-session"]` | Locks the screen |
| `network` | `["nmtui"]` | Terminal network manager opened for deep setup or unsaved Wi-Fi passwords |
| `bluetooth` | `["bluetui"]` | Terminal Bluetooth manager opened for pairing and deep setup |
| `audio` | `["wiremix"]` | Terminal PipeWire mixer opened for per-app audio routing |
| `onTheme` | none | Gets `dark` or `light`, the family, and the wallpaper's place in its list (from 0) added, at the start and after every change, for programs that do not follow by themselves |
| `wallpapers` | none | `{ "solforge": { "dark": [...], "light": [...] }, ... }`, files to choose from in the same order. Without it, another program draws the wallpaper |
| `videoCodec` | `"libx264"` | Any H.264 encoder ffmpeg has, such as `h264_nvenc` on an NVIDIA card |
| `declaredScale` | `0` | Monitor scale the config asks for; a different live scale is marked temporary |

### Login screen

`solforge-greeter` is a [greetd](https://sr.ht/~kennylevinsen/greetd/) login
screen drawn like the lock screen. Run it as the only program of a Hyprland session
at scale 1; it quits once greetd has the session to start. `SOLFORGE_GREETER` names
a JSON file:

| Key | Meaning |
| --- | --- |
| `user` | Who logs in |
| `command`, `environment` | What to start, and `NAME=value` strings for it |
| `family`, `wallpapers` | As in the shell's settings |
| `look` | A file with the theme and wallpaper to show, such as `solforge-dark 2`; without it, plate 0 of `family` in dark |

## Regenerating and checking

Edit `generate.py`, `drawings.py`, or `obsidian.py` rather than the generated
files. The script uses only the Python standard library; rendering PNGs also
requires `rsvg-convert` (`librsvg`) and `magick` (ImageMagick).

`flake.nix` provides Python, `ruff`, `ty`, `librsvg`, `imagemagick`, and
`FONTCONFIG_FILE` configured with Ioskeley Mono Term. Enter it with `direnv allow`
(via `.envrc`) or `nix develop`:

```sh
python3 generate.py --no-wallpapers   # Text ports only (skips PNG rendering)
python3 generate.py                   # All text ports, wallpapers, and previews
python3 generate.py --check           # Contrast gate + drift check on text outputs
ruff check && ty check                # Lint and type check
ruff format                           # Format Python source
```

To run the contrast/drift check, `ruff check`, and `ty check` in a Nix
sandbox:

```sh
nix flake check
```

`generate.py` also accepts `--family <name>` and `--plate <slug>` (repeatable)
plus `--no-previews` and `--no-wallpapers` for fast iteration.
