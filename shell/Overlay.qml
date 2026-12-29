import QtQuick
import Quickshell
import Quickshell.Wayland

// A clear sheet over the whole screen that takes the keyboard. Clicking outside what is
// drawn on it closes it.
PanelWindow {
    screen: Shell.screen
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    MouseArea {
        anchors.fill: parent
        onClicked: Shell.close()
    }
}
