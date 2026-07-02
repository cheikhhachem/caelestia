import qs.services
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components.misc

Scope {
    id: root

    readonly property bool hasFullscreen: Hypr.focusedWorkspace?.toplevels.values.some(t => t.lastIpcObject.fullscreen > 1) ?? false

    function open() {
        if (root.hasFullscreen)
            return;
        HyprlandKeybinds.refresh();
        const visibilities = Visibilities.getForActive();
        visibilities.launcher = false;
        visibilities.cheatsheet = true;
    }

    function toggle() {
        if (root.hasFullscreen)
            return;
        const visibilities = Visibilities.getForActive();
        if (!visibilities.cheatsheet) {
            HyprlandKeybinds.refresh();
            visibilities.launcher = false;
        }
        visibilities.cheatsheet = !visibilities.cheatsheet;
    }

    function close() {
        const visibilities = Visibilities.getForActive();
        visibilities.cheatsheet = false;
    }

    CustomShortcut {
        name: "cheatsheet"
        description: "Toggle keybind cheatsheet"
        onPressed: root.toggle()
    }

    IpcHandler {
        target: "cheatsheet"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }
    }
}
