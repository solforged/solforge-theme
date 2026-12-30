import QtQuick

// A notification as written: who and when, what, and what can be done about it.
// Click opens it, right click dismisses it.
Rectangle {
    id: root

    required property var notice
    property int bodyLines: 6

    signal opened

    implicitHeight: Math.ceil(content.implicitHeight) + 25
    color: Theme.sheet

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                root.notice.source.dismiss();
                return;
            }
            root.opened();
            root.notice.choose(root.notice.action);
        }
    }

    Column {
        id: content
        x: Theme.pad
        y: 11
        width: parent.width - Theme.pad * 2
        spacing: 5

        Item {
            width: parent.width
            height: who.height

            Label {
                id: who
                width: parent.width - time.width - Theme.pad
                text: root.notice.urgent ? `${root.notice.app}, urgent` : root.notice.app
                color: root.notice.urgent ? Theme.red : Theme.dim
                elide: Text.ElideRight
            }
            Label {
                id: time
                anchors.right: parent.right
                text: Qt.formatDateTime(root.notice.time, "HH:mm")
            }
        }
        Txt {
            width: parent.width
            visible: text !== ""
            text: root.notice.summary
            wrapMode: Text.Wrap
            maximumLineCount: 3
            elide: Text.ElideRight
        }
        Txt {
            width: parent.width
            visible: text !== ""
            text: root.notice.body
            color: Theme.dim
            font.pixelSize: Theme.noteSize
            lineHeight: 1.15
            wrapMode: Text.Wrap
            maximumLineCount: root.bodyLines
            elide: Text.ElideRight
        }
        Image {
            width: Math.min(implicitWidth, parent.width)
            height: Math.min(implicitHeight, 140)
            visible: status === Image.Ready
            source: root.notice.picture ? `file://${root.notice.picture}` : ""
            sourceSize.width: 1200
            fillMode: Image.PreserveAspectFit
            horizontalAlignment: Image.AlignLeft
            asynchronous: true
        }
        Flow {
            width: parent.width
            visible: root.notice.choices.length > 0
            topPadding: 3
            spacing: 18

            Repeater {
                model: root.notice.choices

                Txt {
                    required property var modelData

                    text: modelData.text
                    color: area.containsMouse ? Theme.gold : Theme.ink
                    font.underline: true

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        anchors.margins: -5
                        hoverEnabled: true
                        onClicked: {
                            root.opened();
                            root.notice.choose(parent.modelData);
                        }
                    }
                }
            }
        }
    }
}
