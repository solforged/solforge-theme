pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screenshots, text and colors from the screen, and the recording that is running.
Singleton {
    id: root

    // Since when it records, or null. Picking the region comes before that.
    property var since: null
    readonly property int seconds: since ? Math.max(0, Math.floor((now.date - since) / 1000)) : 0
    readonly property string time: `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`

    readonly property string script: Quickshell.shellPath("capture.sh")
    readonly property var environment: ({
            CAPTURE_SHEET: String(Theme.sheet),
            CAPTURE_LINE: String(Theme.gold),
            CAPTURE_FONT: Theme.font,
            CAPTURE_CODEC: Config.videoCodec
        })

    //   what: "region", "screen", "text", or "color"
    function take(what: string): void {
        whenClear(() => Quickshell.execDetached({
                command: [script, what],
                environment
            }));
    }

    //   what: "region", "screen", or "sound" for the screen with what the speakers play
    function record(what: string): void {
        if (recorder.running)
            return;
        whenClear(() => recorder.exec({
                command: [script, "record", what, Shell.focusedScreen?.name ?? ""],
                environment
            }));
    }

    function stop(): void {
        if (since)
            recorder.signal(15);
    }

    // Keeps the menu and the notices of earlier captures out of this one.
    function whenClear(run: var): void {
        const old = Notices.popups.filter(n => n.capture);
        for (const notice of old)
            notice.leave();
        if (old.length === 0 && Date.now() - Shell.closed > wait.interval) {
            run();
            return;
        }
        wait.run = run;
        wait.restart();
    }

    Timer {
        id: wait

        property var run

        interval: 300
        onTriggered: run()
    }
    SystemClock {
        id: now
        enabled: root.since !== null
        precision: SystemClock.Seconds
    }
    Process {
        id: recorder
        stdout: SplitParser {
            onRead: root.since = new Date()
        }
        onExited: root.since = null
    }
}
