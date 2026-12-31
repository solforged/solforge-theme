import QtQuick

// A ruled scale from 0 to 1, inked up to the value.
Item {
    id: root

    property real value: 0
    property color color: Theme.ink

    implicitHeight: 13

    Repeater {
        model: 41

        Rectangle {
            required property int index

            x: Math.round(index * (root.width - 1) / 40)
            y: 12 - height
            width: 1
            height: index % 10 === 0 ? 10 : 5
            color: root.value > 0 && index / 40 <= root.value ? root.color : Theme.hair
        }
    }
    Rectangle {
        y: 12
        width: root.width
        height: 1
        color: Theme.hair
    }
    Rectangle {
        y: 12
        width: Math.round(root.width * Math.min(1, root.value))
        height: 1
        color: root.color
    }
}
