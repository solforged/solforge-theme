import QtQuick
import Quickshell
import Quickshell.Wayland

// A clear sheet over the whole screen that takes the keyboard. Clicking outside what is
// drawn on it closes it, unless the click was on something in the bar.
PanelWindow {
    id: overlay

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
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.y >= Theme.barHeight || !Shell.bars[overlay.screen?.name]?.press(mouse.x, mouse.button))
                Shell.close();
        }
    }
}
