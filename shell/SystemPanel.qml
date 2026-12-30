import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The machine's title block: revision facts in ruled cells, and what you can do about them.
Sheet {
    id: root

    readonly property real scale_: Hyprland.monitorFor(screen)?.scale ?? 0
    readonly property bool scaleDrifted: Config.declaredScale > 0 && scale_ > 0 && Math.abs(scale_ - Config.declaredScale) > 0.005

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

    from: bar?.wordsCenter ?? width
    picks: list
    WlrLayershell.namespace: "solforge:panel"

    CellRow {
        visible: Machine.failedUnits.length > 0

        Cell {
            width: 458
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
    PickList {
        id: list
        items: Actions.machine
        letters: "abc"
        onPicked: item => {
            if (!item.run)
                return;
            item.run();
            Shell.close();
        }
    }
    Item {
        width: 1
        height: 10
    }
}
