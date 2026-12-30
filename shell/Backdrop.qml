import QtQuick
import Quickshell
import Quickshell.Wayland

// The wallpaper. Another one, or a switch between light and dark, fades in.
PanelWindow {
    id: root

    required property var modelData

    screen: modelData
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    color: Theme.sheet
    // Clicks go to the desktop.
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "solforge:wallpaper"

    Repeater {
        model: ["dark", "light"]

        Image {
            required property string modelData

            anchors.fill: parent
            // Let go of once it has faded out.
            source: Theme.mode === modelData || opacity > 0 ? `file://${Wallpapers.path(modelData)}` : ""
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            opacity: Theme.mode === modelData && status === Image.Ready ? 1 : 0

            Behavior on opacity {
                NumberAnimation {
                    duration: 300
                }
            }
        }
    }
}
