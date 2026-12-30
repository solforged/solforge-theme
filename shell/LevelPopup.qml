import QtQuick
import Quickshell
import Quickshell.Wayland

// The volume or the brightness as a dimension line, shown for a moment after it changes.
PanelWindow {
    id: root

    readonly property bool volume: Shell.level === "volume"
    readonly property int level: volume ? Audio.volume : Brightness.value
    // Said instead of the number.
    readonly property string word: volume ? (Audio.muted ? "muted" : "") : Brightness.silent ? "no answer" : ""

    screen: Shell.focusedScreen
    anchors.bottom: true
    margins.bottom: Math.round((screen?.height ?? 0) * 0.12)
    implicitWidth: 420
    implicitHeight: 76
    color: Theme.sheet
    // Clicks go to whatever is under it.
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "solforge:level"

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: Theme.hair
    }
    Label {
        id: label
        x: Theme.pad
        y: 11
        text: root.volume ? "volume" : "brightness"
    }
    Txt {
        anchors.right: parent.right
        anchors.rightMargin: Theme.pad
        y: 9
        width: Math.min(implicitWidth, parent.width - label.width - Theme.pad * 3)
        text: root.volume ? Audio.device : "monitor"
        color: Theme.dim
        font.pixelSize: Theme.noteSize
        elide: Text.ElideRight
    }
    Txt {
        id: value
        x: Theme.pad
        y: 36
        text: root.word || (root.level < 0 ? "" : root.level)
        font.pixelSize: Theme.levelSize
    }
    Ruler {
        // Room for three digits, so the ruler does not move as the number grows.
        x: root.word ? value.x + value.width + Theme.pad : 68
        y: 44
        width: parent.width - x - Theme.pad
        value: root.word ? 0 : Math.max(0, root.level) / 100
    }
}
