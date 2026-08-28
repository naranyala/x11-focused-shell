# X11 Focused Shell

X11 Focused Shell is a Quickshell-first desktop shell for X11. It provides a
compact top panel, an application dock, workspaces, system status, media
controls, notifications, and a quick-settings popup.

The visual direction is inspired by Noctalia and DankMaterialShell, but the
implementation is intentionally small and reloadable. Quickshell owns the
shell windows, screen lifecycle, QML state, and process integration. The GTK
implementation is retained as a fallback prototype and is not the primary
runtime.

## Project Status

The Quickshell implementation is functional on the current Artix Linux X11
session. It has been statically linted and launched successfully against a
live X11 display.

The project is an X11 shell, not a window manager. It must be started after an
X11 window manager. It does not manage tiling, window placement, decorations,
or desktop composition.

Current limitations are documented in [Known Limitations](#known-limitations).

## Features

- Quickshell `PanelWindow` on every connected monitor.
- Top-edge panel space reservation using `exclusiveZone`.
- Launcher button using `rofi` when installed.
- Five workspace buttons using `bspc`, `wmctrl`, or `xdotool`.
- Active-window title, clock, network, volume, and battery status.
- Dedicated bottom task-manager panel on the first monitor.
- Pinned app launchers that remain visible when the app is closed.
- EWMH open-window discovery through the X11 `xprop` utility.
- Optional standalone XCB/EWMH bridge for JSON-lines window snapshots and actions.
- Active-window highlighting in the app dock.
- Existing-window activation through `wmctrl` or `xdotool`.
- Quickshell MPRIS media-player integration.
- Quickshell notification server and tracked notification count.
- Quick-settings popup for network, Bluetooth, mute, volume, brightness, media,
  lock, logout, and live appearance-style selection.
- Live QML reload through Quickshell.
- User-local installation with no root access required by the installer.

## Requirements

### Runtime Requirements

| Requirement | Why it is needed | Current status |
| --- | --- | --- |
| Quickshell 0.3.1 or newer | Loads and owns the QML shell | Installed |
| Qt 6 and QtQuick modules | Used by Quickshell and the UI | Installed with Quickshell |
| X11 display | Provides the shell display backend | `DISPLAY=:0` available |
| X11 window manager | Manages normal application windows | Openbox is running |
| `xprop` | Reads EWMH windows and active-window state | Installed |
| XCB development libraries | Builds the optional native bridge | Installed |

The app dock requires an X11 window manager that publishes the EWMH properties
`_NET_CLIENT_LIST` and `_NET_ACTIVE_WINDOW`. The installer checks for the
window-manager support property `_NET_SUPPORTING_WM_CHECK` when a display is
available.

### Optional Integrations

Missing optional commands only disable their associated feature. They do not
prevent Quickshell from starting.

| Feature | Command | Behavior when missing | Current status |
| --- | --- | --- | --- |
| Native X11 task adapter | `x11-focused-bridge` | Uses the `xprop` fallback | Buildable from source |
| App launcher | `rofi` | Launcher button does nothing | Installed |
| Window activation | `wmctrl` or `xdotool` | Dock can display windows but cannot activate them | `xdotool` installed |
| Workspace switching | `bspc`, `wmctrl`, or `xdotool` | Workspace buttons do nothing | `xdotool` installed |
| Active-window title | `xdotool` or `xprop` | Panel title falls back to `Desktop` | Installed |
| Audio status and control | `pactl` | Volume shows `--` and controls do nothing | Installed |
| Network status and Wi-Fi toggle | `nmcli` | Network status falls back to `Network` | Installed |
| Media fallback | `playerctl` | Quickshell MPRIS remains primary; fallback is unavailable | Installed |
| Brightness control | `brightnessctl` | Brightness control does nothing | Installed |
| Bluetooth toggle | `bluetoothctl` | Bluetooth tile does nothing | Missing |
| Terminal pinned app | `x-terminal-emulator` or `qterminal` | Terminal pin cannot launch | `qterminal` installed |
| Screen locking | `i3lock`, `slock`, or `xscreensaver-command` | Lock tile does nothing | Not checked |

On Artix or Arch, install the core packages with:

```sh
sudo pacman -S quickshell xorg-xprop
```

Install the remaining missing optional integration with:

```sh
sudo pacman -S bluez-utils
```

The project does not install packages automatically. Package names vary on
other distributions.

### Development Tools

| Tool | Purpose | Required to run the shell |
| --- | --- | --- |
| `qmllint` | Static QML validation | No |
| `python3` | Validates and runs the GTK fallback | No for Quickshell |
| `make` | Optional command wrappers | No |
| `cc`, `pkg-config`, XCB libraries | Builds the optional X11 bridge | No |

The current environment has `qmllint`, `python3`, GNU Make, and the XCB bridge
toolchain.

## Installation

Run these commands from the project directory:

```sh
cd ~/Projects/x11-focused-shell
./install.sh check
./install.sh install
```

The installer performs the following actions:

- Checks the hard runtime requirements.
- Reports optional integrations and development tools.
- Runs `qmllint` when available.
- Runs Python compilation when `python3` is available.
- Installs the QML files under the Quickshell user configuration directory.
- Installs the example configuration file.
- Builds and installs the optional X11 bridge when its toolchain is available.
- Installs an X11-session autostart desktop entry.

The default installation locations are:

```text
${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/x11-focused-shell/
${XDG_CONFIG_HOME:-$HOME/.config}/autostart/x11-focused-shell.desktop
${XDG_CONFIG_HOME:-$HOME/.config}/x11-focused-shell/config.example.json
${HOME}/.local/bin/x11-focused-bridge
```

Use a configuration-only installation when testing manually:

```sh
./install.sh install --no-autostart
```

Remove installed files with:

```sh
./install.sh uninstall
```

The installer is user-local and does not require `sudo`. It does not remove
the project directory, install system files, modify the window manager, or
install operating-system packages.

### Make Wrappers

`Makefile` is optional. If GNU Make is installed, these commands delegate to
`install.sh`:

```sh
make check
make install
make uninstall
```

The `run` target starts the development configuration directly:

```sh
make run
```

## Running

Run the project directly without installing it:

```sh
cd ~/Projects/x11-focused-shell
quickshell --no-duplicate --path .
```

Run the installed configuration by its Quickshell name:

```sh
quickshell --no-duplicate --config x11-focused-shell
```

Use `Ctrl+C` in the foreground terminal to stop the development instance.
The `--no-duplicate` flag prevents starting a second instance of the same
configuration.

The autostart entry runs this command after the X11 session starts:

```sh
quickshell --no-duplicate --config x11-focused-shell
```

## User Interface

### Top Panel

Every monitor receives a top `PanelWindow`. The panel is transparent outside
its rounded surface and reserves `Theme.panelHeight` pixels at the top of the
screen.

The panel contains, from left to right:

- `L`: launcher button that calls `Services.launchLauncher()`.
- Five workspace buttons labelled `1` through `5`.
- The active-window title.
- Network status.
- Volume status and an `M` suffix when muted.
- Battery percentage, or `--` when no battery is detected.
- Current time button in `ddd  HH:mm` format.

The workspace buttons currently use a fixed five-button layout. Button `1` is
visually emphasized, but actual current-workspace detection is not implemented
yet.

Clicking the time opens the quick-settings popup anchored below the panel.

### Bottom Task Panel

`components/BottomPanel.qml` is a separate Quickshell `PanelWindow` anchored to
the bottom edge of the first Quickshell screen. It reserves bottom-edge space
with `exclusiveZone` and does not compete with the top panel.

The bottom panel contains:

- A `TASKS` label.
- The shared app dock from `components/AppDock.qml`.
- Pinned, open, and active app entries from `services/AppService.qml`.
- A count of the app entries currently displayed.

Only the first screen displays this global task panel. This avoids showing the
same X11 client list independently on every monitor. The top panel remains
available on every monitor for per-screen status and quick settings.

### App Dock

The app dock is implemented by `services/AppService.qml`,
`components/AppDock.qml`, and `components/AppButton.qml`.

Every 1.5 seconds, `services/AppService.qml` runs an X11 scan. It prefers the
standalone bridge and falls back to `xprop`. Both paths read:

- `_NET_ACTIVE_WINDOW` for the active window ID.
- `_NET_CLIENT_LIST` for managed client windows.
- `_NET_WM_WINDOW_TYPE` to exclude desktop, dock, notification, tooltip, menu,
  and splash windows.
- `_NET_WM_STATE` to exclude windows marked `SKIP_TASKBAR`.
- `WM_CLASS` as the application identity.
- `_NET_WM_NAME` as the tooltip/window title.

Pinned apps appear first. If a pinned app has a matching open window, its button
gets an open indicator and activates that window when clicked. If it has no open
window, clicking it launches its configured command.

Open windows that do not match a pinned app are appended as individual buttons.
The active window receives the accent background. Pinned apps use a small
bottom marker to distinguish pinned, open, and active states.

Matching is case-insensitive substring matching against `WM_CLASS`. Window
grouping is therefore only as accurate as the configured `match` value.

Window activation uses this order:

1. `wmctrl -ia WINDOW_ID`
2. `xdotool windowactivate --sync WINDOW_ID`
3. No action if neither command exists.

The app dock currently displays text initials rather than resolving desktop-file
icons. It is intentionally independent of a specific desktop environment.

### Quick Settings

`components/ControlCenter.qml` is a `PopupWindow` child of each panel, although it is
opened from the panel where the user clicks the time button.

The popup contains:

- Wi-Fi tile using `nmcli radio wifi on/off`.
- Bluetooth tile using `bluetoothctl power toggle`.
- Sound tile using `pactl set-sink-mute @DEFAULT_SINK@ toggle`.
- Lock tile using `i3lock`, `slock`, or `xscreensaver-command`.
- Volume slider using `pactl`.
- Brightness slider using `brightnessctl`.
- Previous, play/pause, and next media buttons.
- Current media title from Quickshell MPRIS when available.
- Notification count or the latest notification summary.
- Logout button using `bspc`, `i3-msg`, or a user-session termination fallback.

The popup closes through its close button or the `closeRequested` signal.

## Architecture

The root QML file is deliberately small:

```text
shell.qml
  Scope
    Variants over Quickshell.screens
      components/Panel.qml per screen
        components/ControlCenter.qml on demand
      components/BottomPanel.qml on the first screen
services/
  Services.qml
  AppService.qml
  Config.qml
c-bridge/
  src/main.c
  Makefile
theme/
  Theme.qml
```

Shared singleton state is kept outside visual components. UI components call
service functions instead of embedding command adapters throughout the layout.

Quickshell APIs are preferred when available:

- `PanelWindow` owns reserved top bars.
- `PopupWindow` owns the quick-settings surface.
- `Variants` tracks monitor lifecycle.
- `Process` runs repeatable status queries.
- `Quickshell.execDetached()` runs user actions with argument-separated command
  arrays.
- `Mpris` provides media-player state and controls.
- `NotificationServer` provides notification tracking.

X11-specific behavior remains adapter-backed because Quickshell 0.3.1 does not
provide a generic X11 task-list model. `services/AppService.qml` prefers the
standalone `c-bridge` binary and falls back to its existing `xprop` scanner.

## File Reference

### `shell.qml`

Creates the root `Scope` and one `Panel` variant for every connected screen.
It contains no service logic or visual layout.

### `components/Panel.qml`

Defines the per-screen `PanelWindow`, top anchors, reserved space, panel layout,
status labels, clock button, and quick-settings popup.

### `components/BottomPanel.qml`

Defines the separate bottom `PanelWindow` for the global task manager. It is
visible only for the first Quickshell screen and hosts the shared app dock.

### `services/Services.qml`

Defines the shared singleton for:

- Active title polling.
- Volume and mute polling.
- Network polling.
- Battery polling.
- Clock formatting.
- MPRIS player selection.
- Notification-server registration and tracking.
- Launcher, workspace, Wi-Fi, Bluetooth, sound, brightness, lock, logout, and
  media actions.

Status commands are refreshed every two seconds.

### `services/AppService.qml`

Defines the app-dock singleton. It owns EWMH snapshot parsing, window filtering,
matching, active-state calculation, app-list construction, and window activation
or launching. Pinned app data comes from `services/Config.qml`.

### `services/Config.qml`

Loads `${XDG_CONFIG_HOME:-$HOME/.config}/x11-focused-shell/config.json` with
Quickshell `FileView`. Missing or invalid files use built-in defaults. Changes
are watched and applied without changing the installed QML files.

### `c-bridge/`

Contains a standalone C/XCB adapter. `snapshot` emits one JSON object per line
for the active window and filtered EWMH clients. `activate WINDOW_ID` and
`close WINDOW_ID` send EWMH client messages without interpolating window IDs into
shell commands. The bridge is optional; `xprop` remains the source-tree fallback.

### `components/AppDock.qml`

Displays the shared app list in a clipped horizontal row. It is visible only on
the bottom task panel.

### `components/AppButton.qml`

Renders one dock entry, including label, open border, active background, pinned
marker, tooltip, and click behavior.

### `components/ControlCenter.qml`

Defines the quick-settings popup content and forwards UI actions to
`services/Services.qml`.

### `components/ActionButton.qml`

Reusable text button with hover styling and an optional tooltip.

### `components/ToggleTile.qml`

Reusable two-state tile used by the quick-settings grid.

### `theme/Theme.qml`

Shared singleton containing selectable color palettes, panel geometry, corner
radii, and spacing constants. The default style is `violet`.

### `install.sh`

User-local installer and dependency checker. It supports `check`, `install`,
`uninstall`, and `--no-autostart`.

### `x11-focused-shell.desktop`

XDG autostart entry that launches the installed Quickshell configuration by
name. It is not a window-manager configuration.

### `config.example.json`

Example configuration for the Quickshell runtime. Copy it to the user config
path as `config.json` to customize the theme and pinned apps.

### `x11_focused_shell.py`

Legacy GTK3 fallback. It provides an older panel and control-center
implementation using GTK, GDK, GLib, and desktop command utilities. It is not
installed or started by the Quickshell installer.

The fallback reads its optional configuration from:

```text
${XDG_CONFIG_HOME:-$HOME/.config}/x11-focused-shell/config.json
```

### `.gitignore`

Ignores the local Quickshell editor metadata file `.qmlls.ini` and Python
`__pycache__/` output.

### `Makefile`

Provides optional wrappers around `install.sh` and the direct Quickshell run
command. It is not required for installation or execution.

## Configuration

### Pinned Apps

Copy `config.example.json` to the user config path, then edit its `pinned_apps`
array:

```sh
install -Dm644 config.example.json \
  "${XDG_CONFIG_HOME:-$HOME/.config}/x11-focused-shell/config.json"
```

```json
{
  "theme": "violet",
  "pinned_apps": [
    { "id": "firefox", "label": "Firefox", "match": "firefox", "icon": "F", "command": ["firefox"] }
  ]
}
```

Each entry has these fields:

| Field | Meaning |
| --- | --- |
| `id` | Stable internal identifier |
| `label` | Text shown in the dock |
| `match` | Case-insensitive substring matched against `WM_CLASS` |
| `icon` | Text initial currently shown in the dock |
| `command` | Argument-separated command launched when no window is open |

The terminal entry automatically selects the first available command from
`x-terminal-emulator`, `qterminal`, and `lxterminal`.

### Theme

The quick-settings popup includes an `APPEARANCE` section. Selecting a style
updates the current shell immediately:

| Profile | Visual direction | Geometry |
| --- | --- | --- |
| `violet` | Dark plum with lavender accents | Medium panel, rounded surfaces |
| `graphite` | Neutral graphite with muted teal | Slightly shorter, tighter corners |
| `ocean` | Deep blue with sky-blue accents | Taller panel, generous rounding |
| `rose` | Warm plum with pink accents | Large rounded surfaces |
| `highContrast` | Black, white, and yellow | Thick borders, compact corners |

The selected startup profile is read from the JSON `theme` field:

```json
{ "theme": "ocean" }
```

The available profile names are listed in `availableProfiles`. Each profile
defines the palette plus panel height, panel margin, panel radius, button radius,
tile radius, drawer radius, border width, and quick-settings dimensions.

The active `violet` profile currently exposes these values:

| Property | Current value |
| --- | --- |
| `background` | `#15131a` |
| `surface` | `#211e28` |
| `surfaceRaised` | `#2c2835` |
| `outline` | `#45404f` |
| `accent` | `#d8b9ff` |
| `accentStrong` | `#b98cff` |
| `text` | `#f0eaf5` |
| `muted` | `#ada5b6` |
| `danger` | `#ffb4ab` |
| `panelHeight` | `44` |
| `radius` | `15` |
| `gap` | `10` |

The current panel uses `panelHeight` for both the visual window height and the
reserved EWMH zone.

### Example JSON

The supported fields are `theme` and `pinned_apps`. Each pinned app supports
`id`, `label`, `match`, `icon`, and an argument-separated `command` array.
Invalid JSON or invalid app entries are ignored in favor of defaults.

## Validation and Development

Run the complete project check with:

```sh
./install.sh check
```

Run QML lint directly with:

```sh
qmllint -I . shell.qml components/Panel.qml components/BottomPanel.qml components/ControlCenter.qml services/Config.qml services/Services.qml services/AppService.qml theme/Theme.qml components/ActionButton.qml components/ToggleTile.qml components/AppDock.qml components/AppButton.qml
```

Compile the fallback directly with:

```sh
python3 -m py_compile x11_focused_shell.py
```

make -C c-bridge check
```

Start the shell in the foreground during development:

```sh
quickshell --no-duplicate --path .
```

Quickshell watches the local QML configuration and reloads it while editing.
The installed copy does not update automatically when source files change;
rerun `./install.sh install` after changes intended for the installed config.

For QML editor tooling, Quickshell can use a local `.qmlls.ini`. The file is
ignored because it is installation-specific.

## Troubleshooting

### `No PanelWindow backend loaded`

The process was started without a usable graphical backend. This shell requires
an X11 display for `PanelWindow` creation. Check:

```sh
printf '%s\n' "$DISPLAY"
xprop -root _NET_SUPPORTING_WM_CHECK
```

Do not use `QT_QPA_PLATFORM=offscreen` for a real shell test. It can parse some
QML but cannot create the X11 shell windows.

### The app dock is empty

Check that `xprop` is installed and that the window manager publishes EWMH
client properties:

```sh
xprop -root _NET_CLIENT_LIST _NET_ACTIVE_WINDOW
```

The dock excludes desktop, dock, notification, tooltip, menu, splash, and
`SKIP_TASKBAR` windows by design.

### Dock buttons do not activate windows

Install one of these commands:

```sh
sudo pacman -S xdotool
```

`wmctrl` is also supported where it is available for the target distribution.

### The launcher button does nothing

Install `rofi`, or add a fallback launcher command to `services/Services.qml`.

### Notifications show a registration warning

Only one process can own `org.freedesktop.Notifications`. If another desktop
notification daemon is already running, the shell cannot register its own
notification server. The rest of the shell still loads.

### Autostart does not run

Confirm the installed desktop entry and configuration directory exist:

```sh
ls -l "$HOME/.config/autostart/x11-focused-shell.desktop"
ls -l "$HOME/.config/quickshell/x11-focused-shell/shell.qml"
```

Confirm that the session is X11 and that `quickshell` is on the autostart
process `PATH`.

## Known Limitations

- X11 only. Wayland layer-shell APIs are not used or supported by this design.
- The app dock depends on EWMH properties rather than a native Quickshell X11
  task-list API. The C bridge is optional and `xprop` is retained as a fallback.
- Open windows are matched to pinned apps using `WM_CLASS` substrings.
- Theme profiles are hardcoded in `theme/Theme.qml` and are not persisted.
- JSON configuration currently covers pinned apps and the startup theme only.
- The bottom task panel and app dock are shown only on the first screen.
- Workspace count and active workspace state are currently fixed to five buttons
  with button `1` emphasized.
- Dock icons are text initials, not desktop-file icons.
- Window activation uses the bridge when installed, then `wmctrl` or `xdotool`.
- Bluetooth and launcher controls are optional command integrations.
- The notification server may be unavailable when another daemon owns the
  notification D-Bus name.
- The GTK fallback is separate code and does not share live QML state.
- Quickshell and the installed configuration must be restarted or reinstalled
  when changing non-reloadable installation files.

## Design Rules

- Keep `shell.qml` focused on composition.
- Keep shared state and command adapters in singleton services.
- Keep visual controls in reusable QML components.
- Prefer Quickshell-native APIs before adding external commands.
- Keep X11 and window-manager-specific commands centralized.
- Use argument-separated command arrays for external commands.
- Do not run multiple panels that reserve the same screen edge.
- Start the shell after the window manager.

## Next Development Slices

The next improvements should be isolated and validated one at a time:

- Add bridge `watch` mode and event-driven window updates.
- Add robust window grouping, urgency, workspace, close, and task-menu behavior.
- Resolve desktop-file application icons instead of text initials.
- Add a native Quickshell system-tray surface.
- Add actual current-workspace detection for supported window managers.
- Add notification history and dismissal controls.
- Improve app grouping for multiple windows and multiple `WM_CLASS` values.
- Add a native or more complete X11 active-window adapter.

## References

- Quickshell documentation: <https://quickshell.org/docs/v0.3.1/>
- Quickshell examples: <https://git.outfoxxed.me/outfoxxed/quickshell-examples>
- EWMH specification: <https://specifications.freedesktop.org/wm-spec/latest/>
