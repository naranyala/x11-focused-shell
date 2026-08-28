import QtQuick
import QtQuick.Controls
import "../theme"

Item {
    property string label: ""
    property string hint: ""
    property color foreground: Theme.text
    property bool selected: false
    signal clicked()

    implicitWidth: Math.max(34, buttonText.implicitWidth + 22)
    implicitHeight: 32

    Rectangle {
        anchors.fill: parent
        radius: Theme.buttonRadius
        color: selected ? Theme.accent : (pointer.containsMouse ? Theme.surfaceRaised : "transparent")
        border.color: selected ? Theme.accentStrong : (pointer.containsMouse ? Theme.outline : "transparent")
    }

    Text {
        id: buttonText
        anchors.centerIn: parent
        text: label
        color: selected ? Theme.background : foreground
        font.pixelSize: 12
        font.weight: Font.Medium
        elide: Text.ElideRight
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        onClicked: parent.clicked()
    }

    ToolTip {
        visible: hint.length > 0 && pointer.containsMouse
        text: hint
    }
}
