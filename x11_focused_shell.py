#!/usr/bin/env python3
"""X11 Focused Shell, a small material-inspired X11 desktop shell.

The shell owns presentation. Existing desktop utilities own the actual
system integration, which keeps this project useful across window managers.
"""

import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("Pango", "1.0")
from gi.repository import Gdk, GLib, Gtk, Pango


ROOT = Path(__file__).resolve().parent
DEFAULT_CONFIG = {
    "panel_height": 42,
    "accent": "#d6bcff",
    "surface": "#17151d",
    "surface_high": "#25222d",
    "text": "#eee9f4",
    "muted": "#aaa3b3",
    "terminal": "x-terminal-emulator",
}


def command_exists(name):
    return shutil.which(name) is not None


def run_command(args):
    """Run a desktop command without making shell interpolation possible."""
    try:
        return subprocess.run(
            args,
            check=False,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=2,
        ).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return ""


def launch(args):
    try:
        subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass


def first_command(candidates):
    for candidate in candidates:
        if command_exists(candidate[0]):
            return candidate
    return None


def active_window_title():
    if not command_exists("xprop"):
        return "Desktop"
    window = run_command(["xprop", "-root", "_NET_ACTIVE_WINDOW"])
    match = re.search(r"window id # (0x[0-9a-f]+)", window, re.I)
    if not match:
        return "Desktop"
    title = run_command(["xprop", "-id", match.group(1), "_NET_WM_NAME"])
    match = re.search(r' = "(.*)"', title)
    return match.group(1) if match else "Desktop"


def battery_status():
    supplies = sorted(Path("/sys/class/power_supply").glob("BAT*"))
    if not supplies:
        return "--"
    try:
        capacity = int((supplies[0] / "capacity").read_text().strip())
        state = (supplies[0] / "status").read_text().strip()
        return f"{capacity}%" + (" +" if state == "Charging" else "")
    except (OSError, ValueError):
        return "--"


def volume_status():
    output = run_command(["pactl", "get-sink-volume", "@DEFAULT_SINK@"])
    match = re.search(r"(\d+)%", output)
    if not match:
        return "--"
    muted = " M" if "Mute: yes" in run_command(["pactl", "get-sink-mute", "@DEFAULT_SINK@"]) else ""
    return f"{match.group(1)}%{muted}"


def network_status():
    output = run_command(["nmcli", "-t", "-f", "WIFI", "general"])
    if output.lower() == "enabled":
        return "Wi-Fi"
    if output:
        return "Offline"
    return "Net"


def media_status():
    if not command_exists("playerctl"):
        return "No player"
    title = run_command(["playerctl", "metadata", "--format", "{{ artist }} · {{ title }}"])
    return title or "No media"


def icon_button(icon_name, tooltip, callback):
    button = Gtk.Button()
    button.set_relief(Gtk.ReliefStyle.NONE)
    button.set_tooltip_text(tooltip)
    button.add(Gtk.Image.new_from_icon_name(icon_name, Gtk.IconSize.BUTTON))
    button.connect("clicked", callback)
    return button


