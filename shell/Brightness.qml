pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The monitor's own brightness in percent, set over its cable. Each message takes about a
// third of a second, so `value` moves at once and the monitor gets the latest one as soon
// as it is ready.
Singleton {
    id: root

    property int value: -1
    // The monitor did not answer.
    property bool silent: false

    property bool known: false
    property double used: 0
    // Steps asked for before the first answer.
    property int early: 0
    property int max: 100
    property int sent: -1

    function change(step: int): void {
        // The monitor has buttons of its own, so ask again after a while.
        if (Date.now() - used > 5000 && !monitor.running)
            known = false;
        used = Date.now();
        if (known)
            value = clamp(value + step);
        else
            early += step;
        Shell.showLevel("brightness");
        talk();
    }

    function clamp(percent: int): int {
        return Math.max(0, Math.min(100, percent));
    }

    function talk(): void {
        if (monitor.running)
            return;
        if (known && value !== sent) {
            sent = value;
            monitor.exec([...monitor.ddcutil, "setvcp", "10", `${Math.round(value * max / 100)}`]);
        } else if (!known && early !== 0) {
            monitor.exec([...monitor.ddcutil, "getvcp", "10", "--brief"]);
        }
    }

    Process {
        id: monitor

        readonly property var ddcutil: ["ddcutil", "--skip-ddc-checks", "--noverify"]

        stdout: StdioCollector {
            id: answer
        }
        onExited: code => {
            // VCP 10 C <current> <maximum>
            const reading = answer.text.match(/^VCP 10 C (\d+) (\d+)/);
            root.silent = code !== 0 || !root.known && !reading;
            if (root.silent) {
                root.known = false;
            } else if (!root.known) {
                root.max = Number(reading[2]);
                root.sent = Math.round(Number(reading[1]) * 100 / root.max);
                root.value = root.clamp(root.sent + root.early);
                root.known = true;
            }
            root.early = 0;
            Qt.callLater(root.talk);
        }
    }
}
