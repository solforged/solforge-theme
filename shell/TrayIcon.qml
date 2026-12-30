import QtQuick
import QtQuick.Effects

// An app's icon in shades of one color. Apps draw them white for dark bars, which would
// not show on a light one, and their own colors would mean something here.
Item {
    id: root

    property alias source: image.source
    property color color: Theme.dim

    implicitWidth: 16
    implicitHeight: 16

    Image {
        id: image
        anchors.fill: parent
        sourceSize: Qt.size(64, 64)
        fillMode: Image.PreserveAspectFit
        mipmap: true
        visible: false
    }
    // Black comes out as a third of the color, so a black icon still shows.
    MultiEffect {
        anchors.fill: parent
        source: image
        contrast: -0.35
        brightness: 0.175
        colorization: 1
        colorizationColor: root.color
    }
}
