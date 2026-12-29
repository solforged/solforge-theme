import QtQuick

// One line you can pick. The gold tint marks where you are.
Rectangle {
    id: root

    property string letter
    property string name
    property int nameElide: Text.ElideRight
    property string kind
    property string detail
    property bool on: false
    property bool available: true
    property color detailColor: Theme.dim

    height: Theme.rowHeight
    color: on ? Theme.pick : "transparent"

    Txt {
        anchors.verticalCenter: parent.verticalCenter
        x: 20
        text: root.letter
        color: Theme.dim
    }
    Txt {
        anchors.verticalCenter: parent.verticalCenter
        x: root.letter ? 48 : 20
        width: Math.min(implicitWidth, (root.kind ? kindText.x : detailText.x) - x - Theme.pad)
        text: root.name
        color: !root.available ? Theme.dim : root.on ? Theme.gold : Theme.ink
        elide: root.nameElide
    }
    Txt {
        id: kindText
        anchors.verticalCenter: parent.verticalCenter
        x: 220
        width: detailText.x - x - Theme.pad
        text: root.kind
        color: Theme.dim
        elide: Text.ElideRight
    }
    Txt {
        id: detailText
        anchors.right: parent.right
        anchors.rightMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        text: root.detail
        color: root.detailColor
    }
}
