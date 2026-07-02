pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    property var keybinds: []
    property var keybindCategories: []
    property bool loading: false

    readonly property string scriptPath: Quickshell.shellPath("scripts/parse-keybinds.py")

    function refresh(): void {
        getKeybinds.running = true;
    }

    Component.onCompleted: refresh()

    Connections {
        target: Hyprland

        function onRawEvent(event): void {
            if (event.name === "configreloaded")
                root.refresh();
        }
    }

    Process {
        id: getKeybinds

        command: ["python3", root.scriptPath]

        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    const data = JSON.parse(text);
                    root.keybinds = data.keybinds ?? [];
                    root.keybindCategories = data.categories ?? [];
                } catch (e) {
                    console.error("[HyprlandKeybinds] Failed to parse keybinds:", e);
                }
            }
        }

        onRunningChanged: root.loading = running
    }
}
