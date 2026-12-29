import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The machine's title block: revision facts in ruled cells, then what you can do about them.
Overlay {
    id: root

    readonly property real scale_: Hyprland.monitorFor(screen)?.scale ?? 0
    readonly property bool scaleDrifted: Config.declaredScale > 0 && scale_ > 0 && Math.abs(scale_ - Config.declaredScale) > 0.005
    readonly property string letters: "abc"

    function run(action: var): void {
        if (!action.run)
            return;
        Shell.close();
        action.run();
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

    WlrLayershell.namespace: "solforge:panel"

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
            const n = Actions.machine.length;
            const named = event.text ? Actions.machine[root.letters.indexOf(event.text)] : undefined;
            if (event.key === Qt.Key_Escape)
                Shell.close();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                current = (current + 1) % n;
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                current = (current + n - 1) % n;
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.run(Actions.machine[current]);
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
                model: Actions.machine

                PickRow {
                    id: action

                    required property var modelData
                    required property int index

                    width: content.width
                    letter: root.letters[index]
                    name: modelData.name
                    detail: modelData.detail
                    on: sheet.current === index
                    available: !!modelData.run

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
