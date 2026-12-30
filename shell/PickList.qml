import QtQuick

// Lines to pick from, with the pointer or with the keys its sheet passes on.
//   name, detail   line: a rule instead   run: null when it cannot be done now
Item {
    id: root

    property var items: []
    // Keys that pick the first lines directly.
    property string letters: ""
    property int current: 0

    signal picked(item: var)
    signal moved(row: Item)

    function move(step: int): void {
        const n = items.length;
        for (let i = 1; i <= n; i++) {
            const next = (current + step * i + n * i) % n;
            if (!items[next].line) {
                current = next;
                break;
            }
        }
        const row = rows.itemAt(current);
        if (row)
            moved(row);
    }

    // Whether the key meant something.
    function press(event: var): bool {
        const named = event.text ? items[letters.indexOf(event.text)] : undefined;
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
            move(1);
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
            move(-1);
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && items[current])
            picked(items[current]);
        else if (named)
            picked(named);
        else
            return false;
        return true;
    }

    width: parent.width
    implicitHeight: list.implicitHeight

    Column {
        id: list
        width: parent.width

        Repeater {
            id: rows
            model: root.items

            Item {
                id: row

                required property var modelData
                required property int index

                width: list.width
                height: modelData.line ? 13 : line.height

                Rectangle {
                    visible: !!row.modelData.line
                    y: 6
                    width: parent.width
                    height: 1
                    color: Theme.hair
                }
                PickRow {
                    id: line
                    visible: !row.modelData.line
                    width: parent.width
                    letter: root.letters[row.index] ?? ""
                    name: row.modelData.name ?? ""
                    detail: row.modelData.detail ?? ""
                    on: root.current === row.index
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
                root.current = row.index;
        }
        onClicked: mouse => {
            const row = rowAt(mouse.x, mouse.y);
            if (!row)
                return;
            root.current = row.index;
            root.picked(row.modelData);
        }
    }
}
