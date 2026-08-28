import QtQuick
import QtQuick.Layouts
import "../services"

Item {
    implicitWidth: Math.min(460, appRow.implicitWidth)
    implicitHeight: 32
    clip: true

    RowLayout {
        id: appRow
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Repeater {
            model: AppService.apps
            delegate: AppButton {}
        }
    }
}
