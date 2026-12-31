pragma Singleton

import QtQuick
import Quickshell

// The bar's right-hand words, most urgent first. Red means something failed, ink asks
// for attention, dim is a quiet reminder (pending Nix edits). Quiet when nothing needs saying.
Singleton {
    readonly property var words: {
        const list = [];
        const failed = text => list.push({ text, color: Theme.red });
        const notice = text => list.push({ text, color: Theme.ink });
        const quiet = text => list.push({ text, color: Theme.dim });

        if (Machine.failedUnits.length > 0)
            failed(`${Machine.failedUnits.length} failed`);
        if (!Net.online)
            failed("offline");

        if (Audio.micLive)
            notice("mic live");
        if (Machine.restartNeeded)
            notice("restart needed");
        if (Machine.unsaved)
            notice("temporary system");
        if (Load.cpuHigh)
            notice(`cpu ${Math.round(Load.cpu)}%`);
        if (Load.memoryHigh)
            notice(`memory ${Math.round(Load.memory)}%`);
        if (Load.gpuHigh)
            notice(`gpu ${Math.round(Load.gpu)}%`);
        if (Load.vramHigh)
            notice(`vram ${Math.round(Load.vram)}%`);
        if (Notices.quiet)
            notice("do not disturb");
        if (Awake.on)
            notice("awake");

        if (Machine.pending)
            quiet(Machine.pending);

        return list;
    }
}
