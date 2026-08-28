pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string configPath: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config"))
        + "/x11-focused-shell/config.json"
    readonly property var defaults: ({
        theme: "violet",
        pinned_apps: [
            { id: "firefox", label: "Firefox", match: "firefox", icon: "F", command: ["firefox"] },
            { id: "files", label: "Files", match: "nautilus", icon: "N", command: ["nautilus"] },
            { id: "terminal", label: "Terminal", match: "qterminal", icon: "T", command: ["x-terminal-emulator"] }
        ]
    })
    readonly property var themeProfiles: ["violet", "graphite", "ocean", "rose", "highContrast"]
    property string themeProfile: defaults.theme
    property var pinnedApps: defaults.pinned_apps

    FileView {
        id: configFile
        path: root.configPath
        preload: true
        watchChanges: true
        printErrors: false
        onLoaded: root.loadText(configFile.text())
        onFileChanged: configFile.reload()
        onLoadFailed: root.reset()
    }

    Component.onCompleted: {
        if (configFile.loaded) root.loadText(configFile.text())
    }

    function reset() {
        root.themeProfile = defaults.theme
        root.pinnedApps = defaults.pinned_apps
    }

    function loadText(text) {
        try {
            const candidate = JSON.parse(text)
            const configuredApps = Array.isArray(candidate.pinned_apps) ? candidate.pinned_apps : defaults.pinned_apps
            const normalizedApps = configuredApps.filter(app => app && app.id && app.label && app.match)
                .map(app => ({
                    id: String(app.id),
                    label: String(app.label),
                    match: String(app.match),
                    icon: String(app.icon || app.label.charAt(0).toUpperCase()),
                    command: Array.isArray(app.command) ? app.command.map(String) : []
                }))
            root.themeProfile = themeProfiles.indexOf(candidate.theme) >= 0 ? candidate.theme : defaults.theme
            root.pinnedApps = normalizedApps.length > 0 ? normalizedApps : defaults.pinned_apps
        } catch (error) {
            console.warn("Invalid x11-focused-shell config; using defaults:", error)
            root.reset()
        }
    }
}
