import QtQuick
import Quickshell.Wayland

// Every notification not yet dealt with. Enter opens one, Delete dismisses it.
Overlay {
    id: root

    readonly property string letters: "ab"
    readonly property var actions: [
        {
            name: "clear all",
            detail: `${Notices.list.length}`,
            run: Notices.list.length > 0 ? () => Notices.clear() : null
        },
        {
            name: "do not disturb",
            detail: Notices.quiet ? "on" : "off",
            run: () => Notices.quiet = !Notices.quiet
        }
    ]

    // Popups repeat what this shows, including one that comes in while it is open.
    readonly property int popped: Notices.popups.length
    onPoppedChanged: Qt.callLater(Notices.seen)
    Component.onCompleted: {
        Notices.seen();
        sheet.chosen = Notices.list[0] ?? null;
    }

    WlrLayershell.namespace: "solforge:notices-list"

    Rectangle {
        id: sheet

        // The notification itself, so one that comes in does not move the selection.
        property var chosen: null
        readonly property int current: Math.max(0, Notices.list.indexOf(chosen))

        function move(step: int): void {
            const n = Notices.list.length;
            if (n === 0)
                return;
            chosen = Notices.list[(current + step + n) % n];
            const item = rows.itemAt(current);
            scroll.contentY = Math.max(0, Math.min(item.y, Math.max(scroll.contentY, item.y + item.height - scroll.height)));
        }

        anchors.right: parent.right
        anchors.rightMargin: 12
        y: Theme.barHeight + 20
        width: 460
        height: footer.y + footer.height + 1
        color: Theme.sheet
        border.color: Theme.gold
        focus: true

        Keys.onPressed: event => {
            const notice = Notices.list[current] ?? null;
            const action = event.text ? root.actions[root.letters.indexOf(event.text)] : undefined;
            if (event.key === Qt.Key_Escape)
                Shell.close();
            else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                move(1);
            else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                move(-1);
            else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && notice) {
                Shell.close();
                notice.choose(notice.action);
            } else if ((event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) && notice) {
                chosen = Notices.list[current + 1] ?? Notices.list[current - 1] ?? null;
                notice.source.dismiss();
            } else if (action?.run)
                action.run();
            else
                return;
            event.accepted = true;
        }

        // Keeps clicks on the list from reaching the close area behind it.
        MouseArea {
            anchors.fill: parent
        }

        Label {
            x: Theme.pad
            y: 11
            text: "notifications"
        }
        Txt {
            anchors.right: parent.right
            anchors.rightMargin: Theme.pad
            y: 9
            text: Notices.list.length > 0 ? "Enter opens, Delete dismisses" : "none"
            color: Theme.dim
            font.pixelSize: Theme.noteSize
        }

        Flickable {
            id: scroll
            x: 1
            y: 36
            width: parent.width - 2
            height: Math.min(contentHeight, root.height - sheet.y - 36 - footer.height - 24)
            contentHeight: notices.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: notices
                width: parent.width

                Repeater {
                    id: rows
                    model: Notices.list

                    NoticeView {
                        required property var modelData
                        required property int index

                        notice: modelData
                        width: notices.width
                        bodyLines: 40
                        color: sheet.current === index ? Theme.pick : Theme.sheet
                        onOpened: Shell.close()

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theme.hair
                        }
                    }
                }
            }
        }

        Column {
            id: footer
            x: 1
            y: scroll.y + scroll.height
            width: parent.width - 2
            bottomPadding: 10

            Rectangle {
                width: parent.width
                height: 1
                color: Theme.hair
            }
            Item {
                width: 1
                height: 10
            }
            Repeater {
                model: root.actions

                PickRow {
                    required property var modelData
                    required property int index

                    width: footer.width
                    letter: root.letters[index]
                    name: modelData.name
                    detail: modelData.detail
                    on: pointer.containsMouse && available
                    available: !!modelData.run

                    MouseArea {
                        id: pointer
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: parent.modelData.run?.()
                    }
                }
            }
        }
    }
}
