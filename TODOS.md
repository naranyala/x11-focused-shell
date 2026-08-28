# X11 Focused Shell Roadmap

This is the implementation roadmap for the X11-focused-shell project. Work is
ordered by dependency and impact. Every completed item must be validated in the
live X11 session where practical, and every new external dependency must remain
optional unless it is a hard runtime requirement.

## Product Constraints

- X11 only. Wayland support is out of scope for this project.
- Quickshell 0.3.1 is the primary runtime and owns all shell UI and lifecycle.
- The C bridge is a standalone helper, not a Quickshell plugin or private-header
  integration.
- Prefer XCB, XCB-EWMH, and XCB-ICCCM for native X11 work.
- Keep the `xprop` implementation as a functional fallback.
- Do not require root access, shell-interpolated window IDs, or private Quickshell
  headers.
- Keep the GTK/Python implementation as a fallback prototype, not a second
  primary architecture.

## Current Baseline

- [x] Top `PanelWindow` loads on every connected monitor.
- [x] Separate bottom task panel loads on the first monitor.
- [x] Pinned, open, and active applications are shown in the dock.
- [x] Five live theme profiles are available.
- [x] User-local install, uninstall, check, and no-autostart flows exist.
- [x] README documents the current runtime, installer, fallback, and limits.
- [x] Initial baseline is committed as `78efb73`.

## Batch 1: Configuration and Native X11 Slice

This is the first implementation batch. It is intentionally limited to a
vertical slice that can run with or without the compiled helper.

### Configuration

- [x] Add `services/Config.qml` as a JSON-backed Quickshell singleton.
- [x] Load `${XDG_CONFIG_HOME:-$HOME/.config}/x11-focused-shell/config.json`.
- [x] Apply built-in defaults when the file is missing or invalid.
- [x] Watch the user config for changes with `FileView`.
- [x] Move pinned-app definitions out of `AppService.qml`.
- [x] Read the startup theme profile from JSON.
- [x] Make the terminal pin select the first available command from
  `x-terminal-emulator`, `qterminal`, and `lxterminal`.
- [ ] Persist theme changes made from the quick-settings UI.
- [ ] Add configurable palette and panel geometry overrides.

### Fallback and Availability

- [x] Add `xprop` active-title fallback when `xdotool` is unavailable.
- [x] Add explicit unavailable states to Wi-Fi, Bluetooth, audio, brightness,
  launcher, lock, and volume controls.
- [ ] Add a startup diagnostic message/view for display, WM, and integrations.
- [ ] Add a `dmenu_run` launcher fallback.
- [ ] Centralize command availability detection so action and status paths use
  the same result.

### Standalone C/XCB Bridge

- [x] Add `c-bridge/Makefile` using `cc` and `pkg-config` rather than requiring
  CMake or another build system.
- [x] Add XCB/EWMH/ICCCM connection and atom initialization.
- [x] Implement `snapshot` JSON-lines output for active and filtered client
  windows.
- [x] Emit window ID, WM_CLASS, title, desktop, hidden, and urgent fields.
- [x] Implement EWMH `activate WINDOW_ID` without shell interpolation.
- [x] Implement EWMH `close WINDOW_ID` without shell interpolation.
- [x] Keep bridge use optional and retain the QML `xprop` scanner fallback.
- [x] Build and install the bridge automatically when the optional toolchain is
  available.
- [ ] Add bridge unit fixtures for malformed properties and missing atoms.
- [ ] Add bridge `watch` mode using X11 property and structure events.
- [ ] Define and document bridge protocol versioning and error records.
- [ ] Add an optional bridge test target that runs under Xvfb when available.

## Phase 1: Task and Window Model

- [ ] Extract the QML `xprop` parser into `services/X11WindowService.qml`.
- [ ] Define one parsed-window model shared by the C and `xprop` adapters.
- [ ] Make fallback parsing handle escaped quotes, empty titles, missing
  properties, and unusual WM_CLASS values.
- [ ] Consume `_NET_WM_DESKTOP`, `_NET_WM_STATE_HIDDEN`, and
  `_NET_WM_STATE_DEMANDS_ATTENTION` in dock styling and filtering.
- [ ] Group multiple windows belonging to one pinned application.
- [ ] Expose a selectable window list for grouped applications.
- [ ] Add middle-click close behavior when the helper or supported WM command is
  available.
- [ ] Add a right-click task menu only where the X11 capability is present.
- [ ] Resolve desktop-entry/application icons with Quickshell icon components.
- [ ] Add current-workspace detection using generic EWMH, bspwm, and i3
  fallbacks.
