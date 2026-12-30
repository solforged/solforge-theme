pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property int volume: sink ? Math.round(sink.volume * 100) : -1
    readonly property bool muted: sink?.muted ?? false
    readonly property string device: Pipewire.defaultAudioSink?.description || (Pipewire.defaultAudioSink?.name ?? "")
    // An app is recording from an input, not from a speaker's monitor. Virtual microphones
    // have no `audio` of their own, so the recording stream is what marks a link as sound.
    readonly property bool micLive: Pipewire.linkGroups.values.some(l => l.state === PwLinkState.Active && l.target?.isStream && l.target.audio && l.source && !l.source.isStream && !l.source.isSink && !l.source.audio?.muted)

    // Volume is announced for a moment after it changes, but not while a device settles.
    property bool volumeRecent: false
    property bool armed: false

    onSinkChanged: {
        armed = false;
        volumeRecent = false;
        arm.restart();
    }
    onVolumeChanged: announce()
    onMutedChanged: announce()

    function announce(): void {
        if (!armed || volume < 0)
            return;
        volumeRecent = true;
        settle.restart();
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource, ...Pipewire.linkGroups.values, ...Pipewire.linkGroups.values.map(l => l.source)].filter(o => o)
    }

    Timer {
        id: arm
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }
    Timer {
        id: settle
        interval: 1500
        onTriggered: root.volumeRecent = false
    }
}
