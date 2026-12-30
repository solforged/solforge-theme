import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The machine's title block: revision facts in ruled cells, what you can do about them, and
// the apps in the tray. A tray app's menu takes the panel's place until you go back.
Overlay {
    id: root

    readonly property real scale_: Hyprland.monitorFor(screen)?.scale ?? 0
    readonly property bool scaleDrifted: Config.declaredScale > 0 && scale_ > 0 && Math.abs(scale_ - Config.declaredScale) > 0.005
    readonly property string letters: "abc"

    // Menus gone into, innermost last, each with the name of what opened it.
    property var trail: []
    readonly property var inside: trail[trail.length - 1] ?? null
    readonly property var picks: inside ? menuPicks : [...Actions.machine, ...Tray.items]
    readonly property var menuPicks: {
        const entries = openers.innermost?.children.values ?? [];
        // Apps leave separators at the ends and side by side when they hide entries.
        const kept = entries.filter((e, i) => !e.isSeparator || i > 0 && !entries[i - 1].isSeparator && entries.slice(i).some(o => !o.isSeparator));
        return kept.map(entry => ({
                    name: entry.text,
                    detail: entry.hasChildren ? "more" : entry.buttonType === QsMenuButtonType.None ? "" : entry.checkState === Qt.Unchecked ? "off" : "on",
                    line: entry.isSeparator,
                    menu: entry.hasChildren && entry.enabled ? entry : null,
                    run: entry.enabled && !entry.isSeparator ? () => entry.triggered() : null
                }));
    }

    function pick(item: var): void {
        if (item?.menu) {
            trail = [...trail, item];
            sheet.current = 0;
        } else if (item?.run) {
            // Before closing, which lets go of the menu this belongs to.
            item.run();
            Shell.close();
        }
    }

    function back(): void {
        const from = trail[trail.length - 1];
        trail = trail.slice(0, -1);
        sheet.current = Math.max(0, picks.findIndex(p => p.name === from.name));
    }

    // Leaves the menu of an app that has quit.
    Connections {
        target: Tray

        function onItemsChanged(): void {
            if (root.inside && !Tray.items.some(i => i.menu === root.trail[0].menu)) {
                root.trail = [];
                sheet.current = 0;
            }
        }
    }

    // One per level: a submenu is gone once the menu it is in has been let go.
    Instantiator {
        id: openers

        property var innermost: null

        model: ScriptModel {
            values: root.trail
        }
        delegate: QsMenuOpener {
            required property var modelData

            menu: modelData.menu
        }
        onObjectAdded: innermost = objectAt(count - 1)
        onObjectRemoved: innermost = count > 0 ? objectAt(count - 1) : null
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

        function move(step: int): void {
            const n = root.picks.length;
            for (let i = 1; i <= n; i++) {
                const next = (current + step * i + n * i) % n;
                if (!root.picks[next].line) {
                    current = next;
                    break;
                }
            }
            const row = rows.itemAt(current);
            if (row) {
                const top = row.mapToItem(content, 0, 0).y;
                scroll.contentY = Math.max(0, Math.min(top, Math.max(scroll.contentY, top + row.height - scroll.height)));
            }
        }

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: Theme.barHeight + 20
        width: 460
        height: scroll.height + 2
        color: Theme.sheet
        border.color: Theme.gold
        focus: true

        Keys.onPressed: event => {
            const named = event.text && !root.inside ? Actions.machine[root.letters.indexOf(event.text)] : undefined;
            if (root.inside && (event.key === Qt.Key_Escape || event.key === Qt.Key_Left || event.key === Qt.Key_Backspace))
                root.back();
            else if (event.key === Qt.Key_Escape)
                Shell.close();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                move(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                move(-1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                root.pick(root.picks[current]);
            else if (event.key === Qt.Key_Right && root.picks[current]?.menu)
                root.pick(root.picks[current]);
            else if (named)
                root.pick(named);
            else
                return;
            event.accepted = true;
        }

        // Keeps clicks on the panel from reaching the close area behind it.
        MouseArea {
            anchors.fill: parent
        }

        Flickable {
            id: scroll
            x: 1
            y: 1
            width: parent.width - 2
            height: Math.min(contentHeight, root.height - sheet.y - 24)
            contentHeight: content.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: content
                width: parent.width

                Item {
                    visible: !!root.inside
                    width: parent.width
                    height: 36

                    Label {
                        x: 20
                        y: 13
                        width: parent.width - hint.width - 54
                        text: root.trail.map(t => t.name).join(", ")
                        elide: Text.ElideLeft
                    }
                    Txt {
                        id: hint
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        y: 11
                        text: "Escape goes back"
                        color: Theme.dim
                        font.pixelSize: Theme.noteSize
                    }
                }

                CellRow {
                    visible: !root.inside && Machine.failedUnits.length > 0

                    Cell {
                        width: content.width
                        label: "failed"
                        labelColor: Theme.red
                        value: Machine.failedUnits.join("\n")
                    }
                }

                CellRow {
                    visible: !root.inside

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
                    visible: !root.inside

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
                    visible: !root.inside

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
                    visible: !root.inside
                    width: 1
                    height: 10
                }

                Item {
                    width: parent.width
                    height: list.implicitHeight

                    Column {
                        id: list
                        width: parent.width

                        Repeater {
                            id: rows
                            model: root.picks

                            Item {
                                id: row

                                required property var modelData
                                required property int index
                                readonly property bool firstTray: !root.inside && index === Actions.machine.length

                                width: list.width
                                height: modelData.line ? 13 : line.y + line.height

                                Rectangle {
                                    visible: !!row.modelData.line || row.firstTray
                                    y: row.firstTray ? 10 : 6
                                    width: parent.width
                                    height: 1
                                    color: Theme.hair
                                }
                                Label {
                                    visible: row.firstTray
                                    x: 20
                                    y: 22
                                    text: "tray"
                                }
                                PickRow {
                                    id: line
                                    visible: !row.modelData.line
                                    y: row.firstTray ? 42 : 0
                                    width: parent.width
                                    letter: root.inside ? "" : root.letters[row.index] ?? ""
                                    name: row.modelData.name
                                    detail: row.modelData.detail
                                    on: sheet.current === row.index
                                    available: !!row.modelData.run
                                }
                            }
                        }
                    }
                    MovedArea {
                        function rowAt(x: real, y: real): var {
                            const row = list.childAt(x, y);
                            return row && !row.modelData.line ? row : null;
                        }

                        anchors.fill: list
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onMoved: (x, y) => {
                            const row = rowAt(x, y);
                            if (row)
                                sheet.current = row.index;
                        }
                        onClicked: mouse => {
                            const row = rowAt(mouse.x, mouse.y);
                            if (!row)
                                return;
                            sheet.current = row.index;
                            root.pick(row.modelData);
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
}
