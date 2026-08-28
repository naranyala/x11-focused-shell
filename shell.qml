import QtQuick
import Quickshell
import "components"

Scope {
    Variants {
        model: Quickshell.screens
        Panel {}
        BottomPanel {}
    }
}