class ControlCenter(Gtk.Window):
    def __init__(self, shell, monitor):
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.shell = shell
        self.monitor = monitor
        self.set_name("control-center")
        self.set_decorated(False)
        self.set_resizable(False)
        self.set_keep_above(True)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_default_size(360, 520)
        self.connect("focus-out-event", lambda *_: self.hide())

        outer = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        outer.set_name("drawer")
        outer.set_margin_top(18)
        outer.set_margin_bottom(18)
        outer.set_margin_start(18)
        outer.set_margin_end(18)
        self.add(outer)

        heading = Gtk.Box(spacing=10)
        heading.pack_start(Gtk.Label(label="Quick settings", xalign=0), True, True, 0)
        heading.pack_end(icon_button("window-close-symbolic", "Close", lambda *_: self.hide()), False, False, 0)
        outer.pack_start(heading, False, False, 0)

        quick = Gtk.Grid(column_spacing=8, row_spacing=8)
        self.wifi_button = self.quick_button("network-wireless-symbolic", "Wi-Fi", self.toggle_wifi)
        self.bluetooth_button = self.quick_button("bluetooth-active-symbolic", "Bluetooth", self.toggle_bluetooth)
        self.audio_button = self.quick_button("audio-volume-high-symbolic", "Mute", self.toggle_mute)
        self.lock_button = self.quick_button("system-lock-screen-symbolic", "Lock", self.lock_screen)
        quick.attach(self.wifi_button, 0, 0, 1, 1)
        quick.attach(self.bluetooth_button, 1, 0, 1, 1)
        quick.attach(self.audio_button, 0, 1, 1, 1)
        quick.attach(self.lock_button, 1, 1, 1, 1)
        outer.pack_start(quick, False, False, 0)

        outer.pack_start(self.section_label("Sound"), False, False, 0)
        self.volume = self.scale_row("Volume", self.current_volume(), self.set_volume)
        outer.pack_start(self.volume, False, False, 0)

        outer.pack_start(self.section_label("Display"), False, False, 0)
        self.brightness = self.scale_row("Brightness", self.current_brightness(), self.set_brightness)
        outer.pack_start(self.brightness, False, False, 0)

        outer.pack_start(self.section_label("Media"), False, False, 0)
        media = Gtk.Box(spacing=8)
        media.pack_start(icon_button("media-skip-backward-symbolic", "Previous", lambda *_: launch(["playerctl", "previous"])), False, False, 0)
        media.pack_start(icon_button("media-playback-start-symbolic", "Play / pause", lambda *_: launch(["playerctl", "play-pause"])), False, False, 0)
        media.pack_start(icon_button("media-skip-forward-symbolic", "Next", lambda *_: launch(["playerctl", "next"])), False, False, 0)
        self.media_label = Gtk.Label(label=media_status(), xalign=0)
        self.media_label.set_ellipsize(Pango.EllipsizeMode.END)
        media.pack_start(self.media_label, True, True, 4)
        outer.pack_start(media, False, False, 0)

        self.power = Gtk.Button(label="Log out")
        self.power.set_name("danger-button")
        self.power.connect("clicked", lambda *_: self.logout())
        outer.pack_end(self.power, False, False, 0)

    def quick_button(self, icon, label, callback):
        button = Gtk.Button()
        button.set_name("quick-button")
        content = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=5)
        content.set_margin_top(10)
        content.set_margin_bottom(10)
        content.add(Gtk.Image.new_from_icon_name(icon, Gtk.IconSize.DIALOG))
        content.add(Gtk.Label(label=label))
        button.add(content)
        button.connect("clicked", callback)
        return button

    def section_label(self, text):
        label = Gtk.Label(label=text.upper(), xalign=0)
        label.set_name("section-label")
        return label

    def scale_row(self, label, value, callback):
        row = Gtk.Box(spacing=10)
        row.pack_start(Gtk.Label(label=label, xalign=0), False, False, 0)
        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, 0, 100, 1)
        scale.set_value(value)
        scale.set_draw_value(False)
        scale.connect("value-changed", lambda slider: callback(slider.get_value()))
        row.pack_start(scale, True, True, 0)
        return row

    def current_volume(self):
        match = re.search(r"(\d+)%", run_command(["pactl", "get-sink-volume", "@DEFAULT_SINK@"]))
        return int(match.group(1)) if match else 50

    def current_brightness(self):
        output = run_command(["brightnessctl", "-m"])
        match = re.search(r",(\d+)%", output)
        return int(match.group(1)) if match else 50

    def set_volume(self, value):
        if command_exists("pactl"):
            run_command(["pactl", "set-sink-volume", "@DEFAULT_SINK@", f"{int(value)}%"])

    def set_brightness(self, value):
        if command_exists("brightnessctl"):
            run_command(["brightnessctl", "set", f"{int(value)}%"])

    def toggle_wifi(self, *_):
        if command_exists("nmcli"):
            current = run_command(["nmcli", "radio", "wifi"])
            run_command(["nmcli", "radio", "wifi", "off" if current == "enabled" else "on"])

    def toggle_bluetooth(self, *_):
        if command_exists("bluetoothctl"):
            launch(["bluetoothctl", "power", "toggle"])

    def toggle_mute(self, *_):
        if command_exists("pactl"):
            run_command(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])

    def lock_screen(self, *_):
        command = first_command([["i3lock"], ["slock"], ["xscreensaver-command", "-lock"]])
        if command:
            launch(command)
        self.hide()

    def logout(self):
        wm = first_command([["bspc", "quit"], ["i3-msg", "exit"], ["openbox", "--exit"]])
        if wm:
            launch(wm)
        else:
            run_command(["pkill", "-TERM", "-u", os.environ.get("USER", "")])

    def show_at_monitor(self):
        geometry = self.monitor.get_geometry()
        width = 360
        self.move(geometry.x + geometry.width - width - 14, geometry.y + self.shell.panel_height + 8)
        self.show_all()
        self.present()

    def refresh(self):
        self.media_label.set_text(media_status())
        return True


