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
    readonly property real clockCenter: clock.x + clock.width / 2
    readonly property real tailscaleCenter: tailscale.x + tailscale.width / 2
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
        width: Math.min(implicitWidth, clock.x - x - Theme.pad)
        text: root.activeId > 0 && Hyprland.focusedMonitor?.name === root.modelData.name ? Hyprland.activeToplevel?.title ?? "" : ""
        color: Theme.dim
        elide: Text.ElideRight
    }

    BarItem {
        id: clock
        anchors.horizontalCenter: parent.horizontalCenter
        width: time.implicitWidth + Theme.pad * 2
        open: Shell.isOpen("day", root.modelData)
        onClicked: Shell.toggle("day", root.modelData)

        Txt {
            id: time
            anchors.centerIn: parent
            text: Qt.formatDateTime(now.date, "ddd d MMM  HH:mm")
            color: clock.on ? Theme.gold : Theme.ink
        }
        SystemClock {
            id: now
            precision: SystemClock.Minutes
        }
    }
    BarItem {
        id: track
        x: clock.x + clock.width
        visible: Media.recent && Media.track !== ""
        width: Math.min(title.implicitWidth + Theme.pad * 2, 420, trayName.x - x - Theme.pad)
        onClicked: Media.toggle()

        Txt {
            id: title
            x: Theme.pad
            width: Math.min(implicitWidth, parent.width - Theme.pad * 2)
            anchors.verticalCenter: parent.verticalCenter
            text: Media.playing ? Media.track : `paused  ${Media.track}`
            color: track.on ? Theme.gold : Theme.dim
            elide: Text.ElideRight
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

        x: recording.x - width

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

    // A click stops it.
    BarItem {
        id: recording
        x: tailscale.x - width
        visible: Capture.since !== null
        width: visible ? recordingText.implicitWidth + Theme.pad * 2 : 0
        onClicked: Capture.stop()

        Txt {
            id: recordingText
            anchors.centerIn: parent
            text: `recording ${Capture.time}`
            color: recording.on ? Theme.gold : Theme.ink
        }
    }

    BarItem {
        id: tailscale
        x: words.x - width
        visible: Tailscale.available
        width: visible ? tailscaleText.implicitWidth + Theme.pad * 2 : 0
        open: Shell.isOpen("tailscale", root.modelData)
        onClicked: mouse => {
            if (mouse?.button === Qt.RightButton)
                Tailscale.toggleExit();
            else
                Shell.toggle("tailscale", root.modelData);
        }

        Txt {
            id: tailscaleText
            anchors.centerIn: parent
            text: Tailscale.barText
            color: tailscale.on ? Theme.gold : Tailscale.barColor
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
