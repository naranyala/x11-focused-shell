import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"
import "../theme"

PanelWindow {
    id: dockPanel
    required property var modelData
    readonly property bool primaryPanel: Quickshell.screens.length > 0 && modelData === Quickshell.screens[0]

    screen: modelData
    visible: primaryPanel
    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: Theme.panelHeight + 16
    exclusiveZone: visible ? implicitHeight : 0
    color: "transparent"

    Rectangle {
        anchors.fill: parent
        anchors.margins: Theme.panelMargin
        radius: Theme.panelRadius
        color: Theme.background
        border.color: Theme.outline
        border.width: Theme.panelBorderWidth

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 8

            Text {
                text: "TASKS"
                color: Theme.accent
                font.pixelSize: 10
                font.weight: Font.Bold
            }

            Item { Layout.fillWidth: true }

            AppDock {
                Layout.maximumWidth: 460
            }

            Item { Layout.fillWidth: true }

            Text {
                text: AppService.apps.length + " apps"
                color: Theme.muted
                font.pixelSize: 10
            }
        }
    }
}
