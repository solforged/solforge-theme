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

    // Where sheets hang from.
    readonly property real wordsCenter: words.x + words.width / 2
    readonly property int trayCell: 28

    function trayCenter(index: int): real {
        return tray.x + (index + 0.5) * trayCell;
    }

    // An open overlay covers the bar, and passes clicks on it here. False when there is
    // nothing to click.
    function press(x: real): bool {
        let at = Qt.point(x, height / 2);
        let item = contentItem;
        while (item && !(item instanceof MouseArea)) {
            const child = item.childAt(at.x, at.y);
            if (child)
                at = item.mapToItem(child, at);
            item = child;
        }
        item?.clicked(null);
        return !!item;
    }

    Component.onCompleted: Shell.setBar(modelData.name, root)
    Component.onDestruction: Shell.setBar(modelData.name, null)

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

            MouseArea {
                id: cell

                required property int modelData

                width: number.implicitWidth + 14
                height: workspaces.height
                onClicked: {
                    Shell.close();
                    Hyprland.dispatch(Hyprland.usingLua ? `hl.dsp.focus({ workspace = ${modelData} })` : `workspace ${modelData}`);
                }

                Txt {
                    id: number
                    anchors.centerIn: parent
                    text: cell.modelData
                    color: cell.modelData === root.activeId ? Theme.gold : root.occupied.includes(cell.modelData) ? Theme.ink : Theme.dim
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

    // Names the icon under the pointer.
    Txt {
        id: trayName
        anchors.verticalCenter: parent.verticalCenter
        x: tray.x - width - Theme.pad / 2
        text: Tray.items[tray.hovered]?.name ?? ""
        color: Theme.dim
    }
    Row {
        id: tray

        property int hovered: -1

        x: words.x - width

        Repeater {
            model: Tray.items

            BarItem {
                id: app

                required property var modelData
                required property int index

                width: root.trayCell
                open: Shell.isOpen("tray", root.modelData) && Shell.trayApp === modelData.source
                onContainsMouseChanged: tray.hovered = containsMouse ? index : -1
                onClicked: {
                    if (modelData.menu)
                        Shell.toggleTray(modelData.source, root.modelData);
                    else
                        modelData.source.activate();
                }

                TrayIcon {
                    anchors.centerIn: parent
                    source: app.modelData.source.icon
                    color: app.on ? Theme.gold : app.modelData.attention ? Theme.ink : Theme.dim
                }
            }
        }
    }

    BarItem {
        id: words
        anchors.right: parent.right
        width: row.width + Theme.pad * 2
        open: Shell.isOpen("panel", root.modelData)
        onClicked: Shell.toggle("panel", root.modelData)

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 18

            Repeater {
                model: Status.words

                Txt {
                    required property var modelData

                    text: modelData.text
                    color: words.on ? Theme.gold : modelData.color
                }
            }
        }
    }
}
