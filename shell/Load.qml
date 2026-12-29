pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory, GPU, and whether the machine has a default route. -1 means not known.
Singleton {
    id: root

    property real cpu: -1
    property real memoryUsed: -1
    property real memoryTotal: -1
    property real gpu: -1
    property real vram: -1
    property bool online: true

    readonly property real memory: memoryTotal > 0 ? memoryUsed / memoryTotal * 100 : -1
    readonly property bool cpuHigh: cpuWatch.sustained
    readonly property bool memoryHigh: memoryWatch.sustained
    readonly property bool gpuHigh: gpuWatch.sustained
    readonly property bool vramHigh: vramWatch.sustained

    property var lastCpu: null

    // True once `value` has stayed at 90 or more for 30 seconds without a break.
    component Sustain: QtObject {
        id: sustain

        property real value: -1
        property bool sustained: false
        readonly property bool high: value >= 90
        readonly property Timer timer: Timer {
            interval: 30000
            running: sustain.high
            onTriggered: sustain.sustained = true
        }

        onHighChanged: if (!high)
            sustained = false
    }

    Sustain {
        id: cpuWatch
        value: root.cpu
    }
    Sustain {
        id: memoryWatch
        value: root.memory
    }
    Sustain {
        id: gpuWatch
        value: root.gpu
    }
    Sustain {
        id: vramWatch
        value: root.vram
    }

    function readCpu(text: string): void {
        const t = text.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
        if (t.length < 8)
            return;
        const now = {
            idle: t[3] + t[4],
            total: t.reduce((a, b) => a + b, 0)
        };
        if (lastCpu && now.total > lastCpu.total)
            cpu = (1 - (now.idle - lastCpu.idle) / (now.total - lastCpu.total)) * 100;
        lastCpu = now;
    }

    function readMemory(text: string): void {
        const kb = key => Number(text.match(new RegExp(`^${key}:\\s+(\\d+)`, "m"))?.[1] ?? -1);
        const total = kb("MemTotal");
        const available = kb("MemAvailable");
        if (total < 0 || available < 0)
            return;
        memoryTotal = total * 1024;
        memoryUsed = (total - available) * 1024;
    }

    function hasRoute(v4: string, v6: string): bool {
        return v4.split("\n").some(l => l.split("\t")[1] === "00000000") || v6.split("\n").some(l => l.startsWith("0".repeat(32) + " 00") && !l.trim().endsWith(" lo"));
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            meminfo.reload();
            route4.reload();
            route6.reload();
        }
    }

    FileView {
        id: stat
        path: "/proc/stat"
        onLoaded: root.readCpu(text())
    }
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: root.readMemory(text())
    }
    FileView {
        id: route4
        path: "/proc/net/route"
        onLoaded: root.online = root.hasRoute(text(), route6.text())
    }
    FileView {
        id: route6
        path: "/proc/net/ipv6_route"
        printErrors: false
    }

    // One long-lived reader; without an NVIDIA driver it exits and the GPU stays unknown.
    Process {
        running: true
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && exec nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits -l 3"]
        stdout: SplitParser {
            onRead: line => {
                const [busy, used, total] = line.split(",").map(Number);
                root.gpu = isNaN(busy) ? -1 : busy;
                root.vram = total > 0 ? used / total * 100 : -1;
            }
        }
    }
}
