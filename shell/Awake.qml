pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// While on, the computer does not count as idle, so the screen stays on and unlocked.
// Suspending still works. It ends with the shell.
Singleton {
    property alias on: hold.running

    Process {
        id: hold
        command: ["systemd-inhibit", "--what=idle", "--who=Solforge", "--why=Keep awake", "sleep", "infinity"]
    }
}
