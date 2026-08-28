pragma Singleton

import QtQuick
import Quickshell
import "../services"

Singleton {
    property string profile: Config.themeProfile

    readonly property var availableProfiles: ["violet", "graphite", "ocean", "rose", "highContrast"]
    readonly property var profiles: ({
        violet: {
            background: "#15131a", surface: "#211e28", surfaceRaised: "#2c2835",
            outline: "#45404f", accent: "#d8b9ff", accentStrong: "#b98cff",
            text: "#f0eaf5", muted: "#ada5b6", danger: "#ffb4ab",
            panelHeight: 44, panelMargin: 7, panelRadius: 15, buttonRadius: 10,
            tileRadius: 15, drawerRadius: 22, panelBorderWidth: 1,
            drawerWidth: 370, drawerHeight: 620
        },
        graphite: {
            background: "#111315", surface: "#1b1f21", surfaceRaised: "#292e31",
            outline: "#424a4e", accent: "#b8d8d5", accentStrong: "#86b8b3",
            text: "#e6eeee", muted: "#aab5b8", danger: "#ffb4ab",
            panelHeight: 42, panelMargin: 6, panelRadius: 11, buttonRadius: 8,
            tileRadius: 11, drawerRadius: 16, panelBorderWidth: 1,
            drawerWidth: 370, drawerHeight: 620
        },
        ocean: {
            background: "#0e1724", surface: "#152437", surfaceRaised: "#203653",
            outline: "#3a5877", accent: "#a8d8ff", accentStrong: "#63b9ff",
            text: "#e8f3ff", muted: "#a7b9cc", danger: "#ffb4ab",
            panelHeight: 46, panelMargin: 8, panelRadius: 18, buttonRadius: 12,
            tileRadius: 17, drawerRadius: 24, panelBorderWidth: 1,
            drawerWidth: 370, drawerHeight: 620
        },
        rose: {
            background: "#1b1219", surface: "#291923", surfaceRaised: "#3a2431",
            outline: "#654052", accent: "#ffc0d8", accentStrong: "#f38fb5",
            text: "#fff0f5", muted: "#c9aab8", danger: "#ffb4ab",
            panelHeight: 44, panelMargin: 7, panelRadius: 19, buttonRadius: 12,
            tileRadius: 19, drawerRadius: 26, panelBorderWidth: 1,
            drawerWidth: 370, drawerHeight: 620
        },
        highContrast: {
            background: "#000000", surface: "#101010", surfaceRaised: "#242424",
            outline: "#ffffff", accent: "#ffff00", accentStrong: "#ffffff",
            text: "#ffffff", muted: "#e0e0e0", danger: "#ff7070",
            panelHeight: 48, panelMargin: 5, panelRadius: 8, buttonRadius: 6,
            tileRadius: 8, drawerRadius: 10, panelBorderWidth: 2,
            drawerWidth: 390, drawerHeight: 620
        }
    })
    readonly property var current: profiles[profile] || profiles.violet

    readonly property color background: current.background
    readonly property color surface: current.surface
    readonly property color surfaceRaised: current.surfaceRaised
    readonly property color outline: current.outline
    readonly property color accent: current.accent
    readonly property color accentStrong: current.accentStrong
    readonly property color text: current.text
    readonly property color muted: current.muted
    readonly property color danger: current.danger
    readonly property int panelHeight: current.panelHeight
    readonly property int panelMargin: current.panelMargin
    readonly property int panelRadius: current.panelRadius
    readonly property int buttonRadius: current.buttonRadius
    readonly property int tileRadius: current.tileRadius
    readonly property int drawerRadius: current.drawerRadius
    readonly property int panelBorderWidth: current.panelBorderWidth
    readonly property int drawerWidth: current.drawerWidth
    readonly property int drawerHeight: current.drawerHeight
    readonly property int gap: 10
}