class Panel(Gtk.Window):
    def __init__(self, shell, monitor, index, is_primary):
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.shell = shell
        self.monitor = monitor
        self.index = index
        self.is_primary = is_primary
        self.set_name("panel-window")
        self.set_decorated(False)
        self.set_resizable(False)
        self.set_type_hint(Gdk.WindowTypeHint.DOCK)
        self.set_keep_above(True)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_accept_focus(False)
        self.set_default_size(monitor.get_geometry().width, shell.panel_height)
        self.connect("map-event", self.on_map)

        surface = Gtk.Box(spacing=7)
        surface.set_name("panel")
        surface.set_margin_start(10)
        surface.set_margin_end(10)
        surface.set_margin_top(5)
        surface.set_margin_bottom(5)
        self.add(surface)

        brand = Gtk.Button(label="L")
        brand.set_name("brand")
        brand.set_tooltip_text("Open application launcher")
        brand.connect("clicked", lambda *_: shell.launcher())
        surface.pack_start(brand, False, False, 0)

        self.workspaces = Gtk.Box(spacing=2)
        surface.pack_start(self.workspaces, False, False, 2)

        self.title = Gtk.Label(label="Desktop", xalign=0)
        self.title.set_name("window-title")
        self.title.set_ellipsize(Pango.EllipsizeMode.END)
        surface.pack_start(self.title, True, True, 14)

        self.network = Gtk.Label(label="Net")
        self.volume = Gtk.Label(label="--")
        self.battery = Gtk.Label(label="--")
        for widget in (self.network, self.volume, self.battery):
            widget.set_name("status-label")
            surface.pack_end(widget, False, False, 5)

        controls = Gtk.Button()
        controls.set_name("control-button")
        controls.set_tooltip_text("Open quick settings")
        controls.add(Gtk.Image.new_from_icon_name("view-grid-symbolic", Gtk.IconSize.BUTTON))
        controls.connect("clicked", lambda *_: shell.toggle_center(index))
        surface.pack_end(controls, False, False, 0)

        self.clock = Gtk.Label()
        self.clock.set_name("clock")
        surface.pack_end(self.clock, False, False, 8)
        GLib.timeout_add_seconds(1, self.refresh)

    def on_map(self, *_):
        geometry = self.monitor.get_geometry()
        self.move(geometry.x, geometry.y)

    def refresh(self):
        now = GLib.DateTime.new_now_local()
        self.clock.set_text(now.format("%a  %H:%M"))
        self.title.set_text(active_window_title())
        self.network.set_text(network_status())
        self.volume.set_text(volume_status())
        self.battery.set_text(battery_status())
        self.update_workspaces()
        return True

    def update_workspaces(self):
        if self.workspaces.get_children():
            return True
        for index in range(1, 6):
            button = Gtk.Button(label=str(index))
            button.set_name("workspace")
            button.set_tooltip_text(f"Desktop {index}")
            button.connect("clicked", lambda _, i=index: self.switch_workspace(i))
            self.workspaces.pack_start(button, False, False, 0)
        self.workspaces.show_all()
        return True

    def switch_workspace(self, index):
        command = first_command([
            ["bspc", "desktop", "-f", f"^{index}"],
            ["wmctrl", "-s", str(index - 1)],
            ["xdotool", "set_desktop", str(index - 1)],
        ])
        if command:
            launch(command)


