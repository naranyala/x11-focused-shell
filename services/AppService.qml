pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Match values are compared with WM_CLASS. Change this list to customize the dock.
    property var pinnedApps: [
        { id: "firefox", label: "Firefox", match: "firefox", icon: "F", command: ["firefox"] },
        { id: "files", label: "Files", match: "nautilus", icon: "N", command: ["nautilus"] },
        { id: "terminal", label: "Terminal", match: "qterminal", icon: "T", command: ["x-terminal-emulator"] }
    ]

    property var windows: []
    property var apps: []
    property string activeWindowId: ""

    readonly property string scanCommand: [
        "active=$(xprop -root _NET_ACTIVE_WINDOW 2>/dev/null | sed -n 's/.*# //p');",
        "printf 'A\\t%s\\n' \"$active\";",
        "clients=$(xprop -root _NET_CLIENT_LIST 2>/dev/null | sed -n 's/.*# //p' | tr ',' ' ');",
        "for id in $clients; do",
        "type=$(xprop -id \"$id\" _NET_WM_WINDOW_TYPE 2>/dev/null);",
        "case \"$type\" in *_DESKTOP*|*_DOCK*|*_NOTIFICATION*|*_TOOLTIP*|*_MENU*|*_SPLASH*) continue;; esac;",
        "state=$(xprop -id \"$id\" _NET_WM_STATE 2>/dev/null);",
        "case \"$state\" in *_SKIP_TASKBAR*) continue;; esac;",
        "className=$(xprop -id \"$id\" WM_CLASS 2>/dev/null | cut -d '\"' -f 4);",
        "title=$(xprop -id \"$id\" _NET_WM_NAME 2>/dev/null | cut -d '\"' -f 2);",
        "[ -n \"$className\" ] && printf 'W\\t%s\\t%s\\t%s\\n' \"$id\" \"$className\" \"$title\";",
        "done"
    ].join(" ")

    Process {
        id: scanProcess
        command: ["sh", "-c", root.scanCommand]
        running: true
        stdout: StdioCollector {
            onStreamFinished: root.updateSnapshot(text)
        }
    }

    Timer {
        interval: 1500
        running: true
        repeat: true
        onTriggered: scanProcess.running = true
    }

    function updateSnapshot(snapshot) {
        const discovered = []
        let active = ""

        for (const line of snapshot.trim().split(/\n/)) {
            const fields = line.split("\t")
            if (fields[0] === "A") {
                active = fields[1] || ""
            } else if (fields[0] === "W" && fields.length >= 4) {
                discovered.push({
                    windowId: fields[1],
                    className: fields[2],
                    title: fields.slice(3).join("\t") || fields[2],
                    active: fields[1] === active
                })
            }
        }

        root.activeWindowId = active
        root.windows = discovered
        root.apps = buildAppList(discovered)
    }

    function appMatches(window, app) {
        const match = String(app.match || app.id).toLowerCase()
        return String(window.className).toLowerCase().indexOf(match) !== -1
    }

    function displayLabel(className) {
        const words = String(className).replace(/[_.-]+/g, " ").trim()
        return words ? words.charAt(0).toUpperCase() + words.slice(1) : "App"
    }

    function buildAppList(discovered) {
        const result = []

        for (const pinned of root.pinnedApps) {
            const matches = discovered.filter(window => appMatches(window, pinned))
            const active = matches.some(window => window.active)
            result.push({
                id: pinned.id,
                label: pinned.label,
                icon: pinned.icon || pinned.label.charAt(0).toUpperCase(),
                command: pinned.command,
                windowId: matches.length > 0 ? matches[0].windowId : "",
                title: matches.length > 0 ? matches[0].title : "Launch " + pinned.label,
                open: matches.length > 0,
                active: active,
                pinned: true,
                windowCount: matches.length
            })
        }

        for (const window of discovered) {
            if (root.pinnedApps.some(pinned => appMatches(window, pinned))) continue
            const label = displayLabel(window.className)
            result.push({
                id: "window-" + window.windowId,
                label: label,
                icon: label.charAt(0),
                command: [],
                windowId: window.windowId,
                title: window.title,
                open: true,
                active: window.active,
                pinned: false,
                windowCount: 1
            })
        }

        return result
    }

    function activate(app) {
        if (app.windowId) {
            Quickshell.execDetached(["sh", "-c", "if command -v wmctrl >/dev/null 2>&1; then wmctrl -ia \"$1\"; elif command -v xdotool >/dev/null 2>&1; then xdotool windowactivate --sync \"$1\"; fi", "x11-focused-shell", app.windowId])
        } else if (app.command && app.command.length > 0) {
            Quickshell.execDetached(app.command)
        }
    }
}
