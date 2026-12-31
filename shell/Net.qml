pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking as QsNet

// Network interfaces, default route, IPv4 addresses, and Wi-Fi networks via NetworkManager.
Singleton {
    id: root

    property bool online: true
    property string defaultInterface: ""
    property var ips: ({})
    property string error: ""

    readonly property var devices: QsNet.Networking.devices.values
    readonly property var wiredDevices: devices.filter(d => d && d.type === QsNet.DeviceType.Wired)
    readonly property var wifiDevices: devices.filter(d => d && d.type === QsNet.DeviceType.Wifi)

    readonly property var wiredDevice: wiredDevices.find(d => d.name === defaultInterface && d.connected) ?? wiredDevices.find(d => d.connected) ?? wiredDevices[0] ?? null
    readonly property var wifiDevice: wifiDevices.find(d => d.name === defaultInterface && d.connected) ?? wifiDevices.find(d => d.connected) ?? wifiDevices[0] ?? null

    readonly property bool wiredConnected: !!wiredDevice?.connected
    readonly property bool wifiConnected: !!wifiDevice?.connected
    readonly property bool wifiAvailable: !!wifiDevice
    readonly property bool wifiEnabled: QsNet.Networking.wifiEnabled

    readonly property var activeWifi: {
        const list = wifiDevice?.networks?.values ?? [];
        return list.find(n => n && n.connected) ?? null;
    }
    readonly property string wifiSsid: activeWifi?.name ?? ""
    readonly property int wifiSignal: activeWifi ? signalPercent(activeWifi.signalStrength) : -1
    readonly property int wiredSpeed: wiredDevice?.linkSpeed ?? 0

    readonly property string primaryKind: {
        if (!online)
            return "offline";
        if (wiredDevice && wiredConnected && defaultInterface === wiredDevice.name)
            return "wired";
        if (wifiDevice && wifiConnected && defaultInterface === wifiDevice.name)
            return "wifi";
        if (wiredConnected)
            return "wired";
        if (wifiConnected)
            return "wifi";
        return "wired";
    }

    readonly property string primaryLabel: {
        if (primaryKind === "offline")
            return "offline";
        if (primaryKind === "wifi")
            return wifiSsid || "wi-fi";
        if (primaryKind === "wired")
            return "wired";
        return "";
    }

    readonly property string wiredIp: wiredDevice ? (ips[wiredDevice.name] ?? "") : ""
    readonly property string wifiIp: wifiDevice ? (ips[wifiDevice.name] ?? "") : ""
    readonly property string primaryIp: ips[defaultInterface] ?? (primaryKind === "wifi" ? wifiIp : wiredIp)

    readonly property string primaryNote: {
        if (primaryKind === "offline")
            return "no route";
        const parts = [];
        if (primaryIp)
            parts.push(primaryIp);
        if (primaryKind === "wired") {
            if (wifiConnected && wifiSsid)
                parts.push(`wi-fi ${wifiSsid}`);
            else if (wiredSpeed > 0)
                parts.push(formatSpeed(wiredSpeed));
        } else if (primaryKind === "wifi") {
            if (wifiSignal >= 0)
                parts.push(`${wifiSignal}%`);
        }
        return parts.join(" · ");
    }

    // Deduplicated visible Wi-Fi networks: active first, then saved, then by signal.
    readonly property var wifiNetworks: {
        const raw = wifiDevice?.networks?.values ?? [];
        const byName = {};
        for (const n of raw) {
            if (!n || !n.name)
                continue;
            const prev = byName[n.name];
            if (!prev || n.connected || (!prev.connected && signalPercent(n.signalStrength) > signalPercent(prev.signalStrength)))
                byName[n.name] = n;
        }
        const list = Object.values(byName);
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            const diff = signalPercent(b.signalStrength) - signalPercent(a.signalStrength);
            return diff !== 0 ? diff : a.name.localeCompare(b.name);
        });
        return list;
    }

    readonly property bool scanning: Shell.overlay === "panel" && Shell.panelView === "network" && !!wifiDevice && wifiEnabled

    function signalPercent(raw: real): int {
        if (isNaN(raw) || raw < 0)
            return -1;
        return Math.max(0, Math.min(100, Math.round(raw > 1 ? raw : raw * 100)));
    }

    function formatSpeed(mbps: int): string {
        if (mbps <= 0)
            return "";
        if (mbps >= 1000) {
            const gbps = mbps / 1000;
            return `${Number.isInteger(gbps) ? gbps : gbps.toFixed(1)} Gb/s`;
        }
        return `${mbps} Mb/s`;
    }

    function needsPassword(net: var): bool {
        if (!net || net.known)
            return false;
        return net.security !== QsNet.WifiSecurityType.Open && net.security !== QsNet.WifiSecurityType.Owe;
    }

    function connectWifi(net: var): void {
        if (!net)
            return;
        error = "";
        if (needsPassword(net)) {
            Actions.inTerminal(Config.network);
            Shell.close();
            return;
        }
        net.connect();
    }

    function disconnectWifi(): void {
        error = "";
        activeWifi?.disconnect();
    }

    function openManager(): void {
        Actions.inTerminal(Config.network);
        Shell.close();
    }

    function readRoutes(v4: string, v6: string): void {
        let bestIface = "";
        let bestMetric = Number.MAX_SAFE_INTEGER;
        for (const line of v4.split("\n").slice(1)) {
            const cols = line.trim().split(/\s+/);
            if (cols.length < 7 || cols[1] !== "00000000")
                continue;
            const metric = parseInt(cols[6], 10);
            const m = isNaN(metric) ? 0 : metric;
            if (m < bestMetric) {
                bestMetric = m;
                bestIface = cols[0];
            }
        }
        if (!bestIface && v6) {
            for (const line of v6.split("\n")) {
                if (!line.startsWith("0".repeat(32) + " 00"))
                    continue;
                const cols = line.trim().split(/\s+/);
                const iface = cols[cols.length - 1] ?? "";
                if (iface && iface !== "lo") {
                    bestIface = iface;
                    break;
                }
            }
        }
        online = bestIface !== "";
        if (defaultInterface !== bestIface) {
            defaultInterface = bestIface;
            refreshIps();
        }
    }

    function refreshIps(): void {
        if (!ipProc.running)
            ipProc.running = true;
    }

    function refresh(): void {
        error = "";
        route4.reload();
        route6.reload();
        refreshIps();
    }

    onWiredConnectedChanged: refreshIps()
    onWifiConnectedChanged: refreshIps()
    onWifiSsidChanged: refreshIps()
    onScanningChanged: {
        if (wifiDevice)
            wifiDevice.scannerEnabled = scanning;
    }
    onWifiDeviceChanged: {
        if (wifiDevice)
            wifiDevice.scannerEnabled = scanning;
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            route4.reload();
            route6.reload();
        }
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshIps()
    }

    FileView {
        id: route4
        path: "/proc/net/route"
        onLoaded: root.readRoutes(text(), route6.text())
    }
    FileView {
        id: route6
        path: "/proc/net/ipv6_route"
        printErrors: false
        onLoaded: root.readRoutes(route4.text(), text())
    }

    Process {
        id: ipProc
        command: ["ip", "-4", "-o", "addr", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const line of text.split("\n")) {
                    const m = line.match(/^\d+:\s+(\S+)\s+inet\s+([^/\s]+)/);
                    if (m && !next[m[1]])
                        next[m[1]] = m[2];
                }
                root.ips = next;
            }
        }
    }
}
