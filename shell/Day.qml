import QtQuick
import Quickshell
import Quickshell.Wayland

// What hangs from the clock: a month, what is playing, and what is waiting for you.
Sheet {
    id: root

    // Months from this one.
    property int offset: 0
    readonly property date today: now.date
    readonly property date month: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int firstDay: Qt.locale().firstDayOfWeek
    readonly property var player: Media.player

    readonly property var mediaPicks: [
        {
            name: player?.isPlaying ? "pause" : "play",
            detail: "space",
            run: player?.canTogglePlaying ? () => Media.toggle() : null
        },
        {
            name: "next track",
            detail: "",
            run: player?.canGoNext ? () => player.next() : null
        },
        {
            name: "previous track",
            detail: "",
            run: player?.canGoPrevious ? () => player.previous() : null
        },
        {
            line: true
        }
    ]
    readonly property var noticePicks: [
        {
            name: "notifications",
            detail: Notices.list.length > 0 ? `${Notices.list.length}` : "none",
            run: () => Shell.toggle("notices", root.screen)
        },
        {
            name: "do not disturb",
            detail: Notices.quiet ? "on" : "off",
            run: () => Notices.quiet = !Notices.quiet
        }
    ]

    function time(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        const two = n => `${n}`.padStart(2, "0");
        return s >= 3600 ? `${Math.floor(s / 3600)}:${two(Math.floor(s / 60) % 60)}:${two(s % 60)}` : `${Math.floor(s / 60)}:${two(s % 60)}`;
    }

    from: bar?.clockCenter ?? width / 2
    picks: list
    keys: ({
            [Qt.Key_Left]: () => offset--,
            [Qt.Key_Right]: () => offset++,
            [Qt.Key_Home]: () => offset = 0,
            [Qt.Key_Space]: () => Media.toggle()
        })
    WlrLayershell.namespace: "solforge:day"

    SystemClock {
        id: now
        precision: SystemClock.Minutes
    }

    Item {
        id: calendar

        readonly property real column: (width - 40) / 7

        width: 458
        height: grid.y + grid.height + 14

        WheelHandler {
            // Touchpads send a month's worth in small parts.
            property real turned: 0

            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                turned += event.angleDelta.y;
                const months = Math.trunc(turned / 120);
                turned -= months * 120;
                root.offset -= months;
            }
        }

        Label {
            x: 20
            y: 14
            text: Qt.formatDate(root.month, "MMMM yyyy")
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 4

            Repeater {
                model: [
                    {
                        text: "today",
                        run: () => root.offset = 0,
                        shown: root.offset !== 0
                    },
                    {
                        text: "<",
                        run: () => root.offset--,
                        shown: true
                    },
                    {
                        text: ">",
                        run: () => root.offset++,
                        shown: true
                    }
                ]

                MouseArea {
                    id: step

                    required property var modelData

                    visible: modelData.shown
                    width: word.implicitWidth + 16
                    height: 30
                    hoverEnabled: true
                    onClicked: modelData.run()

                    Txt {
                        id: word
                        anchors.centerIn: parent
                        text: step.modelData.text
                        color: step.containsMouse ? Theme.gold : Theme.dim
                    }
                }
            }
        }

        Grid {
            id: grid
            x: 20
            y: 40
            columns: 7

            Repeater {
                model: 7

                Label {
                    required property int index

                    width: calendar.column
                    height: 22
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName((root.firstDay + index) % 7, Locale.ShortFormat).slice(0, 2)
                }
            }
            // Always six weeks, so the sheet keeps its height from month to month.
            Repeater {
                model: 42

                Item {
                    id: day

                    required property int index
                    readonly property date date: new Date(root.month.getFullYear(), root.month.getMonth(), 1 + index - (root.month.getDay() - root.firstDay + 7) % 7)
                    readonly property bool isToday: date.toDateString() === root.today.toDateString()

                    width: calendar.column
                    height: 28

                    Rectangle {
                        visible: day.isToday
                        anchors.centerIn: parent
                        width: 32
                        height: 24
                        color: Theme.pick
                        border.color: Theme.gold
                    }
                    Txt {
                        anchors.centerIn: parent
                        text: day.date.getDate()
                        color: day.isToday ? Theme.gold : day.date.getMonth() === root.month.getMonth() ? Theme.ink : Theme.dim
                        opacity: day.date.getMonth() === root.month.getMonth() ? 1 : 0.55
                    }
                }
            }
        }
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.hair
        }
    }

    Column {
        visible: !!root.player
        x: 20
        width: 418
        topPadding: 12
        bottomPadding: 4
        spacing: 6

        Item {
            width: parent.width
            height: state_.height

            Label {
                id: state_
                text: root.player?.isPlaying ? "playing" : "paused"
            }
            Txt {
                anchors.right: parent.right
                text: root.player?.identity ?? ""
                color: Theme.dim
                font.pixelSize: Theme.noteSize
            }
        }
        Txt {
            width: parent.width
            text: root.player?.trackTitle ?? ""
            wrapMode: Text.Wrap
        }
        Txt {
            visible: text !== ""
            width: parent.width
            text: root.player?.trackArtist ?? ""
            color: Theme.dim
            wrapMode: Text.Wrap
        }
        Item {
            id: progress

            readonly property real length: root.player?.lengthSupported ? root.player.length : 0

            visible: length > 0 && !!root.player?.positionSupported
            width: parent.width
            height: 22

            // Players do not announce their position.
            Timer {
                running: progress.visible && !!root.player?.isPlaying
                interval: 1000
                repeat: true
                onTriggered: root.player.positionChanged()
            }
            Txt {
                id: played
                y: 3
                text: root.time(root.player?.position ?? 0)
                color: Theme.dim
                font.pixelSize: Theme.noteSize
            }
            Txt {
                id: total
                anchors.right: parent.right
                y: 3
                text: root.time(progress.length)
                color: Theme.dim
                font.pixelSize: Theme.noteSize
            }
            Ruler {
                id: ruler
                // Room for the longest time, so the ruler does not move as it plays.
                x: total.width + Theme.pad
                y: 3
                width: parent.width - 2 * x
                value: progress.length > 0 ? (root.player?.position ?? 0) / progress.length : 0
            }
            MouseArea {
                anchors.fill: ruler
                anchors.margins: -4
                enabled: !!root.player?.canSeek
                onClicked: mouse => root.player.position = Math.max(0, Math.min(1, (mouse.x - 4) / ruler.width)) * progress.length
            }
        }
    }

    Item {
        width: 1
        height: 8
    }
    PickList {
        id: list
        items: root.player ? [...root.mediaPicks, ...root.noticePicks] : root.noticePicks
        onPicked: item => item.run?.()
    }
    Item {
        width: 1
        height: 10
    }
}
