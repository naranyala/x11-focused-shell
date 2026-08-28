import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../services"
import "../theme"

Item {
    signal closeRequested()

    Rectangle {
        anchors.fill: parent
        radius: Theme.drawerRadius
        color: Theme.background
        border.color: Theme.outline
        border.width: 1
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 15

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Quick settings"
                color: Theme.text
                font.pixelSize: 20
                font.weight: Font.DemiBold
                Layout.fillWidth: true
            }
            ActionButton {
                label: "x"
                hint: "Close"
                foreground: Theme.muted
                onClicked: closeRequested()
            }
        }

        GridLayout {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8
            Layout.fillWidth: true

            ToggleTile {
                icon: "o"
                label: Services.wifiAvailable ? Services.network : "Wi-Fi unavailable"
                active: Services.network === "Wi-Fi"
                available: Services.wifiAvailable
                onClicked: Services.toggleWifi()
            }
            ToggleTile {
                icon: "~"
                label: Services.bluetoothAvailable ? "Bluetooth" : "Bluetooth unavailable"
                active: false
                available: Services.bluetoothAvailable
                onClicked: Services.toggleBluetooth()
            }
            ToggleTile {
                icon: Services.muted ? "x" : "="
                label: Services.muted ? "Muted" : "Sound"
                active: !Services.muted
                available: Services.audioAvailable
                onClicked: Services.toggleMute()
            }
            ToggleTile {
                icon: "[]"
                label: Services.lockAvailable ? "Lock" : "Lock unavailable"
                active: false
                available: Services.lockAvailable
                onClicked: Services.lockScreen()
            }
        }

        Text {
            text: "APPEARANCE"
            color: Theme.accent
            font.pixelSize: 10
            font.weight: Font.Bold
            Layout.topMargin: 3
        }

        Flow {
            Layout.fillWidth: true
            spacing: 4

            Repeater {
                model: Theme.availableProfiles
                delegate: ActionButton {
                    label: modelData === "highContrast" ? "High contrast" : modelData
                    hint: "Use the " + modelData + " style"
                    selected: Theme.profile === modelData
                    onClicked: Theme.profile = modelData
                }
            }
        }

        Text {
            text: "SOUND"
            color: Theme.accent
            font.pixelSize: 10
            font.weight: Font.Bold
            Layout.topMargin: 3
        }

        RowLayout {
            Layout.fillWidth: true
            Text { text: "Volume"; color: Theme.muted }
            Slider {
                Layout.fillWidth: true
                from: 0
                to: 100
                value: Services.volumePercent
                enabled: Services.audioAvailable
                onMoved: Services.setVolume(value)
            }
            Text { text: Services.volume; color: Theme.text; Layout.minimumWidth: 35 }
        }

        Text {
            text: "DISPLAY"
            color: Theme.accent
            font.pixelSize: 10
            font.weight: Font.Bold
            Layout.topMargin: 3
        }

        RowLayout {
            Layout.fillWidth: true
            Text { text: "Brightness"; color: Theme.muted }
            Slider {
                Layout.fillWidth: true
                from: 1
                to: 100
                value: 70
                enabled: Services.brightnessAvailable
                onMoved: Services.setBrightness(value)
            }
        }

        Text {
            text: "MEDIA"
            color: Theme.accent
            font.pixelSize: 10
            font.weight: Font.Bold
            Layout.topMargin: 3
        }

        RowLayout {
            Layout.fillWidth: true
            ActionButton { label: "|<"; onClicked: Services.previous() }
            ActionButton { label: Services.player && Services.player.isPlaying ? "||" : ">"; onClicked: Services.togglePlaying() }
            ActionButton { label: ">|"; onClicked: Services.next() }
            Text {
                text: Services.mediaTitle
                color: Theme.muted
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.outline
            Layout.topMargin: 3
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: Services.notificationCount > 0 ? Services.notificationCount + " notifications" : Services.lastNotification
                color: Theme.muted
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            ActionButton {
                label: "Log out"
                foreground: Theme.danger
                onClicked: Services.logout()
            }
        }
    }
}
