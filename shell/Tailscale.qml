pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Tailscale connection and exit-node (including Mullvad) state, read from the local
// tailscale CLI. Unknown when tailscale is not installed or its daemon is unreachable.
Singleton {
    id: root

    property bool available: false
    property string backendState: ""
    property string tailnet: ""
    property string selfName: ""
    property string selfIp: ""
    property var health: []
    property bool hasMullvad: false
    property var exitNode: null
    property var locations: []
    property var allowLan: null
    property string autoExitNode: ""
    property string busyLabel: ""
    property string error: ""

    readonly property bool busy: busyLabel !== ""
    readonly property bool connected: available && backendState === "Running"
    readonly property bool down: available && backendState !== "" && !connected
    readonly property bool exitActive: connected && !!exitNode
    readonly property bool exitOffline: exitActive && !exitNode.online
    readonly property bool mullvadActive: exitActive && !!exitNode.mullvad
    readonly property bool autoExit: exitActive && autoExitNode !== ""
    readonly property bool canToggleExit: available && backendState !== "NeedsLogin" && (exitActive || locations.length > 0 || !connected)

    readonly property string stateLabel: {
        if (!available || backendState === "")
            return "";
        if (backendState === "Running")
            return "connected";
        if (backendState === "Stopped")
            return "off";
        if (backendState === "NeedsLogin")
            return "needs login";
        if (backendState === "Starting")
            return "starting";
        return backendState.toLowerCase();
    }

    // Target used when quick-toggling Mullvad on: remembers the last chosen exit node if
    // it is still available and online, otherwise falls back to Tailscale's auto selection.
    readonly property string quickTarget: {
        const saved = file_.lastExit;
        if (!saved || saved === "auto:any")
            return "auto:any";
        const match = locations.find(loc => loc.targets.includes(saved) && loc.online);
        return match ? match.target : "auto:any";
    }
    readonly property string quickLabel: {
        if (quickTarget === "auto:any")
            return "nearest";
        return locations.find(loc => loc.target === quickTarget)?.shortLabel ?? "nearest";
    }

    readonly property string barText: {
        if (!available)
            return "";
        if (busy)
            return busyLabel;
        if (exitOffline)
            return "exit offline";
        if (exitActive)
            return mullvadActive ? (exitNode.shortLabel ? `mullvad  ${exitNode.shortLabel}` : "mullvad") : `exit  ${exitNode.shortLabel}`;
        if (connected)
            return "tailscale";
        if (backendState === "NeedsLogin")
            return "tailscale login";
        if (backendState === "Starting")
            return "tailscale starting";
        return "tailscale off";
    }

    readonly property color barColor: {
        if (exitOffline)
            return Theme.red;
        if (busy)
            return Theme.dim;
        if (exitActive || down)
            return Theme.ink;
        return Theme.dim;
    }

    readonly property string summary: {
        if (!available)
            return "unavailable";
        if (exitOffline)
            return `exit offline, ${exitNode.label}`;
        if (exitActive)
            return mullvadActive ? `mullvad, ${exitNode.label}` : `exit, ${exitNode.label}`;
        return stateLabel || "unknown";
    }

    function isMullvad(peer: var): bool {
        const dns = (peer.DNSName ?? "").replace(/\.$/, "");
        const tags = peer.Tags ?? [];
        return dns.endsWith(".mullvad.ts.net") || tags.includes("tag:mullvad-exit-node");
    }

    function cleanDns(peer: var): string {
        return (peer.DNSName ?? "").replace(/\.$/, "");
    }

    function peerTarget(peer: var): string {
        return cleanDns(peer) || peer.TailscaleIPs?.[0] || peer.HostName || "";
    }

    function describePeer(peer: var, status: var): var {
        const dns = cleanDns(peer);
        const host = peer.HostName ?? "";
        const ip = peer.TailscaleIPs?.[0] ?? (status?.TailscaleIPs?.[0] ?? "").replace(/\/.*$/, "");
        const country = peer.Location?.Country ?? "";
        const city = peer.Location?.City ?? "";
        const mullvad = isMullvad(peer);
        const shortLabel = city ? city.split(",")[0] : (host || ip);
        return {
            id: peer.ID ?? status?.ID ?? "",
            hostName: host,
            dnsName: dns,
            ip,
            online: status ? !!status.Online : !!peer.Online,
            mullvad,
            country,
            city,
            label: city || host || ip,
            shortLabel
        };
    }

    function buildLocations(peers: var, activeId: string): var {
        const personal = [];
        const groups = new Map();

        for (const peer of peers) {
            const isActive = !!peer.ExitNode || (activeId !== "" && peer.ID === activeId);
            if (!peer.ExitNodeOption && !isActive)
                continue;
            const target = peerTarget(peer);
            if (!target)
                continue;
            const mullvad = isMullvad(peer);
            const country = peer.Location?.Country ?? "";
            const city = peer.Location?.City ?? "";
            const priority = Number(peer.Location?.Priority ?? 0);
            const online = !!peer.Online;

            if (!mullvad) {
                const name = peer.HostName || target;
                personal.push({
                    name,
                    shortLabel: name,
                    country: "",
                    mullvad: false,
                    online,
                    active: isActive,
                    target,
                    targets: [target],
                    priority
                });
                continue;
            }

            const key = city || country ? `${country}\0${city}` : target;
            const entry = {
                target,
                online,
                active: isActive,
                priority,
                hostName: peer.HostName ?? target
            };
            if (!groups.has(key)) {
                groups.set(key, {
                    name: city || peer.HostName || target,
                    shortLabel: city ? city.split(",")[0] : (peer.HostName || target),
                    country,
                    mullvad: true,
                    best: entry,
                    targets: [target]
                });
            } else {
                const group = groups.get(key);
                group.targets.push(target);
                const cur = group.best;
                // Prefer the active peer, then an online peer, then higher priority, then name.
                const better = entry.active && !cur.active
                    || entry.active === cur.active && (
                        entry.online && !cur.online
                        || entry.online === cur.online && (
                            entry.priority > cur.priority
                            || entry.priority === cur.priority && entry.hostName.localeCompare(cur.hostName) < 0
                        )
                    );
                if (better)
                    group.best = entry;
            }
        }

        personal.sort((a, b) => a.name.localeCompare(b.name));
        const mullvadList = [...groups.values()].map(g => ({
            name: g.name,
            shortLabel: g.shortLabel,
            country: g.country,
            mullvad: true,
            online: g.best.online,
            active: g.best.active,
            target: g.best.target,
            targets: g.targets
        }));
        mullvadList.sort((a, b) => a.country.localeCompare(b.country) || a.name.localeCompare(b.name));
        return [...personal, ...mullvadList];
    }

    function applyStatus(raw: string): bool {
        const trimmed = raw.trim();
        if (!trimmed.startsWith("{"))
            return false;
        let data;
        try {
            data = JSON.parse(trimmed);
        } catch (e) {
            return false;
        }
        available = true;
        backendState = data.BackendState ?? "";
        tailnet = data.CurrentTailnet?.Name || data.MagicDNSSuffix || "";
        selfName = data.Self?.HostName ?? "";
        selfIp = data.Self?.TailscaleIPs?.[0] ?? "";
        health = Array.isArray(data.Health) ? data.Health.filter(h => h) : [];

        const peers = Object.values(data.Peer ?? {});
        const exitStatus = data.ExitNodeStatus ?? null;
        const activeId = exitStatus?.ID ?? "";
        const activePeer = peers.find(p => p.ExitNode || (activeId !== "" && p.ID === activeId)) ?? null;

        if (activePeer) {
            exitNode = describePeer(activePeer, exitStatus);
        } else if (exitStatus) {
            const ip = (exitStatus.TailscaleIPs?.[0] ?? "").replace(/\/.*$/, "");
            exitNode = {
                id: activeId,
                hostName: "",
                dnsName: "",
                ip,
                online: !!exitStatus.Online,
                mullvad: false,
                country: "",
                city: "",
                label: ip || activeId,
                shortLabel: ip || activeId
            };
        } else {
            exitNode = null;
        }

        const caps = data.Self?.Capabilities ?? [];
        locations = buildLocations(peers, activeId);
        hasMullvad = caps.includes("mullvad") || locations.some(l => l.mullvad);
        return true;
    }

    function applyPrefs(raw: string): void {
        const trimmed = raw.trim();
        if (!trimmed.startsWith("{"))
            return;
        try {
            const prefs = JSON.parse(trimmed);
            if (typeof prefs.ExitNodeAllowLANAccess === "boolean")
                allowLan = prefs.ExitNodeAllowLANAccess;
            autoExitNode = typeof prefs.AutoExitNode === "string" ? prefs.AutoExitNode : "";
        } catch (e) {
            // Optional debug output; ignore parse errors.
        }
    }

    function rememberExit(target: string): void {
        if (!target || file_.lastExit === target)
            return;
        file_.lastExit = target;
        store.writeAdapter();
    }

    function refresh(): void {
        if (busy)
            return;
        if (!statusRead.running)
            statusRead.running = true;
    }

    function runAction(label: string, command: var): void {
        if (act.running)
            return;
        error = "";
        busyLabel = label;
        settle.stop();
        act.exec(command);
    }

    function login(): void {
        Actions.inTerminal(["tailscale", "up"]);
    }

    function connect(): void {
        if (backendState === "NeedsLogin") {
            login();
            return;
        }
        runAction("tailscale…", ["timeout", "15", "tailscale", "up"]);
    }

    function disconnect(): void {
        runAction("tailscale…", ["timeout", "10", "tailscale", "down"]);
    }

    function toggle(): void {
        if (connected)
            disconnect();
        else
            connect();
    }

    function setExitNode(target: string): void {
        if (!target) {
            clearExitNode();
            return;
        }
        if (backendState === "NeedsLogin") {
            login();
            return;
        }
        rememberExit(target);
        const label = hasMullvad ? "mullvad…" : "exit…";
        if (connected)
            runAction(label, ["timeout", "15", "tailscale", "set", `--exit-node=${target}`]);
        else
            runAction(label, ["sh", "-c", 'timeout 15 tailscale up && exec timeout 15 tailscale set --exit-node="$1"', "tailscale", target]);
    }

    function useAutoExit(): void {
        setExitNode("auto:any");
    }

    function clearExitNode(): void {
        runAction(mullvadActive ? "mullvad…" : "exit…", ["timeout", "15", "tailscale", "set", "--exit-node="]);
    }

    function toggleExit(): void {
        if (exitActive)
            clearExitNode();
        else
            setExitNode(quickTarget);
    }

    function toggleAllowLan(): void {
        const next = allowLan === false;
        runAction("tailscale…", ["timeout", "15", "tailscale", "set", `--exit-node-allow-lan-access=${next}`]);
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // Re-read shortly after a change, while tailscaled resolves an automatic exit node.
    Timer {
        id: settle
        interval: 1200
        onTriggered: root.refresh()
    }

    Process {
        id: statusRead
        command: ["sh", "-c", "command -v tailscale >/dev/null || exit 127; exec tailscale status --json"]
        stdout: StdioCollector {
            id: statusOut
        }
        onExited: code => {
            if (root.applyStatus(statusOut.text)) {
                if (!prefsRead.running)
                    prefsRead.running = true;
            } else {
                root.available = false;
                root.backendState = "";
                root.hasMullvad = false;
                root.exitNode = null;
                root.locations = [];
                root.health = [];
                root.allowLan = null;
                root.autoExitNode = "";
            }
        }
    }

    Process {
        id: prefsRead
        command: ["sh", "-c", "command -v tailscale >/dev/null || exit 127; exec tailscale debug prefs"]
        stdout: StdioCollector {
            id: prefsOut
        }
        onExited: code => {
            if (code === 0)
                root.applyPrefs(prefsOut.text);
        }
    }

    Process {
        id: act
        stdout: StdioCollector {
            id: actOut
        }
        stderr: StdioCollector {
            id: actErr
        }
        onExited: code => {
            root.busyLabel = "";
            if (code !== 0) {
                const detail = actErr.text.trim() || actOut.text.trim() || (code === 124 ? "timed out" : `exit code ${code}`);
                root.error = detail;
                Quickshell.execDetached(["notify-send", "--app-name=Solforge", "--urgency=critical", "Tailscale", detail]);
            }
            Qt.callLater(root.refresh);
            settle.restart();
        }
    }

    FileView {
        id: store
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/solforge-shell/tailscale.json"
        blockLoading: true
        printErrors: false

        JsonAdapter {
            id: file_

            property string lastExit: "auto:any"
        }
    }
}
