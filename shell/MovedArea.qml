import QtQuick

// Covers a list and reports the pointer only when it really moves, not when rows change
// under a pointer at rest.
MouseArea {
    property point last: Qt.point(-1, -1)

    signal moved(real x, real y)

    hoverEnabled: true
    onPositionChanged: mouse => {
        const at = Qt.point(mouse.x, mouse.y);
        if (last.x >= 0 && at !== last)
            moved(at.x, at.y);
        last = at;
    }
}
