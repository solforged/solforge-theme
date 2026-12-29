import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

PanelWindow {
    id: root

    required property var modelData

    readonly property int activeId: Hyprland.monitorFor(modelData)?.activeWorkspace?.id ?? -1
    readonly property var occupied: Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id)
    // 1 to 3 are always listed; special workspaces have negative ids and never are.
    readonly property var workspaceIds: [...new Set([1, 2, 3, ...occupied])].sort((a, b) => a - b)
    readonly property real wordsCenter: words.x + words.width / 2

    onWordsCenterChanged: Shell.reportWordsX(modelData.name, wordsCenter)

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: Theme.sheet
    WlrLayershell.namespace: "solforge:bar"

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.hair
    }

    Row {
        id: workspaces
        x: Theme.pad / 2
        height: parent.height

        Repeater {
            model: root.workspaceIds

            Item {
                id: cell

                required property int modelData

                width: number.implicitWidth + 14
                height: workspaces.height

                Txt {
                    id: number
                    anchors.centerIn: parent
                    text: cell.modelData
                    color: cell.modelData === root.activeId ? Theme.gold : root.occupied.includes(cell.modelData) ? Theme.ink : Theme.dim
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${cell.modelData} })` : `workspace ${cell.modelData}`)
                }
            }
        }
    }

    Txt {
        anchors.verticalCenter: parent.verticalCenter
        x: workspaces.x + workspaces.width + Theme.pad
        width: Math.min(implicitWidth, clock.x - x - Theme.pad * 2)
        text: root.activeId > 0 && Hyprland.focusedMonitor?.name === root.modelData.name ? Hyprland.activeToplevel?.title ?? "" : ""
        color: Theme.dim
        elide: Text.ElideRight
    }

    Txt {
        id: clock
        anchors.centerIn: parent
        text: Qt.formatDateTime(now.date, "ddd d MMM  HH:mm")

        SystemClock {
            id: now
            precision: SystemClock.Minutes
        }
    }

    Row {
        id: words
        anchors.right: parent.right
        anchors.rightMargin: Theme.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: 18

        Repeater {
            model: Status.words

            Txt {
                required property var modelData

                text: modelData.text
                color: modelData.color
            }
        }
    }

    MouseArea {
        anchors.right: parent.right
        width: words.width + Theme.pad * 2
        height: parent.height
        onClicked: Shell.toggle("panel", root.modelData)
    }
}
