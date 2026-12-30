import QtQuick
import Quickshell.Wayland

// Type to find something; Enter picks it.
Overlay {
    id: root

    // What it looks through, as in Search.find().
    required property string scope
    readonly property var hints: ({
            menu: "apps, actions, config",
            power: "power",
            style: "style",
            capture: "capture",
            clipboard: results.length > 0 ? "Enter copies, Delete forgets" : "nothing copied yet",
            keys: "shortcuts"
        })
    readonly property var results: Search.find(input.text, scope)
    readonly property int shownRows: scope === "keys" ? Math.min(20, Math.floor((height * 0.8 - 80) / Theme.rowHeight)) : 10
    // Kept here because the list forgets its place whenever results are read again.
    property int current: 0
    // Name of the action waiting for its second Enter.
    property string asked: ""

    function move(step: int): void {
        const n = results.length;
        if (n > 0)
            select((current + step + n) % n);
    }

    function select(index: int): void {
        if (index === current)
            return;
        asked = "";
        current = index;
        list.positionViewAtIndex(index, ListView.Contain);
    }

    function pick(): void {
        const item = results[current];
        if (!item?.run)
            return;
        if (item.confirm && asked !== item.name) {
            asked = item.name;
            return;
        }
        Shell.close();
        Search.pick(item);
    }

    onScopeChanged: input.clear()

    WlrLayershell.namespace: "solforge:menu"

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        // Fixed, so the line you type on stays put while the list below it changes.
        y: Math.round(parent.height * 0.18)
        width: 620
        height: preview.visible ? preview.y + preview.height + 20 : list.y + list.height + 12
        color: Theme.sheet
        border.color: Theme.gold

        // Keeps clicks on the menu from reaching the close area behind it.
        MouseArea {
            anchors.fill: parent
        }

        TextInput {
            id: input
            x: 20
            width: hint.x - x - Theme.pad
            height: 50
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            focus: true
            color: Theme.ink
            selectionColor: Theme.gold
            selectedTextColor: Theme.sheet
            font.family: Theme.font
            font.pixelSize: Theme.inputSize
            cursorDelegate: Rectangle {
                width: 8
                color: Theme.gold
            }
            onTextChanged: {
                root.asked = "";
                root.current = 0;
            }

            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                if (event.key === Qt.Key_Escape)
                    Shell.close();
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || ctrl && event.key === Qt.Key_N)
                    root.move(1);
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || ctrl && event.key === Qt.Key_P)
                    root.move(-1);
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (!event.isAutoRepeat)
                        root.pick();
                } else if (event.key === Qt.Key_Delete && root.scope === "clipboard" && root.results.length > 0) {
                    const last = root.results.length - 1;
                    Clipboard.drop(root.results[root.current]);
                    root.current = Math.max(0, Math.min(root.current, last - 1));
                } else
                    return;
                event.accepted = true;
            }
        }
        Txt {
            id: hint
            anchors.right: parent.right
            anchors.rightMargin: 20
            anchors.verticalCenter: input.verticalCenter
            text: !input.text ? root.hints[root.scope] ?? "" : root.results.length === 0 ? "no match" : root.results.length > root.shownRows ? `${root.results.length} matches` : ""
            color: Theme.dim
        }

        Rectangle {
            y: input.height
            width: parent.width
            height: 1
            color: Theme.hair
        }

        ListView {
            id: list
            x: 1
            y: input.height + 12
            width: parent.width - 2
            height: Math.min(count, root.shownRows) * Theme.rowHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.results
            onModelChanged: positionViewAtIndex(root.current, ListView.Contain)

            delegate: PickRow {
                required property var modelData
                required property int index

                readonly property bool waiting: on && root.asked === modelData.name

                width: list.width
                name: modelData.name
                // The end of a setting's path says the most.
                nameElide: modelData.kind === "config" ? Text.ElideLeft : Text.ElideRight
                kind: modelData.note ? `${modelData.kind} ${modelData.note}` : modelData.kind
                detail: waiting ? `Enter again to ${modelData.name}` : modelData.detail
                detailColor: waiting ? Theme.ink : Theme.dim
                on: index === root.current
                available: !!modelData.run
            }
        }
        // A copied picture, or what a theme or wallpaper looks like.
        Image {
            id: preview
            anchors.horizontalCenter: parent.horizontalCenter
            y: list.y + list.height + 12
            width: Math.min(implicitWidth, parent.width - 40)
            height: Math.min(implicitHeight, 240)
            visible: status === Image.Ready
            source: root.results[root.current]?.image ?? ""
            // Copied pictures keep their own size, so small ones stay small.
            sourceSize.width: root.results[root.current]?.imageWidth ?? 0
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        MovedArea {
            anchors.fill: list
            onMoved: (x, y) => {
                const index = list.indexAt(x, y + list.contentY);
                if (index >= 0)
                    root.select(index);
            }
            onClicked: mouse => {
                const index = list.indexAt(mouse.x, mouse.y + list.contentY);
                if (index < 0)
                    return;
                root.select(index);
                root.pick();
            }
        }
    }
}
