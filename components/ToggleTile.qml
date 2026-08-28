import QtQuick
import "../theme"

Item {
    property string icon: ""
    property string label: ""
    property bool active: false
    property bool available: true
    signal clicked()

    implicitWidth: 150
    implicitHeight: 74

    Rectangle {
        anchors.fill: parent
        radius: Theme.tileRadius
        color: active ? Theme.accent : Theme.surfaceRaised
        opacity: available ? 1 : 0.48
        border.color: active ? Theme.accentStrong : Theme.outline
    }

    Column {
        anchors.centerIn: parent
        spacing: 5
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: icon
            color: active ? Theme.background : Theme.accent
            font.pixelSize: 18
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: label
            color: active ? Theme.background : Theme.text
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: parent.available
        onClicked: parent.clicked()
    }
}
