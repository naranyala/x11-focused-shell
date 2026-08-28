import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"
import "../theme"

PanelWindow {
    id: panel
    required property var modelData

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.panelHeight
    exclusiveZone: Theme.panelHeight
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
            anchors.leftMargin: 9
            anchors.rightMargin: 9
            spacing: 5

            ActionButton {
                label: "L"
                hint: "Application launcher"
                foreground: Theme.accent
                onClicked: Services.launchLauncher()
            }

            Row {
                spacing: 2
                Repeater {
                    model: 5
                    delegate: ActionButton {
                        label: String(index + 1)
                        hint: "Desktop " + (index + 1)
                        foreground: index === 0 ? Theme.text : Theme.muted
                        onClicked: Services.switchWorkspace(index + 1)
                    }
                }
            }

            Text {
                text: Services.activeTitle
                color: Theme.muted
                elide: Text.ElideRight
                Layout.fillWidth: true
                Layout.leftMargin: 12
            }

            Text { text: Services.network; color: Theme.muted }
            Text { text: Services.volume + (Services.muted ? " M" : ""); color: Theme.muted }
            Text { text: Services.battery; color: Theme.muted }

            ActionButton {
                label: Services.time
                hint: "Open quick settings"
                foreground: Theme.text
                onClicked: center.visible = !center.visible
            }
        }
    }

    PopupWindow {
        id: center
        anchor.window: panel
        anchor.rect.x: panel.width - width - 12
        anchor.rect.y: panel.height - 1
        implicitWidth: Theme.drawerWidth
        implicitHeight: Theme.drawerHeight
        visible: false
        grabFocus: true
        ControlCenter {
            anchors.fill: parent
            onCloseRequested: center.visible = false
        }
    }
}
