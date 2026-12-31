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
    readonly property real netCenter: net.x + net.width / 2
    readonly property real btCenter: bt.visible ? bt.x + bt.width / 2 : iconsCenter
    readonly property real volCenter: vol.x + vol.width / 2
    readonly property real iconsCenter: (net.x + vol.x + vol.width) / 2
    readonly property real wordsCenter: words.visible ? words.x + words.width / 2 : iconsCenter
    readonly property int trayCell: 28
    readonly property int statusCell: 28

    function trayCenter(index: int): real {
        return tray.x + (index + 0.5) * trayCell;
    }

    // An open overlay covers the bar, and passes clicks on it here. False when there is
    // nothing to click.
    function press(x: real, button: int): bool {
        let at = Qt.point(x, height / 2);
        let item = contentItem;
        while (item && !(item instanceof MouseArea)) {
            const child = item.childAt(at.x, at.y);
            if (child)
                at = item.mapToItem(child, at);
            item = child;
        }
        if (item && typeof item.activated === "function")
            item.activated(button || Qt.LeftButton);
        else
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
        onActivated: Shell.toggle("day", root.modelData)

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
        onActivated: Media.toggle()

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
                onActivated: {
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
        onActivated: Capture.stop()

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
        onActivated: button => {
            if (button === Qt.RightButton)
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
        x: net.x - width
        visible: Status.words.length > 0
        width: visible ? row.width + Theme.pad * 2 : 0
        open: Shell.isPanelView("", root.modelData) || Shell.isPanelView("nix", root.modelData)
        onActivated: Shell.openPanel("", root.modelData)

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

    BarItem {
        id: net
        x: bt.x - width
        width: root.statusCell
        open: Shell.isPanelView("network", root.modelData)
        onActivated: Shell.openPanel("network", root.modelData)

        BarGlyph {
            anchors.centerIn: parent
            kind: Net.primaryKind
            level: Net.wifiSignal
            color: net.on ? Theme.gold : !Net.online ? Theme.red : Theme.dim
        }
    }

    BarItem {
        id: bt
        x: vol.x - width
        visible: Bluez.available
        width: visible ? root.statusCell : 0
        open: Shell.isPanelView("bluetooth", root.modelData)
        onActivated: Shell.openPanel("bluetooth", root.modelData)

        BarGlyph {
            anchors.centerIn: parent
            kind: "bt"
            active: Bluez.connectedCount > 0
            slashed: !Bluez.enabled
            color: bt.on ? Theme.gold : Bluez.connectedCount > 0 ? Theme.ink : Theme.dim
        }
    }

    BarItem {
        id: vol
        anchors.right: parent.right
        anchors.rightMargin: 4
        width: root.statusCell
        open: Shell.isPanelView("audio", root.modelData)
        onActivated: button => {
            if (button === Qt.RightButton)
                Audio.toggleMute();
            else
                Shell.openPanel("audio", root.modelData);
        }

        WheelHandler {
            property real turned: 0

            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                turned += event.angleDelta.y;
                const steps = Math.trunc(turned / 120);
                turned -= steps * 120;
                if (steps !== 0)
                    Audio.step(steps * 5);
            }
        }

        BarGlyph {
            anchors.centerIn: parent
            kind: "vol"
            level: Audio.volume
            slashed: Audio.muted
            color: vol.on ? Theme.gold : Audio.muted ? Theme.ink : Theme.dim
        }
    }
}
