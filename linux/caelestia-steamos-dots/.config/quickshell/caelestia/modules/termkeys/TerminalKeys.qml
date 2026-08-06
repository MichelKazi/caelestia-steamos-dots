pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services
import qs.utils

// Termux-style extra-keys row for terminal use on the touchscreen.
//
// Keys are injected through /dev/uinput by ~/.local/bin/caelestia-keyd, which
// sits BELOW the compositor, so they land in whatever window has focus. That is
// required, not incidental: this window sets WlrKeyboardFocus.None and never
// takes focus, so there is no Wayland client here to route keys from. It also
// means the toolbar composes with the Steam OSK rather than replacing it.
//
// Ctrl/Alt/Shift are sticky: tapping one arms it (highlighted) until the next
// key, which is sent as a chord. Tapping again disarms.
Scope {
    id: root

    property bool shown: false
    // Armed sticky modifiers, in the order the daemon wants them (mods first).
    property var pendingMods: []

    function send(key: string): void {
        if (!keyd.running)
            return;
        const mods = root.pendingMods.join(" ");
        keyd.write(`tap ${mods ? mods + " " : ""}${key}\n`);
        root.pendingMods = [];
    }

    function toggleMod(mod: string): void {
        const i = root.pendingMods.indexOf(mod);
        if (i >= 0)
            root.pendingMods = root.pendingMods.filter(m => m !== mod);
        else
            root.pendingMods = [...root.pendingMods, mod];
    }

    Process {
        id: keyd

        running: root.shown // only hold the virtual device while the bar is up
        command: [`${Quickshell.env("HOME")}/.local/bin/caelestia-keyd`]
        stdinEnabled: true
    }

    IpcHandler {
        target: "termkeys"

        function toggle(): void {
            root.shown = !root.shown;
        }
        // Named open/close, not show/hide: `qs ipc call <target> show` is swallowed
        // by the `qs ipc show` subcommand and silently prints the target listing
        // instead of invoking.
        function open(): void {
            root.shown = true;
        }
        function close(): void {
            root.shown = false;
        }
        // Same path the on-screen buttons use, so it is a real end-to-end check.
        function press(key: string): void {
            root.send(key);
        }
    }

    // StyledWindow, not a bare PanelWindow: it sets contentItem.Config.screen and
    // contentItem.Tokens.screen, without which those attached types do not resolve
    // inside delegates ("Tokens is not defined").
    StyledWindow {
        id: win

        name: "termkeys"
        screen: Quickshell.screens[0]
        visible: root.shown
        WlrLayershell.layer: WlrLayer.Overlay
        // Must never take focus, or the keys would be delivered here.
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.exclusionMode: ExclusionMode.Ignore

        anchors.top: true
        anchors.left: true
        anchors.right: true
        implicitHeight: bar.implicitHeight + Tokens.padding.normal * 2

        StyledRect {
            id: bar

            anchors.centerIn: parent
            implicitWidth: row.implicitWidth + Tokens.padding.large * 2
            implicitHeight: row.implicitHeight + Tokens.padding.normal * 2
            radius: Tokens.rounding.full
            color: Colours.palette.m3surfaceContainer

            // Literals, not Tokens: an inline Repeater delegate under
            // `pragma ComponentBehavior: Bound` does not inherit the Tokens attached
            // type, and a `readonly property` initialiser here evaluates before the
            // attachment has its screen. These are physical touch constants anyway.
            readonly property int keyPad: 10
            readonly property int keyRadius: 12

            RowLayout {
                id: row

                anchors.centerIn: parent
                spacing: Tokens.spacing.small

                Repeater {
                    model: [
                        { label: "Ctrl", key: "leftctrl", mod: true },
                        { label: "Alt", key: "leftalt", mod: true },
                        { label: "Esc", key: "esc", mod: false },
                        { label: "Tab", key: "tab", mod: false },
                        { label: "←", key: "left", mod: false },
                        { label: "↑", key: "up", mod: false },
                        { label: "↓", key: "down", mod: false },
                        { label: "→", key: "right", mod: false },
                        { label: "↵", key: "enter", mod: false },
                        { label: "Tmux", key: "tmux", mod: false },
                        { label: "Paste", key: "paste", mod: false },
                        { label: "✕", key: "close", mod: false }
                    ]

                    StyledRect {
                        id: keyBtn

                        required property var modelData
                        readonly property bool armed: modelData.mod && root.pendingMods.includes(modelData.key)

                        // 40px floor: finger-sized. The Deck is held two-handed and
                        // this row sits at the top, so it is a stretch reach already.
                        implicitWidth: Math.max(40, label.implicitWidth + bar.keyPad * 2)
                        implicitHeight: 40
                        radius: bar.keyRadius
                        color: keyBtn.armed ? Colours.palette.m3primary : Colours.palette.m3surfaceContainerHigh

                        StyledText {
                            id: label

                            anchors.centerIn: parent
                            text: keyBtn.modelData.label
                            color: keyBtn.armed ? Colours.palette.m3onPrimary : Colours.palette.m3onSurface
                        }

                        TapHandler {
                            onTapped: {
                                const m = keyBtn.modelData;
                                if (m.mod)
                                    root.toggleMod(m.key);
                                else if (m.key === "close")
                                    root.shown = false;
                                else if (m.key === "tmux")
                                    keyd.write("tap leftctrl a\n"); // tmux prefix, ignores armed mods
                                else if (m.key === "paste")
                                    keyd.write("tap leftctrl leftshift v\n");
                                else
                                    root.send(m.key);
                            }
                        }
                    }
                }
            }
        }
    }
}
