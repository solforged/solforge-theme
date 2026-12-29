import QtQuick

// One title-block cell: a small label over a value, with an optional note. Text wraps
// rather than being cut, and the cell grows with it.
Item {
    id: root

    property string label
    property string value
    property string note
    property color labelColor: Theme.dim
    property color noteColor: Theme.dim
    property int valueSize: Theme.textSize

    implicitHeight: body.implicitHeight + 20

    Column {
        id: body
        x: Theme.pad
        y: 10
        width: root.width - Theme.pad - 6
        spacing: 3

        Label {
            text: root.label
            color: root.labelColor
        }
        Txt {
            width: parent.width
            text: root.value || "—"
            font.pixelSize: root.valueSize
            wrapMode: Text.Wrap
        }
        Txt {
            width: parent.width
            visible: text !== ""
            text: root.note
            color: root.noteColor
            font.pixelSize: Theme.noteSize
            wrapMode: Text.Wrap
        }
    }
}
