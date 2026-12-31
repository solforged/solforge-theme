import QtQuick

// Something in the bar to click. Gold while the pointer is on it or what it opened is open.
MouseArea {
    property bool open: false
    readonly property bool on: containsMouse || open

    signal activated(int button)

    height: Theme.barHeight
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    onClicked: mouse => activated(mouse ? mouse.button : Qt.LeftButton)
}
