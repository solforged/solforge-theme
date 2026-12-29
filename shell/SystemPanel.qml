import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The machine's title block: revision facts in ruled cells, then what you can do about them.
PanelWindow {
    id: root

    readonly property real scale_: Hyprland.monitorFor(screen)?.scale ?? 0
    readonly property bool scaleDrifted: Config.declaredScale > 0 && scale_ > 0 && Math.abs(scale_ - Config.declaredScale) > 0.005
    readonly property var actions: [
        {
            key: "a",
            name: "rebuild",
            detail: Machine.pending ? `applies ${Machine.pending}` : Machine.comparable ? "nothing new" : "",
            command: Config.rebuild
        },
        {
            key: "b",
            name: "roll back",
            detail: Machine.previous > 0 ? `to ${Machine.previous}` : "nothing to go back to",
            command: Machine.previous > 0 ? Config.rollback : null
        },
        {
            key: "c",
            name: "open config",
            detail: Config.repoLabel,
            command: Config.open,
            direct: true
        }
    ]

    function close(): void {
        Shell.panelScreen = null;
    }

    function run(action: var): void {
        if (!action.command)
            return;
        Quickshell.execDetached(action.direct ? action.command : [...Config.terminal, Quickshell.shellPath("run.sh"), ...action.command]);
        close();
    }

    function ago(seconds: int): string {
        const then = new Date(seconds * 1000);
        const days = Math.round((new Date().setHours(0, 0, 0, 0) - new Date(then).setHours(0, 0, 0, 0)) / 86400000);
        const day = days <= 0 ? "today" : days === 1 ? "yesterday" : `${days} days ago`;
        return `built ${day}, ${Qt.formatDateTime(then, "HH:mm")}`;
    }

    function packageDate(): var {
        const m = (Machine.facts.packages ?? "").match(/^(\d{4})(\d\d)(\d\d)$/);
        return m ? new Date(m[1], m[2] - 1, m[3]) : null;
    }

    function packageAge(date: var): string {
        if (!date)
            return "";
        const days = Math.floor((Date.now() - date.getTime()) / 86400000);
        return days < 1 ? "today" : days === 1 ? "1 day old" : `${days} days old`;
    }

    function percent(value: real): string {
        return value < 0 ? "" : `${Math.round(value)}%`;
    }

    screen: Shell.panelScreen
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
    WlrLayershell.namespace: "solforge:panel"

    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    // Leader line from the words that opened the panel, as on the wallpaper plates.
    Rectangle {
        id: leader
        x: Math.round(Math.max(sheet.x + 1, Math.min(sheet.x + sheet.width - 2, Shell.wordsX[root.screen?.name] ?? sheet.x + sheet.width - 40)))
        y: Theme.barHeight - 1
        width: 1
        height: sheet.y - y
        color: Theme.gold
    }
    Rectangle {
        x: leader.x - 2
        y: leader.y - 2
        width: 5
        height: 5
        radius: 3
        color: Theme.sheet
        border.color: Theme.gold
    }

    Rectangle {
        id: sheet

        property int current: 0

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: Theme.barHeight + 20
        width: 460
        height: content.implicitHeight + 2
        color: Theme.sheet
        border.color: Theme.gold
        focus: true

        Keys.onPressed: event => {
            const n = root.actions.length;
            const named = root.actions.find(a => a.key === event.text);
            if (event.key === Qt.Key_Escape)
                root.close();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                current = (current + 1) % n;
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                current = (current + n - 1) % n;
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.run(root.actions[current]);
            else if (named)
                root.run(named);
            else
                return;
            event.accepted = true;
        }

        // Keeps clicks on the panel from reaching the close area behind it.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: content
            x: 1
            y: 1
            width: parent.width - 2

            CellRow {
                visible: Machine.failedUnits.length > 0

                Cell {
                    width: content.width
                    label: "failed"
                    labelColor: Theme.red
                    value: Machine.failedUnits.join("\n")
                }
            }

            CellRow {
                Cell {
                    width: 229
                    label: "generation"
                    value: Machine.generation || ""
                    valueSize: Theme.factSize
                    note: Machine.unsaved ? "running a temporary system" : Machine.facts.built ? root.ago(Number(Machine.facts.built)) : ""
                    noteColor: Machine.unsaved ? Theme.ink : Theme.dim
                }
                Cell {
                    width: 229
                    label: "revision"
                    value: (Machine.facts.revision ?? "").slice(0, 7)
                    note: Machine.pending ? `${Machine.pending} not applied` : Machine.comparable ? "up to date" : ""
                    noteColor: Machine.pending ? Theme.ink : Theme.dim
                }
            }

            CellRow {
                Cell {
                    readonly property var date: root.packageDate()

                    width: 153
                    label: "packages"
                    value: date ? Qt.formatDate(date, "d MMM") : ""
                    note: root.packageAge(date)
                }
                Cell {
                    width: 153
                    label: "kernel"
                    value: Machine.facts.kernel ?? ""
                    note: Machine.restartNeeded ? "restart needed" : Machine.facts.restart === "0" ? "current" : ""
                    noteColor: Machine.restartNeeded ? Theme.ink : Theme.dim
                }
                Cell {
                    width: 152
                    label: "scale"
                    value: root.scale_ > 0 ? `${Math.round(root.scale_ * 100) / 100}` : ""
                    note: root.scaleDrifted ? `temporary, config says ${Config.declaredScale}` : Config.declaredScale > 0 && root.scale_ > 0 ? "declared" : ""
                    noteColor: root.scaleDrifted ? Theme.ink : Theme.dim
                }
            }

            CellRow {
                Cell {
                    width: 153
                    label: "cpu"
                    value: root.percent(Load.cpu)
                }
                Cell {
                    width: 153
                    label: "memory"
                    value: Load.memoryTotal > 0 ? `${Math.round(Load.memoryUsed / 1073741824)} of ${Math.round(Load.memoryTotal / 1073741824)} GB` : ""
                }
                Cell {
                    width: 152
                    label: "gpu"
                    value: root.percent(Load.gpu)
                }
            }

            Item {
                width: 1
                height: 10
            }

            Repeater {
                model: root.actions

                Rectangle {
                    id: action

                    required property var modelData
                    required property int index
                    readonly property bool on: sheet.current === index
                    readonly property bool enabled_: !!modelData.command

                    width: content.width
                    height: Theme.rowHeight
                    color: on ? Theme.pick : "transparent"

                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 20
                        text: action.modelData.key
                        color: Theme.dim
                    }
                    Txt {
                        anchors.verticalCenter: parent.verticalCenter
                        x: 48
                        text: action.modelData.name
                        color: !action.enabled_ ? Theme.dim : action.on ? Theme.gold : Theme.ink
                    }
                    Txt {
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        text: action.modelData.detail
                        color: Theme.dim
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: sheet.current = action.index
                        onClicked: root.run(action.modelData)
                    }
                }
            }

            Item {
                width: 1
                height: 10
            }
        }
    }
}
