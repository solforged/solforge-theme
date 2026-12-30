import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland

// Login screen for greetd, a program of its own. It is drawn like the lock screen: the
// measures are the ones in hyprlock_conf() in generate.py, for a 4K panel at scale 1.
// $SOLFORGE_GREETER names a JSON file with
//   user, command, environment: who logs in, and what to start then
//   family, wallpapers: as in the shell's config
//   look: a file with the theme and wallpaper in use, like "solforge-dark 2"
ShellRoot {
    id: root

    readonly property var config: JSON.parse(configFile.text())
    readonly property var palettes: JSON.parse(palettesFile.text())
    readonly property var look: {
        const [, family, mode, plate] = lookFile.text().match(/^(\w+)-(dark|light) (\d+)$/m) ?? [];
        return family in palettes ? { family, mode, plate } : { family: config.family, mode: "dark", plate: 0 };
    }
    readonly property var colors: palettes[look.family][look.mode]
    readonly property string wallpaper: config.wallpapers[look.family]?.[look.mode]?.[look.plate] ?? ""
    readonly property string font: Qt.fontFamilies().includes("Berkeley Mono Variable") ? "Berkeley Mono Variable" : "Ioskeley Mono Term"

    // Typed before greetd asks for it, which it does once a session is being made.
    property string answer: ""
    property string prompt: "password"
    property string failure: ""
    property bool checking: false
    property bool capsLock: false
    // Restart and power off take a second press: work may still be running without a login.
    readonly property var powerKeys: ({
            [Qt.Key_F1]: { action: "reboot", again: "f1 again to restart" },
            [Qt.Key_F2]: { action: "poweroff", again: "f2 again to power off" }
        })
    property int armed: 0

    function press(key: int): void {
        const power = powerKeys[key];
        if (power && armed === key)
            Quickshell.execDetached(["systemctl", power.action]);
        armed = power && armed !== key ? key : 0;
    }

    function submit(text: string): void {
        failure = "";
        checking = true;
        if (Greetd.state === GreetdState.Authenticating) {
            Greetd.respond(text);
        } else {
            answer = text;
            Greetd.createSession(config.user);
        }
    }

    function fail(message: string): void {
        console.warn(`login failed: ${message}`);
        failure = message.includes("AUTH_ERR") ? "wrong password" : message;
        answer = "";
        prompt = "password";
        checking = false;
    }

    Connections {
        target: Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (!responseRequired) {
                console.info(message);
            } else if (root.answer !== "") {
                Greetd.respond(root.answer);
                root.answer = "";
            } else {
                root.prompt = message.trim().replace(/:$/, "").toLowerCase();
                root.checking = false;
            }
        }

        function onAuthFailure(message: string): void {
            root.fail(message);
        }

        function onError(error: string): void {
            root.fail(error);
        }

        function onReadyToLaunch(): void {
            Greetd.launch(root.config.command, root.config.environment, true);
        }
    }

    FileView {
        id: configFile
        path: Quickshell.env("SOLFORGE_GREETER")
        blockLoading: true
    }

    FileView {
        id: lookFile
        path: root.config.look
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: palettesFile
        path: Quickshell.shellPath("palettes.json")
        blockLoading: true
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 1000
        onTriggered: devices.running = true
    }

    Process {
        id: devices
        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            onStreamFinished: root.capsLock = text.includes('"capsLock": true')
        }
    }

    component Line: Text {
        property real offset: 0

        anchors.centerIn: parent
        anchors.verticalCenterOffset: offset
        font.family: root.font
        color: root.colors.dim
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property ShellScreen modelData

            screen: modelData
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: root.colors.sheet

            Image {
                anchors.fill: parent
                source: root.wallpaper
                fillMode: Image.PreserveAspectCrop
            }

            Rectangle {
                anchors.centerIn: parent
                // hyprlock draws the border outside its 736 by 320.
                width: 740
                height: 324
                color: root.colors.sheet
                border.width: 2
                border.color: root.colors.gold

                Line {
                    offset: -118
                    text: Qt.formatDate(clock.date, "dddd d MMMM").toUpperCase()
                    font.pointSize: 14
                    font.letterSpacing: 0.7
                }

                Line {
                    offset: -38
                    text: Qt.formatTime(clock.date, "HH:mm")
                    font.pointSize: 78
                    color: root.colors.ink
                }

                Rectangle {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 38
                    width: 732
                    height: 2
                    color: root.colors.hair
                }

                TextInput {
                    id: input
                    focus: true
                    opacity: 0
                    echoMode: TextInput.Password
                    readOnly: root.checking
                    onAccepted: {
                        if (text === "" || root.checking)
                            return;
                        root.submit(text);
                        clear();
                    }
                    Keys.onPressed: event => {
                        if (event.isAutoRepeat)
                            return;
                        root.press(event.key);
                        if (event.key === Qt.Key_Escape)
                            clear();
                    }
                }

                Row {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: 80
                    spacing: 6

                    Repeater {
                        model: Math.min(input.length, 33)

                        Rectangle {
                            width: 15
                            height: 15
                            color: root.colors.ink
                        }
                    }
                }

                Line {
                    offset: 80
                    visible: input.length === 0
                    text: root.checking ? "checking" : root.failure || root.prompt
                    font.pointSize: 13.5
                    color: root.failure && !root.checking ? root.colors.red : root.colors.dim
                }

                Line {
                    offset: 126
                    text: root.powerKeys[root.armed]?.again ?? (root.capsLock ? "caps lock is on" : "f1 restart   f2 power off")
                    font.pointSize: 15
                    color: root.armed || root.capsLock ? root.colors.ink : root.colors.dim
                }
            }
        }
    }
}
