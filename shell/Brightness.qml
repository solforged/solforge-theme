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
    // Absolute target asked for before the monitor's maximum is known.
    property int target: -1
    property int max: 100
    property int sent: -1

    function change(step: int): void {
        // The monitor has buttons of its own, so ask again after a while.
        if (Date.now() - used > 5000 && !monitor.running)
            known = false;
        used = Date.now();
        target = -1;
        if (known)
            value = clamp(value + step);
        else
            early += step;
        if (Shell.overlay !== "panel")
            Shell.showLevel("brightness");
        talk();
    }

    function set(percent: real): void {
        const clamped = clamp(Math.round(percent));
        used = Date.now();
        early = 0;
        value = clamped;
        if (!known)
            target = clamped;
        talk();
    }

    function probe(): void {
        if (known || monitor.running)
            return;
        used = Date.now();
        monitor.exec([...monitor.ddcutil, "getvcp", "10", "--brief"]);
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
        } else if (!known && (early !== 0 || target >= 0)) {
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
                root.value = root.target >= 0 ? root.clamp(root.target) : root.clamp(root.sent + root.early);
                root.known = true;
            }
            root.early = 0;
            root.target = -1;
            Qt.callLater(root.talk);
        }
    }
}
