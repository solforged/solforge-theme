pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property var sinkNode: Pipewire.defaultAudioSink
    readonly property var sourceNode: Pipewire.defaultAudioSource
    readonly property var sink: sinkNode?.audio ?? null
    readonly property var source: sourceNode?.audio ?? null
    readonly property int volume: sink ? Math.round(sink.volume * 100) : -1
    readonly property bool muted: sink?.muted ?? false
    readonly property bool micMuted: source?.muted ?? false
    readonly property string device: nodeLabel(sinkNode)
    readonly property string micDevice: nodeLabel(sourceNode)
    // An app is recording from an input, not from a speaker's monitor. Virtual microphones
    // have no `audio` of their own, so the recording stream is what marks a link as sound.
    readonly property bool micLive: Pipewire.linkGroups.values.some(l => l.state === PwLinkState.Active && l.target?.isStream && l.target.audio && l.source && !l.source.isStream && !l.source.isSink && !l.source.audio?.muted)

    readonly property var sinks: Pipewire.nodes.values.filter(n => n && !n.isStream && n.isSink && !!n.audio).sort((a, b) => nodeLabel(a).localeCompare(nodeLabel(b)))
    readonly property var sources: Pipewire.nodes.values.filter(n => n && !n.isStream && !n.isSink && !!n.audio && !(n.name ?? "").endsWith(".monitor")).sort((a, b) => nodeLabel(a).localeCompare(nodeLabel(b)))

    // Volume is announced when it changes, but not while a device settles.
    property bool armed: false

    function nodeLabel(node: var): string {
        return node ? (node.description || node.nickname || node.name || "") : "";
    }

    function setVolume(percent: real): void {
        if (!sink)
            return;
        const clamped = Math.max(0, Math.min(100, Math.round(percent)));
        sink.volume = clamped / 100;
        if (sink.muted && clamped > 0)
            sink.muted = false;
    }

    function step(delta: int): void {
        if (!sink)
            return;
        const base = volume < 0 ? 0 : volume;
        setVolume(base + delta);
    }

    function toggleMute(): void {
        if (sink)
            sink.muted = !sink.muted;
    }

    function toggleMicMute(): void {
        if (source)
            source.muted = !source.muted;
    }

    function setSink(node: var): void {
        if (node)
            Pipewire.preferredDefaultAudioSink = node;
    }

    function setSource(node: var): void {
        if (node)
            Pipewire.preferredDefaultAudioSource = node;
    }

    function openMixer(): void {
        Actions.inTerminal(Config.audio);
        Shell.close();
    }

    onSinkChanged: {
        armed = false;
        arm.restart();
    }
    onVolumeChanged: announce()
    onMutedChanged: announce()

    function announce(): void {
        if (armed && volume >= 0 && Shell.overlay !== "panel")
            Shell.showLevel("volume");
    }

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource, ...root.sinks, ...root.sources, ...Pipewire.linkGroups.values, ...Pipewire.linkGroups.values.map(l => l.source)].filter(o => o)
    }

    Timer {
        id: arm
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }
}
