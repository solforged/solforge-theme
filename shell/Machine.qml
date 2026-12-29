pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// What NixOS and the config checkout know about this machine, read by facts.sh.
// A fact that could not be read is missing from `facts`, never guessed.
Singleton {
    id: root

    property var facts: ({})

    readonly property int generation: num("generation")
    readonly property int previous: num("previous")
    readonly property bool unsaved: facts.unsaved === "1"
    readonly property bool restartNeeded: facts.restart === "1"
    readonly property var failedUnits: (facts.failed ?? "").split(" ").filter(u => u)
    readonly property bool tailscaleDown: "tailscale" in facts && facts.tailscale !== "Running"
    // Edits Nix would build: changes to tracked files, and commits newer than the running system.
    readonly property int edits: num("edits")
    readonly property int commits: num("commits")
    readonly property string pending: [count(commits, "commit"), count(edits, "edit")].filter(s => s).join(", ")
    // Only a readable checkout that contains the running revision can say nothing is pending.
    readonly property bool comparable: "edits" in facts && "commits" in facts

    function num(key: string): int {
        return parseInt(facts[key] ?? "0") || 0;
    }

    function count(n: int, noun: string): string {
        return n > 0 ? `${n} ${noun}${n === 1 ? "" : "s"}` : "";
    }

    function refresh(): void {
        read.running = true;
    }

    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: read
        command: [Quickshell.shellPath("facts.sh"), Config.repo]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=");
                    if (at > 0)
                        next[line.slice(0, at)] = line.slice(at + 1);
                }
                root.facts = next;
            }
        }
    }
}
