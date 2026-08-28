pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications

Singleton {
    id: root

    property string activeTitle: "Desktop"
    property string volume: "--"
    property int volumePercent: 50
    property bool muted: false
    property string network: "Network"
    property string battery: "--"
    property string lastNotification: "No notifications"

    readonly property var player: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
    readonly property int notificationCount: notificationServer.trackedNotifications.values.length
    readonly property string mediaTitle: player ? (player.trackArtist + " · " + player.trackTitle) : "No media"
    readonly property string time: Qt.formatDateTime(clock.date, "ddd  HH:mm")

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    NotificationServer {
        id: notificationServer
        bodySupported: true
        persistenceSupported: true
        onNotification: notification => {
            notification.tracked = true
            root.lastNotification = notification.summary || notification.body || notification.appName
        }
    }

    Process {
        id: titleProcess
        command: ["sh", "-c", "if command -v xdotool >/dev/null 2>&1; then xdotool getactivewindow getwindowname; else printf Desktop; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.activeTitle = text.trim() || "Desktop"
        }
    }

    Process {
        id: volumeProcess
        command: ["sh", "-c", "pactl get-sink-volume @DEFAULT_SINK@; pactl get-sink-mute @DEFAULT_SINK@"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/(\d+)%/)
                root.volumePercent = match ? Number(match[1]) : 50
                root.volume = match ? match[1] + "%" : "--"
                root.muted = text.indexOf("Mute: yes") !== -1
            }
        }
    }

    Process {
        id: networkProcess
        command: ["sh", "-c", "if command -v nmcli >/dev/null 2>&1; then nmcli -t -f WIFI general; else printf Network; fi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.network = text.trim() === "enabled" ? "Wi-Fi" : (text.trim() || "Offline")
        }
    }

    Process {
        id: batteryProcess
        command: ["sh", "-c", "for b in /sys/class/power_supply/BAT*; do if [ -r \"$b/capacity\" ]; then cat \"$b/capacity\"; exit; fi; done; printf -- --"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.battery = text.trim() + (text.trim() === "--" ? "" : "%")
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: {
            titleProcess.running = true
            volumeProcess.running = true
            networkProcess.running = true
            batteryProcess.running = true
        }
    }

    function launch(command) {
        Quickshell.execDetached(command)
    }

    function launchLauncher() {
        launch(["rofi", "-show", "drun"])
    }

    function switchWorkspace(index) {
        launch(["sh", "-c", "if command -v bspc >/dev/null 2>&1; then bspc desktop -f ^" + index + "; elif command -v wmctrl >/dev/null 2>&1; then wmctrl -s " + (index - 1) + "; elif command -v xdotool >/dev/null 2>&1; then xdotool set_desktop " + (index - 1) + "; fi"])
    }

    function toggleWifi() {
        launch(["sh", "-c", "if [ \"$(nmcli radio wifi)\" = enabled ]; then nmcli radio wifi off; else nmcli radio wifi on; fi"])
    }

    function toggleBluetooth() {
        launch(["bluetoothctl", "power", "toggle"])
    }

    function toggleMute() {
        launch(["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"])
        volumeProcess.running = true
    }

    function setVolume(value) {
        launch(["pactl", "set-sink-volume", "@DEFAULT_SINK@", Math.round(value) + "%"])
        root.volumePercent = Math.round(value)
        root.volume = Math.round(value) + "%"
    }

    function setBrightness(value) {
        launch(["brightnessctl", "set", Math.round(value) + "%"])
    }

    function lockScreen() {
        launch(["sh", "-c", "if command -v i3lock >/dev/null 2>&1; then i3lock; elif command -v slock >/dev/null 2>&1; then slock; elif command -v xscreensaver-command >/dev/null 2>&1; then xscreensaver-command -lock; fi"])
    }

    function logout() {
        launch(["sh", "-c", "if command -v bspc >/dev/null 2>&1; then bspc quit; elif command -v i3-msg >/dev/null 2>&1; then i3-msg exit; else pkill -TERM -u \"$USER\"; fi"])
    }

    function previous() {
        if (player && player.canGoPrevious) player.previous()
        else launch(["playerctl", "previous"])
    }

    function togglePlaying() {
        if (player && player.canTogglePlaying) player.togglePlaying()
        else launch(["playerctl", "play-pause"])
    }

    function next() {
        if (player && player.canGoNext) player.next()
        else launch(["playerctl", "next"])
    }
}
