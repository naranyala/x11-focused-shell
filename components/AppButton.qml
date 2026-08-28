import QtQuick
import QtQuick.Controls
import "../services"
import "../theme"

Item {
    required property string label
    required property string icon
    required property string title
    required property string windowId
    required property var command
    required property bool open
    required property bool active
    required property bool pinned
    required property int windowCount

    implicitWidth: Math.max(70, Math.min(116, label.length * 7 + 36))
    implicitHeight: 32

    Rectangle {
        anchors.fill: parent
        radius: Theme.buttonRadius
        color: active ? Theme.accent : (pointer.containsMouse ? Theme.surfaceRaised : "transparent")
        border.color: open && !active ? Theme.accentStrong : "transparent"
        border.width: 1
    }

    Row {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: icon
            color: active ? Theme.background : Theme.accent
            font.pixelSize: 12
            font.weight: Font.Bold
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 17
            text: label
            color: active ? Theme.background : Theme.text
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }

    Rectangle {
        visible: pinned
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 8
        anchors.bottomMargin: 3
        width: 4
        height: 2
        radius: 1
        color: open ? (active ? Theme.background : Theme.accent) : Theme.outline
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        onClicked: AppService.activate({ windowId: parent.windowId, command: parent.command })
    }

    ToolTip {
        visible: pointer.containsMouse
        text: title + (windowCount > 1 ? " (" + windowCount + " windows)" : "")
    }
}
