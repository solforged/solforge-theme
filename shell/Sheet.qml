import QtQuick
import Quickshell

// A sheet that hangs from the bar by a leader line, as on the wallpaper plates. It
// scrolls when it does not fit on the screen.
Overlay {
    id: root

    readonly property var bar: Shell.bars[screen?.name] ?? null
    // x in the bar of what opened it.
    property real from: 0
    required property PickList picks
    // Key -> function, for keys that do something else here.
    property var keys: ({})
    default property alias content: content.data

    Rectangle {
        id: leader
        x: Math.round(Math.max(sheet.x + 1, Math.min(sheet.x + sheet.width - 2, root.from)))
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
        x: Math.round(Math.max(12, Math.min(root.width - width - 12, root.from - width / 2)))
        y: Theme.barHeight + 20
        width: 460
        height: scroll.height + 2
        color: Theme.sheet
        border.color: Theme.gold
        focus: true

        Keys.onPressed: event => {
            const own = root.keys[event.key];
            if (own)
                own();
            else if (event.key === Qt.Key_Escape)
                Shell.close();
            else if (!root.picks.press(event))
                return;
            event.accepted = true;
        }

        // Keeps clicks on the sheet from reaching the close area behind it.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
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
            onContentHeightChanged: {
                const maxY = Math.max(0, contentHeight - height);
                if (contentY > maxY)
                    contentY = maxY;
            }

            Column {
                id: content
                width: parent.width
            }
        }

        Connections {
            target: root.picks

            function onMoved(row: Item): void {
                const top = row.mapToItem(content, 0, 0).y;
                scroll.contentY = Math.max(0, Math.min(top, Math.max(scroll.contentY, top + row.height - scroll.height)));
            }
        }
    }
}
