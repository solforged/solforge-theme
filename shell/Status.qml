pragma Singleton

import QtQuick
import Quickshell

// The bar's right-hand words, most urgent first. Red means something failed, ink asks
// for attention, dim is only a note. With nothing to say above a note, it says "ok".
Singleton {
    readonly property var words: {
        const list = [];
        const failed = text => list.push({ text, color: Theme.red });
        const notice = text => list.push({ text, color: Theme.ink });
        const note = text => list.push({ text, color: Theme.dim });

        if (Machine.failedUnits.length > 0)
            failed(`${Machine.failedUnits.length} failed`);
        if (!Load.online)
            failed("offline");

        if (Audio.micLive)
            notice("mic live");
        if (Machine.restartNeeded)
            notice("restart needed");
        if (Machine.unsaved)
            notice("temporary system");
        if (Machine.tailscaleDown)
            notice("tailscale off");
        if (Load.cpuHigh)
            notice(`cpu ${Math.round(Load.cpu)}%`);
        if (Load.memoryHigh)
            notice(`memory ${Math.round(Load.memory)}%`);
        if (Load.gpuHigh)
            notice(`gpu ${Math.round(Load.gpu)}%`);
        if (Load.vramHigh)
            notice(`vram ${Math.round(Load.vram)}%`);
        if (Audio.muted)
            notice("muted");
        else if (Audio.volumeRecent)
            notice(`vol ${Audio.volume}`);

        if (list.length === 0)
            note("ok");
        if (Machine.pending)
            note(`${Machine.pending} not applied`);
        return list;
    }
}
