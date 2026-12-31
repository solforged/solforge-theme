import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// Unified Control Center sheet: live connectivity, audio, display, toggles, load, power,
// and the NixOS title block, with inline drill-in subviews for Network, Bluetooth, Audio, and NixOS.
Sheet {
    id: root

    readonly property string view: Shell.panelView
    readonly property bool isOverview: view === ""
    readonly property real scale_: Hyprland.monitorFor(screen)?.scale ?? 0
    readonly property bool scaleDrifted: Config.declaredScale > 0 && scale_ > 0 && Math.abs(scale_ - Config.declaredScale) > 0.005

    // Overview keyboard navigation state.
    property string focusKey: "nix"
    property int focusCol: 0
    // Inline second-click/Enter confirmation for "restart" and "shutdown".
    property string confirmPower: ""

    readonly property var overviewRows: {
        const rows = [];
        if (Machine.failedUnits.length > 0)
            rows.push({ key: "failed", cols: 1 });
        rows.push({ key: "nix", cols: 1 });
        if (Machine.restartNeeded)
            rows.push({ key: "kernel", cols: 1 });
        rows.push({ key: "connectivity", cols: Bluez.available ? 2 : 1 });
        if (Tailscale.available)
            rows.push({ key: "tailscale", cols: 1 });
        rows.push({ key: "audio", cols: 1 });
        rows.push({ key: "display", cols: 1 });
        rows.push({ key: "toggles", cols: 4 });
        if (Machine.pending)
            rows.push({ key: "rebuild", cols: 1 });
        rows.push({ key: "power", cols: 4 });
        return rows;
    }

    readonly property var subviewTitle: ({
            network: "network",
            bluetooth: "bluetooth",
            audio: "audio",
            nix: "nixos"
        })[view] ?? ""

    readonly property var subviewItems: {
        if (view === "network") {
            const list = [];
            for (const net of Net.wifiNetworks) {
                const sig = Net.signalPercent(net.signalStrength);
                let detail = "";
                if (net.stateChanging)
                    detail = "connecting";
                else if (net.connected)
                    detail = sig >= 0 ? `connected · ${sig}%` : "connected";
                else
                    detail = [sig >= 0 ? `${sig}%` : "", net.known ? "saved" : Net.needsPassword(net) ? "locked" : "open"].filter(s => s).join(" · ");
                list.push({
                    name: net.name,
                    detail,
                    run: net.connected ? null : () => Net.connectWifi(net)
                });
            }
            if (list.length === 0) {
                list.push({
                    name: !Net.wifiAvailable ? "no wi-fi device" : Net.wifiEnabled ? "scanning…" : "wi-fi is off",
                    detail: "",
                    run: null
                });
            }
            list.push({ line: true });
            if (Net.wifiConnected && Net.wifiSsid) {
                list.push({
                    name: `disconnect ${Net.wifiSsid}`,
                    detail: "wi-fi",
                    run: () => Net.disconnectWifi()
                });
            }
            list.push({
                name: "open network manager",
                detail: Config.network[0] ?? "nmtui",
                run: () => Net.openManager()
            });
            return list;
        }
        if (view === "bluetooth") {
            const list = [];
            for (const dev of Bluez.devices) {
                list.push({
                    name: Bluez.displayName(dev),
                    detail: Bluez.stateDetail(dev),
                    run: Bluez.enabled && !Bluez.isBusy(dev) ? () => Bluez.toggleDevice(dev) : null
                });
            }
            if (list.length === 0) {
                list.push({
                    name: Bluez.enabled ? "no paired devices" : "bluetooth is off",
                    detail: "",
                    run: null
                });
            }
            list.push({ line: true });
            list.push({
                name: "open bluetooth manager",
                detail: Config.bluetooth[0] ?? "bluetui",
                run: () => Bluez.openManager()
            });
            return list;
        }
        if (view === "audio") {
            const list = [];
            for (const node of Audio.sinks) {
                const active = node === Audio.sinkNode;
                list.push({
                    name: Audio.nodeLabel(node),
                    detail: active ? "active output" : "output",
                    run: active ? null : () => Audio.setSink(node)
                });
            }
            if (Audio.sources.length > 0 || Audio.source) {
                if (list.length > 0)
                    list.push({ line: true });
                for (const node of Audio.sources) {
                    const active = node === Audio.sourceNode;
                    list.push({
                        name: Audio.nodeLabel(node),
                        detail: active ? (Audio.micMuted ? "active · muted" : Audio.micLive ? "active · live" : "active input") : "input",
                        run: active ? null : () => Audio.setSource(node)
                    });
                }
                if (Audio.source) {
                    list.push({
                        name: Audio.micMuted ? "unmute microphone" : "mute microphone",
                        detail: Audio.micDevice,
                        run: () => Audio.toggleMicMute()
                    });
                }
            }
            if (list.length > 0)
                list.push({ line: true });
            list.push({
                name: "open mixer",
                detail: Config.audio[0] ?? "wiremix",
                run: () => Audio.openMixer()
            });
            return list;
        }
        if (view === "nix")
            return Actions.machine;
        return [];
    }

    function ago(seconds: int): string {
        const then = new Date(seconds * 1000);
        const days = Math.round((new Date().setHours(0, 0, 0, 0) - new Date(then).setHours(0, 0, 0, 0)) / 86400000);
        const day = days <= 0 ? "today" : days === 1 ? "yesterday" : `${days} days ago`;
        return `built ${day}, ${Qt.formatDateTime(then, "HH:mm")}`;
    }

    function packageDate(): var {
        const m = (Machine.facts.packages ?? "").match(/^(\d{4})(\d\d)(\d\d)$/);
        return m ? new Date(m[1], m[2] - 1, m[3]) : null;
    }

    function packageAge(date: var): string {
        if (!date)
            return "";
        const days = Math.floor((Date.now() - date.getTime()) / 86400000);
        return days < 1 ? "today" : days === 1 ? "1 day old" : `${days} days old`;
    }

    function percent(value: real): string {
        return value < 0 ? "" : `${Math.round(value)}%`;
    }

    function isFocused(key: string, col: int): bool {
        return isOverview && focusKey === key && (col < 0 || focusCol === col);
    }

    function setFocus(key: string, col: int): void {
        if (focusKey !== key || focusCol !== col)
            confirmPower = "";
        focusKey = key;
        focusCol = col < 0 ? 0 : col;
    }

    function rowIndex(): int {
        const idx = overviewRows.findIndex(r => r.key === focusKey);
        return idx >= 0 ? idx : 0;
    }

    function moveRow(step: int): void {
        const n = overviewRows.length;
        if (n === 0)
            return;
        const next = overviewRows[(rowIndex() + step + n) % n];
        confirmPower = "";
        focusKey = next.key;
        focusCol = Math.min(focusCol, next.cols - 1);
    }

    function stepHorizontal(dir: int): void {
        if (focusKey === "audio") {
            Audio.step(dir * 5);
            return;
        }
        if (focusKey === "display") {
            Brightness.change(dir * 5);
            return;
        }
        const row = overviewRows[rowIndex()];
        if (!row || row.cols <= 1)
            return;
        confirmPower = "";
        focusCol = (focusCol + dir + row.cols) % row.cols;
    }

    function drillIn(target: string): void {
        confirmPower = "";
        Shell.panelView = target;
        if (target === "network")
            Net.refresh();
    }

    function goBack(): void {
        const prev = view;
        confirmPower = "";
        Shell.panelView = "";
        if (prev === "network")
            setFocus("connectivity", 0);
        else if (prev === "bluetooth")
            setFocus("connectivity", Bluez.available ? 1 : 0);
        else if (prev === "audio")
            setFocus("audio", 0);
        else if (prev === "nix")
            setFocus("nix", 0);
    }

    function runToggle(col: int): void {
        confirmPower = "";
        if (col === 0)
            Notices.quiet = !Notices.quiet;
        else if (col === 1)
            Awake.on = !Awake.on;
        else if (col === 2)
            NightLight.on = !NightLight.on;
        else if (col === 3)
            Theme.switchMode();
    }

    function runPower(col: int): void {
        if (col === 0) {
            confirmPower = "";
            Actions.session("lock", Config.lock);
            Shell.close();
        } else if (col === 1) {
            confirmPower = "";
            Actions.session("suspend", ["systemctl", "suspend"]);
            Shell.close();
        } else if (col === 2) {
            if (confirmPower === "restart") {
                confirmPower = "";
                Actions.session("restart", ["systemctl", "reboot"]);
                Shell.close();
            } else {
                confirmPower = "restart";
            }
        } else if (col === 3) {
            if (confirmPower === "shutdown") {
                confirmPower = "";
                Actions.session("shut down", ["systemctl", "poweroff"]);
                Shell.close();
            } else {
                confirmPower = "shutdown";
            }
        }
    }

    function activateOverview(fromSpace: bool): void {
        if (focusKey === "failed" || focusKey === "nix" || focusKey === "kernel") {
            drillIn("nix");
        } else if (focusKey === "connectivity") {
            if (focusCol === 0)
                drillIn("network");
            else if (Bluez.available)
                drillIn("bluetooth");
        } else if (focusKey === "tailscale") {
            Shell.toggle("tailscale", root.screen);
        } else if (focusKey === "audio") {
            if (fromSpace)
                Audio.toggleMute();
            else
                drillIn("audio");
        } else if (focusKey === "display") {
            Brightness.probe();
        } else if (focusKey === "toggles") {
            runToggle(focusCol);
        } else if (focusKey === "rebuild") {
            Actions.inTerminal(Config.rebuild);
            Shell.close();
        } else if (focusKey === "power") {
            runPower(focusCol);
        }
    }

    function resetSubviewSelection(): void {
        const items = subviewList.items;
        const firstRunnable = items.findIndex(i => !i.line && !!i.run);
        const firstRow = items.findIndex(i => !i.line);
        subviewList.current = firstRunnable >= 0 ? firstRunnable : Math.max(0, firstRow);
    }

    onViewChanged: {
        confirmPower = "";
        if (view !== "")
            Qt.callLater(resetSubviewSelection);
    }

    onOverviewRowsChanged: {
        if (!overviewRows.some(r => r.key === focusKey)) {
            focusKey = overviewRows[0]?.key ?? "nix";
            focusCol = 0;
        }
    }

    from: view === "network" ? (bar?.netCenter ?? width) : view === "bluetooth" ? (bar?.btCenter ?? width) : view === "audio" ? (bar?.volCenter ?? width) : (bar?.wordsCenter ?? width)
    picks: subviewList
    keys: ({
            [Qt.Key_Escape]: () => {
                if (!isOverview)
                    goBack();
                else if (confirmPower !== "")
                    confirmPower = "";
                else
                    Shell.close();
            },
            [Qt.Key_Backspace]: () => {
                if (!isOverview)
                    goBack();
            },
            [Qt.Key_Up]: () => isOverview ? moveRow(-1) : subviewList.move(-1),
            [Qt.Key_Backtab]: () => isOverview ? moveRow(-1) : subviewList.move(-1),
            [Qt.Key_Down]: () => isOverview ? moveRow(1) : subviewList.move(1),
            [Qt.Key_Tab]: () => isOverview ? moveRow(1) : subviewList.move(1),
            [Qt.Key_Left]: () => isOverview ? stepHorizontal(-1) : goBack(),
            [Qt.Key_Right]: () => {
                if (isOverview)
                    stepHorizontal(1);
            },
            [Qt.Key_Space]: () => {
                if (isOverview)
                    activateOverview(true);
            },
            [Qt.Key_Return]: () => {
                if (isOverview)
                    activateOverview(false);
                else if (subviewList.items[subviewList.current])
                    subviewList.picked(subviewList.items[subviewList.current]);
            },
            [Qt.Key_Enter]: () => {
                if (isOverview)
                    activateOverview(false);
                else if (subviewList.items[subviewList.current])
                    subviewList.picked(subviewList.items[subviewList.current]);
            }
        })
    WlrLayershell.namespace: "solforge:panel"

    component InteractiveRuler: Item {
        id: dial

        property real value: 0
        property color color: Theme.ink
        property bool enabled: true

        signal setPercent(real percent)
        signal stepPercent(int delta)

        implicitHeight: 20

        Ruler {
            id: ruler
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            value: dial.value
            color: dial.color
        }

        MouseArea {
            anchors.fill: parent
            enabled: dial.enabled
            hoverEnabled: true

            function apply(mx: real): void {
                const ratio = Math.max(0, Math.min(1, mx / Math.max(1, width)));
                dial.setPercent(Math.round(ratio * 100));
            }

            onPressed: mouse => apply(mouse.x)
            onPositionChanged: mouse => {
                if (pressed)
                    apply(mouse.x);
            }
        }

        WheelHandler {
            property real turned: 0

            enabled: dial.enabled
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => {
                turned += event.angleDelta.y;
                const steps = Math.trunc(turned / 120);
                turned -= steps * 120;
                if (steps !== 0)
                    dial.stepPercent(steps * 5);
            }
        }
    }

    component ToggleCell: Item {
        id: cell

        property string label: ""
        property string value: ""
        property bool active: false
        property int col: 0

        readonly property bool on: root.isFocused("toggles", col)

        implicitHeight: 52

        Rectangle {
            anchors.fill: parent
            color: cell.on ? Theme.pick : "transparent"
        }
        Column {
            x: Theme.pad
            y: 9
            width: cell.width - Theme.pad - 6
            spacing: 3

            Label {
                text: cell.label
            }
            Txt {
                text: cell.value
                color: cell.on ? Theme.gold : cell.active ? Theme.ink : Theme.dim
            }
        }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: root.setFocus("toggles", cell.col)
            onClicked: root.runToggle(cell.col)
        }
    }

    // -------------------------------------------------------------------------
    // Overview
    // -------------------------------------------------------------------------
    Column {
        id: overview
        visible: root.isOverview
        width: 458

        // Conditional failed systemd units banner.
        Item {
            visible: Machine.failedUnits.length > 0
            width: 458
            height: visible ? failedCell.implicitHeight + 1 : 0

            Rectangle {
                anchors.fill: parent
                color: root.isFocused("failed", -1) ? Theme.pick : "transparent"
            }

            Cell {
                id: failedCell
                width: 458
                label: "failed"
                labelColor: Theme.red
                value: Machine.failedUnits.join("\n")
            }
            Txt {
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                y: 9
                text: "›"
                color: root.isFocused("failed", -1) ? Theme.gold : Theme.dim
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hair
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.setFocus("failed", 0)
                onClicked: root.drillIn("nix")
            }
        }

        // NixOS Generation + Revision header (clickable -> NixOS subview).
        Item {
            id: nixHeader
            width: 458
            height: nixCells.implicitHeight

            Rectangle {
                width: parent.width
                height: parent.height - 1
                color: root.isFocused("nix", -1) ? Theme.pick : "transparent"
            }

            CellRow {
                id: nixCells

                Cell {
                    width: 229
                    label: "generation"
                    value: Machine.generation || ""
                    valueSize: Theme.factSize
                    note: Machine.unsaved ? "running a temporary system" : Machine.facts.built ? root.ago(Number(Machine.facts.built)) : ""
                    noteColor: Machine.unsaved ? Theme.ink : Theme.dim
                }
                Cell {
                    width: 229
                    label: "revision"
                    value: (Machine.facts.revision ?? "").slice(0, 7)
                    note: Machine.pending ? `${Machine.pending} not applied` : Machine.comparable ? "up to date" : ""
                    noteColor: Machine.pending ? Theme.ink : Theme.dim
                }
            }

            Txt {
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                y: 9
                text: "›"
                color: root.isFocused("nix", -1) ? Theme.gold : Theme.dim
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.setFocus("nix", 0)
                onClicked: root.drillIn("nix")
            }
        }

        // Conditional kernel restart-needed strip.
        Item {
            visible: Machine.restartNeeded
            width: 458
            height: visible ? 33 : 0

            Rectangle {
                width: parent.width
                height: parent.height - 1
                color: root.isFocused("kernel", -1) ? Theme.pick : "transparent"
            }
            Label {
                id: kernelLbl
                x: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: "kernel"
            }
            Txt {
                x: kernelLbl.x + kernelLbl.implicitWidth + 12
                anchors.verticalCenter: parent.verticalCenter
                text: Machine.facts.kernel ?? ""
                color: root.isFocused("kernel", -1) ? Theme.gold : Theme.ink
            }
            Txt {
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: "restart needed  ›"
                color: root.isFocused("kernel", -1) ? Theme.gold : Theme.ink
                font.pixelSize: Theme.noteSize
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hair
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.setFocus("kernel", 0)
                onClicked: root.drillIn("nix")
            }
        }

        // Connectivity row: Network | Bluetooth.
        CellRow {
            Item {
                id: netCell
                readonly property bool on: root.isFocused("connectivity", 0)

                width: Bluez.available ? 229 : 458
                implicitHeight: Math.max(netBody.implicitHeight + 20, btCell.visible ? btBody.implicitHeight + 20 : 0)

                Rectangle {
                    anchors.fill: parent
                    color: netCell.on ? Theme.pick : "transparent"
                }
                Column {
                    id: netBody
                    x: Theme.pad
                    y: 10
                    width: netCell.width - Theme.pad - 20
                    spacing: 3

                    Label {
                        text: "network"
                        color: !Net.online ? Theme.red : Theme.dim
                    }
                    Txt {
                        width: parent.width
                        text: Net.primaryLabel || "—"
                        color: netCell.on ? Theme.gold : !Net.online ? Theme.red : Theme.ink
                        elide: Text.ElideRight
                    }
                    Txt {
                        width: parent.width
                        visible: text !== ""
                        text: Net.primaryNote
                        color: Theme.dim
                        font.pixelSize: Theme.noteSize
                        elide: Text.ElideRight
                    }
                }
                Txt {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.pad
                    y: 9
                    text: "›"
                    color: netCell.on ? Theme.gold : Theme.dim
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.setFocus("connectivity", 0)
                    onClicked: root.drillIn("network")
                }
            }

            Item {
                id: btCell
                readonly property bool on: root.isFocused("connectivity", 1)

                visible: Bluez.available
                width: visible ? 229 : 0
                implicitHeight: Math.max(btBody.implicitHeight + 20, netBody.implicitHeight + 20)

                Rectangle {
                    anchors.fill: parent
                    color: btCell.on ? Theme.pick : "transparent"
                }
                Column {
                    id: btBody
                    x: Theme.pad
                    y: 10
                    width: btCell.width - Theme.pad - 20
                    spacing: 3

                    Label {
                        text: "bluetooth"
                    }
                    Txt {
                        width: parent.width
                        text: Bluez.summaryValue || "—"
                        color: btCell.on ? Theme.gold : Bluez.connectedCount > 0 ? Theme.ink : Theme.dim
                        elide: Text.ElideRight
                    }
                    Txt {
                        width: parent.width
                        visible: text !== ""
                        text: Bluez.summaryNote
                        color: Theme.dim
                        font.pixelSize: Theme.noteSize
                        elide: Text.ElideRight
                    }
                }
                Txt {
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.pad
                    y: 9
                    text: "›"
                    color: btCell.on ? Theme.gold : Theme.dim
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.setFocus("connectivity", 1)
                    onClicked: root.drillIn("bluetooth")
                }
            }
        }

        // Compact Tailscale status line (jumps to TailscalePanel).
        Item {
            id: tsRow
            readonly property bool on: root.isFocused("tailscale", -1)

            visible: Tailscale.available
            width: 458
            height: visible ? 34 : 0

            Rectangle {
                width: parent.width
                height: parent.height - 1
                color: tsRow.on ? Theme.pick : "transparent"
            }
            Label {
                id: tsLbl
                x: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: "tailscale"
                color: Tailscale.exitOffline ? Theme.red : Theme.dim
            }
            Txt {
                x: tsLbl.x + tsLbl.implicitWidth + 14
                width: tsChevron.x - x - 8
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    if (Tailscale.busy)
                        return Tailscale.busyLabel;
                    if (Tailscale.exitActive)
                        return Tailscale.summary;
                    if (Tailscale.connected)
                        return Tailscale.locations.length > 0 ? "connected · direct" : "connected";
                    return Tailscale.summary;
                }
                color: tsRow.on ? Theme.gold : Tailscale.exitOffline ? Theme.red : Tailscale.exitActive || Tailscale.down ? Theme.ink : Theme.dim
                elide: Text.ElideRight
            }
            Txt {
                id: tsChevron
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: "›"
                color: tsRow.on ? Theme.gold : Theme.dim
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hair
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.setFocus("tailscale", 0)
                onClicked: Shell.toggle("tailscale", root.screen)
            }
        }

        // Audio row: sink header (drills into Audio) + mute toggle + interactive Ruler.
        Item {
            id: audioRow
            readonly property bool on: root.isFocused("audio", -1)

            width: 458
            height: 62

            Rectangle {
                width: parent.width
                height: parent.height - 1
                color: audioRow.on ? Theme.pick : "transparent"
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.setFocus("audio", 0)
                onClicked: {}
            }

            // Header bar: clicking anywhere on the header line drills into Audio subview.
            Item {
                width: parent.width
                height: 29

                Label {
                    id: audioLbl
                    x: Theme.pad
                    y: 10
                    text: "audio"
                }
                Txt {
                    visible: Audio.micLive || Audio.micMuted
                    x: audioLbl.x + audioLbl.implicitWidth + 10
                    y: 9
                    text: Audio.micMuted ? "mic muted" : "mic live"
                    color: Audio.micMuted ? Theme.dim : Theme.ink
                    font.pixelSize: Theme.noteSize
                }
                Txt {
                    id: audioChev
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.pad
                    y: 8
                    text: "›"
                    color: audioRow.on ? Theme.gold : Theme.dim
                }
                Txt {
                    anchors.right: audioChev.left
                    anchors.rightMargin: 8
                    y: 9
                    width: Math.min(implicitWidth, 250)
                    text: Audio.device || "—"
                    color: audioRow.on ? Theme.gold : Theme.dim
                    font.pixelSize: Theme.noteSize
                    elide: Text.ElideRight
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.setFocus("audio", 0)
                    onClicked: root.drillIn("audio")
                }
            }

            // Level + Mute toggle + Ruler.
            MouseArea {
                id: muteBtn
                x: Theme.pad
                y: 31
                width: 54
                height: 24
                hoverEnabled: true
                onEntered: root.setFocus("audio", 0)
                onClicked: Audio.toggleMute()

                Txt {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Audio.muted ? "muted" : Audio.volume < 0 ? "—" : `${Audio.volume}%`
                    color: muteBtn.containsMouse || audioRow.on ? Theme.gold : Theme.ink
                }
            }
            InteractiveRuler {
                x: muteBtn.x + muteBtn.width + 8
                y: 33
                width: audioRow.width - x - Theme.pad
                value: Audio.muted || Audio.volume < 0 ? 0 : Audio.volume / 100
                color: audioRow.on ? Theme.gold : Theme.ink
                enabled: !!Audio.sink
                onSetPercent: p => {
                    root.setFocus("audio", 0);
                    Audio.setVolume(p);
                }
                onStepPercent: d => {
                    root.setFocus("audio", 0);
                    Audio.step(d);
                }
            }

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hair
            }
        }

        // Display row: Brightness Ruler | Scale.
        CellRow {
            Item {
                id: brightCell
                readonly property bool on: root.isFocused("display", -1)

                width: 306
                implicitHeight: Math.max(62, scaleCell.implicitHeight)

                Rectangle {
                    anchors.fill: parent
                    color: brightCell.on ? Theme.pick : "transparent"
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: root.setFocus("display", 0)
                    onClicked: {}
                }

                Label {
                    x: Theme.pad
                    y: 10
                    text: "brightness"
                }
                Txt {
                    visible: Brightness.silent
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.pad
                    y: 9
                    text: "no answer"
                    color: Theme.dim
                    font.pixelSize: Theme.noteSize
                }
                Txt {
                    id: brightVal
                    x: Theme.pad
                    y: 35
                    width: 40
                    text: Brightness.value < 0 ? "—" : `${Brightness.value}%`
                    color: brightCell.on ? Theme.gold : Brightness.value < 0 ? Theme.dim : Theme.ink
                }
                InteractiveRuler {
                    x: brightVal.x + brightVal.width + 8
                    y: 33
                    width: brightCell.width - x - Theme.pad
                    value: Brightness.value < 0 ? 0 : Brightness.value / 100
                    color: brightCell.on ? Theme.gold : Theme.ink
                    onSetPercent: p => {
                        root.setFocus("display", 0);
                        Brightness.set(p);
                    }
                    onStepPercent: d => {
                        root.setFocus("display", 0);
                        Brightness.change(d);
                    }
                }
            }

            Cell {
                id: scaleCell
                width: 152
                label: "scale"
                value: root.scale_ > 0 ? `${Math.round(root.scale_ * 100) / 100}` : ""
                note: root.scaleDrifted ? `temp · ${Config.declaredScale}` : Config.declaredScale > 0 && root.scale_ > 0 ? "declared" : ""
                noteColor: root.scaleDrifted ? Theme.ink : Theme.dim
            }
        }

        // Quick Toggles 4-cell ruled row: DND | AWAKE | NIGHT | THEME.
        CellRow {
            ToggleCell {
                width: 115
                col: 0
                label: "dnd"
                value: Notices.quiet ? "on" : "off"
                active: Notices.quiet
            }
            ToggleCell {
                width: 114
                col: 1
                label: "awake"
                value: Awake.on ? "on" : "off"
                active: Awake.on
            }
            ToggleCell {
                width: 114
                col: 2
                label: "night"
                value: NightLight.on ? "on" : "off"
                active: NightLight.on
            }
            ToggleCell {
                width: 115
                col: 3
                label: "theme"
                value: Theme.mode
                active: false
            }
        }

        // Compact CPU / Memory / GPU load strip.
        CellRow {
            Cell {
                width: 153
                label: "cpu"
                value: root.percent(Load.cpu)
            }
            Cell {
                width: 153
                label: "memory"
                value: Load.memoryTotal > 0 ? `${Math.round(Load.memoryUsed / 1073741824)} of ${Math.round(Load.memoryTotal / 1073741824)} GB` : ""
            }
            Cell {
                width: 152
                label: "gpu"
                value: root.percent(Load.gpu)
            }
        }

        // Conditional quick rebuild row when edits/commits are pending.
        Item {
            id: rebuildRow
            readonly property bool on: root.isFocused("rebuild", -1)

            visible: !!Machine.pending
            width: 458
            height: visible ? 34 : 0

            Rectangle {
                width: parent.width
                height: parent.height - 1
                color: rebuildRow.on ? Theme.pick : "transparent"
            }
            Txt {
                x: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: "rebuild"
                color: rebuildRow.on ? Theme.gold : Theme.ink
            }
            Txt {
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: `applies ${Machine.pending}`
                color: Theme.dim
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hair
            }
            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                onEntered: root.setFocus("rebuild", 0)
                onClicked: {
                    Actions.inTerminal(Config.rebuild);
                    Shell.close();
                }
            }
        }

        // Power 4-cell ruled footer (no bottom rule): LOCK | SUSPEND | RESTART | SHUT DOWN.
        Item {
            width: 458
            height: 38

            Row {
                id: powerRow
                height: parent.height

                Repeater {
                    model: [
                        { id: "lock", label: "lock", w: 115 },
                        { id: "suspend", label: "suspend", w: 114 },
                        { id: "restart", label: "restart", w: 114 },
                        { id: "shutdown", label: "shut down", w: 115 }
                    ]

                    Item {
                        id: btn

                        required property var modelData
                        required property int index

                        readonly property bool on: root.isFocused("power", index)
                        readonly property bool armed: root.confirmPower === modelData.id

                        width: modelData.w
                        height: 38

                        Rectangle {
                            anchors.fill: parent
                            color: btn.on || btn.armed ? Theme.pick : "transparent"
                        }
                        Txt {
                            anchors.centerIn: parent
                            text: btn.armed ? "confirm?" : btn.modelData.label
                            color: btn.armed || btn.on ? Theme.gold : Theme.dim
                            font.pixelSize: Theme.noteSize
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onEntered: root.setFocus("power", btn.index)
                            onClicked: root.runPower(btn.index)
                        }
                    }
                }
            }

            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    x: [115, 229, 343][index]
                    width: 1
                    height: parent.height
                    color: Theme.hair
                }
            }
        }
    }

    // -------------------------------------------------------------------------
    // Inline Drill-In Subviews (Network / Bluetooth / Audio / NixOS)
    // -------------------------------------------------------------------------
    Column {
        id: subview
        visible: !root.isOverview
        width: 458

        // Clickable back header.
        Item {
            width: 458
            height: 36

            Rectangle {
                anchors.fill: parent
                color: backArea.containsMouse ? Theme.pick : "transparent"
            }
            Label {
                x: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: `←  ${root.subviewTitle}`
                color: backArea.containsMouse ? Theme.gold : Theme.ink
            }
            Txt {
                anchors.right: parent.right
                anchors.rightMargin: Theme.pad
                anchors.verticalCenter: parent.verticalCenter
                text: "Esc goes back"
                color: Theme.dim
                font.pixelSize: Theme.noteSize
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.hair
            }
            MouseArea {
                id: backArea
                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.goBack()
            }
        }

        // Network subview header.
        CellRow {
            visible: root.view === "network"

            Cell {
                visible: !!Net.wiredDevice
                width: Net.wifiAvailable ? 229 : 458
                label: "ethernet"
                value: Net.wiredConnected ? (Net.wiredSpeed > 0 ? Net.formatSpeed(Net.wiredSpeed) : "connected") : "disconnected"
                note: [Net.wiredDevice?.name ?? "", Net.wiredIp].filter(s => s).join(" · ")
            }
            Cell {
                visible: Net.wifiAvailable
                width: Net.wiredDevice ? 229 : 458
                label: "wi-fi"
                value: Net.wifiConnected ? Net.wifiSsid : Net.wifiEnabled ? "disconnected" : "off"
                note: [Net.wifiIp, Net.wifiSignal >= 0 ? `${Net.wifiSignal}%` : ""].filter(s => s).join(" · ")
            }
            Cell {
                visible: !Net.wiredDevice && !Net.wifiAvailable
                width: 458
                label: "network"
                value: Net.primaryLabel
                note: Net.primaryNote
            }
        }

        // Bluetooth subview header.
        CellRow {
            visible: root.view === "bluetooth"

            Cell {
                width: 458
                label: "bluetooth"
                value: !Bluez.available ? "" : !Bluez.enabled ? "off" : Bluez.connectedCount > 0 ? `${Bluez.connectedCount} connected` : "on"
                note: Bluez.adapter?.name ?? ""
            }
        }

        // Audio subview header.
        CellRow {
            visible: root.view === "audio"

            Cell {
                width: 229
                label: "output"
                value: Audio.device
                note: Audio.muted ? "muted" : Audio.volume >= 0 ? `${Audio.volume}%` : ""
            }
            Cell {
                width: 229
                label: "input"
                value: Audio.micDevice
                note: Audio.micMuted ? "muted" : Audio.micLive ? "live" : "ready"
                noteColor: Audio.micLive && !Audio.micMuted ? Theme.ink : Theme.dim
            }
        }

        // NixOS subview header (full original NixOS title block).
        CellRow {
            visible: root.view === "nix" && Machine.failedUnits.length > 0

            Cell {
                width: 458
                label: "failed"
                labelColor: Theme.red
                value: Machine.failedUnits.join("\n")
            }
        }
        CellRow {
            visible: root.view === "nix"

            Cell {
                width: 229
                label: "generation"
                value: Machine.generation || ""
                valueSize: Theme.factSize
                note: Machine.unsaved ? "running a temporary system" : Machine.facts.built ? root.ago(Number(Machine.facts.built)) : ""
                noteColor: Machine.unsaved ? Theme.ink : Theme.dim
            }
            Cell {
                width: 229
                label: "revision"
                value: (Machine.facts.revision ?? "").slice(0, 7)
                note: Machine.pending ? `${Machine.pending} not applied` : Machine.comparable ? "up to date" : ""
                noteColor: Machine.pending ? Theme.ink : Theme.dim
            }
        }
        CellRow {
            visible: root.view === "nix"

            Cell {
                readonly property var date: root.packageDate()

                width: 229
                label: "packages"
                value: date ? Qt.formatDate(date, "d MMM") : ""
                note: root.packageAge(date)
            }
            Cell {
                width: 229
                label: "kernel"
                value: Machine.facts.kernel ?? ""
                note: Machine.restartNeeded ? "restart needed" : Machine.facts.restart === "0" ? "current" : ""
                noteColor: Machine.restartNeeded ? Theme.ink : Theme.dim
            }
        }

        Item {
            width: 1
            height: 8
        }
        PickList {
            id: subviewList
            items: root.subviewItems
            letters: root.view === "nix" ? "abc" : ""
            onPicked: item => {
                if (!item.run)
                    return;
                item.run();
                if (root.view === "nix")
                    Shell.close();
            }
        }
        Item {
            width: 1
            height: 10
        }
    }
}
