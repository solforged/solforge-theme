import QtQuick
import Quickshell
import Quickshell.Wayland

// The volume as a dimension line, shown for a moment after it changes.
PanelWindow {
    id: root

    screen: Shell.focusedScreen
    anchors.bottom: true
    margins.bottom: Math.round((screen?.height ?? 0) * 0.12)
    implicitWidth: 420
    implicitHeight: 76
    color: Theme.sheet
    // Clicks go to whatever is under it.
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "solforge:volume"

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: Theme.hair
    }
    Label {
        id: label
        x: Theme.pad
        y: 11
        text: "volume"
    }
    Txt {
        anchors.right: parent.right
        anchors.rightMargin: Theme.pad
        y: 9
        width: Math.min(implicitWidth, parent.width - label.width - Theme.pad * 3)
        text: Audio.device
        color: Theme.dim
        font.pixelSize: Theme.noteSize
        elide: Text.ElideRight
    }
    Txt {
        id: value
        x: Theme.pad
        y: 36
        text: Audio.muted ? "muted" : Audio.volume
        font.pixelSize: Theme.levelSize
    }
    Ruler {
        // Room for three digits, so the ruler does not move as the number grows.
        x: Audio.muted ? value.x + value.width + Theme.pad : 68
        y: 44
        width: parent.width - x - Theme.pad
        value: Audio.muted ? 0 : Audio.volume / 100
    }
}
