pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Warms the screen while on. Screenshots and recordings keep their colors. It ends with
// the shell.
Singleton {
    property alias on: hold.running

    Process {
        id: hold
        command: ["hyprsunset", "--temperature", "4000"]
    }
}
