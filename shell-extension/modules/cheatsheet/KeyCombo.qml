pragma ComponentBehavior: Bound

import "key_labels.js" as KeyLabels
import QtQuick
import Caelestia.Config
import qs.components

Row {
    id: root

    required property var keyData
    required property var keySubstitutions
    required property var keyBlacklist

    spacing: 1

    readonly property var mods: {
        const list = [];
        const mask = root.keyData?.modmask ?? 0;
        if (mask & (1 << 2)) list.push("Ctrl");
        if (mask & (1 << 6)) list.push("Super");
        if (mask & (1 << 0)) list.push("Shift");
        if (mask & (1 << 3)) list.push("Alt");
        if (mask & (1 << 1)) list.push("Caps");
        if (mask & (1 << 4)) list.push("Mod2");
        if (mask & (1 << 5)) list.push("Mod3");
        if (mask & (1 << 7)) list.push("Mod5");
        return list.map(mod => KeyLabels.formatMod(mod, root.keySubstitutions));
    }

    readonly property string mainKey: {
        const key = root.keyData?.key ?? "";
        if (!key || root.keyBlacklist.includes(key)) return "";
        return KeyLabels.displayKey(key, root.keySubstitutions);
    }

    readonly property bool showMainKey: mainKey.length > 0

    Repeater {
        model: root.mods

        delegate: KeyChip {
            required property var modelData
            label: modelData
        }
    }

    KeyChip {
        visible: root.showMainKey
        accent: true
        label: root.mainKey
    }
}
