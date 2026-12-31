import QtQuick

// Title-block cells side by side, ruled off from each other and from the row below.
Item {
    id: root

    default property alias cells: row.data

    width: parent.width
    implicitHeight: row.implicitHeight + 1

    Row {
        id: row
    }

    Repeater {
        model: row.children.length - 1

        Rectangle {
            required property int index
            readonly property var child: row.children[index + 1]

            visible: !!child && child.visible && child.x > 0 && child.x < root.width
            x: child?.x ?? 0
            width: 1
            height: root.height
            color: Theme.hair
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.hair
    }
}