class X11FocusedShell:
    def __init__(self):
        self.config = self.load_config()
        self.panel_height = int(self.config["panel_height"])
        self.center = {}
        self.panels = []
        self.apply_css()

        screen = Gdk.Screen.get_default()
        primary = screen.get_primary_monitor()
        for index in range(screen.get_n_monitors()):
            monitor = screen.get_monitor(index)
            panel = Panel(self, monitor, index, index == primary)
            self.panels.append(panel)
            if index == primary:
                self.center[index] = ControlCenter(self, monitor)
            panel.show_all()
        GLib.timeout_add_seconds(2, self.refresh_centers)

    def load_config(self):
        config = dict(DEFAULT_CONFIG)
        config_home = Path(os.environ.get("XDG_CONFIG_HOME", str(Path.home() / ".config")))
        path = config_home / "x11-focused-shell" / "config.json"
        try:
            config.update(json.loads(path.read_text()))
        except (OSError, ValueError):
            pass
        return config

    def apply_css(self):
        css = f"""
        * {{ color: {self.config['text']}; font-family: Sans; font-size: 11px; }}
        #panel-window {{ background: transparent; }}
        #panel {{ background: {self.config['surface']}; border: 1px solid #393440; border-radius: 14px; }}
        button {{ background: transparent; border: 0; box-shadow: none; padding: 5px 8px; }}
        button:hover {{ background: {self.config['surface_high']}; }}
        #brand {{ color: {self.config['accent']}; font-weight: bold; font-size: 15px; min-width: 28px; }}
        #workspace {{ color: {self.config['muted']}; min-width: 20px; padding: 4px 7px; }}
        #workspace:hover {{ color: {self.config['text']}; background: {self.config['surface_high']}; border-radius: 8px; }}
        #window-title {{ color: {self.config['muted']}; }}
        #status-label, #clock {{ color: {self.config['muted']}; }}
        #control-button {{ color: {self.config['accent']}; border-radius: 9px; }}
        #control-center {{ background: transparent; }}
        #drawer {{ background: {self.config['surface']}; border: 1px solid #393440; border-radius: 20px; }}
        #drawer label {{ font-size: 12px; }}
        #drawer > box > label {{ font-size: 18px; font-weight: bold; }}
        #quick-button {{ background: {self.config['surface_high']}; border-radius: 14px; min-width: 140px; }}
        #quick-button:hover {{ background: #332e3d; }}
        #section-label {{ color: {self.config['accent']}; font-size: 10px; font-weight: bold; letter-spacing: 1px; }}
        scale trough {{ background: #393440; min-height: 6px; border-radius: 5px; }}
        scale highlight {{ background: {self.config['accent']}; border-radius: 5px; }}
        #danger-button {{ background: #3b2931; border-radius: 10px; color: #ffb4ab; }}
        """
        provider = Gtk.CssProvider()
        provider.load_from_data(css.encode())
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

    def launcher(self):
        command = first_command([["rofi", "-show", "drun"], ["dmenu_run"]])
        if command:
            launch(command)

    def toggle_center(self, index):
        monitor = Gdk.Screen.get_default().get_monitor(index)
        center = self.center.get(index)
        if center is None:
            center = ControlCenter(self, monitor)
            self.center[index] = center
        if center.get_visible():
            center.hide()
        else:
            center.show_at_monitor()

    def refresh_centers(self):
        for center in self.center.values():
            if center.get_visible():
                center.refresh()
        return True


def main():
    if not os.environ.get("DISPLAY"):
        print("x11-focused-shell requires an X11 DISPLAY", file=sys.stderr)
        return 1
    Gtk.init(sys.argv)
    X11FocusedShell()
    Gtk.main()
    return 0


if __name__ == "__main__":
    sys.exit(main())
