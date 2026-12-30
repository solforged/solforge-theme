import QtQuick
import Quickshell
import Quickshell.Wayland

// Notifications that just came in, latest on top. They sit below fullscreen windows.
PanelWindow {
    id: root

    readonly property int most: 4

    screen: Shell.focusedScreen
    anchors {
        top: true
        right: true
    }
    margins {
        top: 20
        right: 12
    }
    implicitWidth: 460
    implicitHeight: Math.max(1, stack.implicitHeight)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "solforge:notices"

    Column {
        id: stack
        width: parent.width
        spacing: 8

        Repeater {
            // Keeps each popup in place while others come and go.
            model: ScriptModel {
                values: Notices.popups.slice(0, root.most)
            }

            NoticeView {
                id: popup

                required property var modelData

                notice: modelData
                width: stack.width
                border.color: notice.urgent ? Theme.red : Theme.hair

                HoverHandler {
                    onHoveredChanged: popup.notice.held = hovered
                }
            }
        }

        Rectangle {
            visible: Notices.popups.length > root.most
            width: stack.width
            height: Theme.rowHeight
            color: Theme.sheet
            border.color: Theme.hair

            Txt {
                x: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: `${Notices.popups.length - root.most} more`
                color: Theme.dim
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Shell.toggle("notices", root.screen)
            }
        }
    }
}