- [ ] Make bottom-panel placement configurable by first monitor, every monitor,
  or active-window monitor.
- [ ] Replace polling-only updates with bridge event updates plus polling
  recovery.

## Phase 2: Native Quickshell Integrations

- [ ] Add a native system-tray surface with `Quickshell.Services.SystemTray`.
- [ ] Display tray menus through the available Quickshell D-Bus menu APIs.
- [ ] Replace `pactl` status polling with native Pipewire state where supported.
- [ ] Add native Bluetooth state and device discovery, retaining
  `bluetoothctl` only as an action fallback.
- [ ] Add native UPower battery and charging state.
- [ ] Add low-battery warnings and time estimates when UPower provides them.
- [ ] Add notification history, dismissal, urgency styling, and ownership
  status for `org.freedesktop.Notifications`.
- [ ] Add clipboard history only after selecting and documenting a safe X11
  backend and its privacy implications.

## Phase 3: UI and User Configuration

- [ ] Persist the selected theme profile safely and reload it on startup.
- [ ] Allow palette and geometry overrides through user configuration.
- [ ] Add compact and expanded panel density settings.
- [ ] Add label-free dock mode for narrow screens.
- [ ] Add keyboard navigation and visible focus states to launcher, workspace,
  task, and quick-settings controls.
- [ ] Add configurable top-only, bottom-only, or both-panel layout.
- [ ] Add a safe reload action that does not start a duplicate shell.
- [ ] Replace text initials with desktop-entry or icon-theme icons.
- [ ] Add multiple-window selection UI for grouped tasks.
- [ ] Add responsive desktop and mobile-width behavior within the X11 panel
  model.

## Phase 4: Installer and Distribution

- [ ] Add minimum Quickshell version validation to `install.sh`.
- [ ] Detect the package manager and print distribution-specific suggestions
  without installing packages automatically.
- [ ] Add an option to skip optional integrations.
- [ ] Add a separate development-tooling install mode.
- [ ] Validate the desktop entry with `desktop-file-validate` when available.
- [ ] Add an install manifest so uninstall removes only project-owned files.
- [ ] Add a dry-run mode that prints destinations and commands without changing
  the filesystem.
- [ ] Add XDG-session checks and explain non-X11 autostart behavior.
- [ ] Document package installation for Artix, Arch, Debian, Fedora, and
  openSUSE.
- [ ] Make bridge installation location and PATH behavior explicit in the
  installed desktop entry and troubleshooting docs.

## Phase 5: Testing and Quality

- [ ] Add QML unit tests for pinned-app merging, terminal selection, active
  window selection, grouping, and unknown WM_CLASS values.
- [ ] Add `xprop` parser fixtures for desktop, dock, dialog, hidden, and urgent
  windows.
- [ ] Add bridge protocol fixtures and malformed-property tests.
- [ ] Add isolated installer tests for source install, config-only install,
  autostart install, idempotent reinstall, and uninstall.
- [ ] Add a live X11 smoke test for top and bottom `PanelWindow` instances.
- [ ] Add shell formatting and static checks for `install.sh` and the Python
  fallback.
- [ ] Add CI for QML lint, Python compilation, bridge compilation, installer
  tests, and documentation link checks.
- [ ] Record supported Quickshell versions and test the oldest supported release.
- [x] Run current QML lint, Python compilation, installer check, and live X11
  bridge snapshot validation.

## Phase 6: Documentation and Release

- [x] Keep README synchronized with the first native bridge and JSON config
  slice.
- [ ] Add screenshots or a short recording for each theme and panel arrangement.
- [ ] Add troubleshooting for common Openbox, bspwm, i3, and generic EWMH
  differences.
- [ ] Add a contributor guide covering QML boundaries, service ownership, C
  protocol changes, and live reload testing.
- [ ] Add a changelog before the first tagged release.
- [ ] Define a release checklist covering runtime dependencies, optional bridge
  behavior, fallback behavior, and uninstallation.

## Definition Of Done

- Relevant QML files pass `qmllint`.
- `./install.sh check` passes or clearly reports only optional gaps.
- The shell loads in a live X11 session without new QML warnings.
- Source and installed layouts behave consistently.
- New user-visible behavior is documented in `README.md`.
- New external commands are optional, checked, and centralized in a service.
- The native bridge remains independently buildable and usable without
  Quickshell.
- The `xprop` fallback remains usable when the bridge is absent.
