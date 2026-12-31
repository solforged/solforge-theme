pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth as QsBt

// Bluetooth adapter and paired devices via BlueZ.
Singleton {
    id: root

    readonly property var adapter: QsBt.Bluetooth.defaultAdapter ?? QsBt.Bluetooth.adapters.values[0] ?? null
    readonly property bool available: !!adapter
    readonly property bool enabled: !!adapter?.enabled

    readonly property var devices: {
        const raw = adapter ? adapter.devices.values : QsBt.Bluetooth.devices.values;
        const list = raw.filter(d => d && (d.paired || d.bonded || d.connected));
        list.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            const aBusy = isBusy(a);
            const bBusy = isBusy(b);
            if (aBusy !== bBusy)
                return aBusy ? -1 : 1;
            return displayName(a).localeCompare(displayName(b));
        });
        return list;
    }

    readonly property var connectedDevices: devices.filter(d => d.connected)
    readonly property int connectedCount: connectedDevices.length

    readonly property string summaryValue: {
        if (!available)
            return "";
        if (!enabled)
            return "off";
        if (connectedCount === 1)
            return displayName(connectedDevices[0]);
        if (connectedCount > 1)
            return `${connectedCount} connected`;
        return "on";
    }

    readonly property string summaryNote: {
        if (!available || !enabled)
            return "";
        if (connectedCount === 1)
            return batteryText(connectedDevices[0]) || "connected";
        if (connectedCount > 1)
            return connectedDevices.slice(0, 2).map(d => displayName(d)).join(", ");
        return devices.length > 0 ? `${devices.length} paired` : "no devices";
    }

    function displayName(dev: var): string {
        return dev?.name || dev?.deviceName || dev?.address || "";
    }

    function isBusy(dev: var): bool {
        if (!dev)
            return false;
        return dev.state === QsBt.BluetoothDeviceState.Connecting || dev.state === QsBt.BluetoothDeviceState.Disconnecting;
    }

    function batteryText(dev: var): string {
        if (!dev || !dev.batteryAvailable)
            return "";
        const raw = dev.battery;
        if (isNaN(raw) || raw < 0)
            return "";
        return `${Math.max(0, Math.min(100, Math.round(raw > 1 ? raw : raw * 100)))}%`;
    }

    function stateDetail(dev: var): string {
        if (!dev)
            return "";
        if (dev.state === QsBt.BluetoothDeviceState.Connecting)
            return "connecting";
        if (dev.state === QsBt.BluetoothDeviceState.Disconnecting)
            return "disconnecting";
        if (dev.connected) {
            const bat = batteryText(dev);
            return bat ? `connected · ${bat}` : "connected";
        }
        return "disconnected";
    }

    function toggleDevice(dev: var): void {
        if (!dev || isBusy(dev))
            return;
        if (dev.connected)
            dev.disconnect();
        else
            dev.connect();
    }

    function openManager(): void {
        Actions.inTerminal(Config.bluetooth);
        Shell.close();
    }
}
