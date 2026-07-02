pragma ComponentBehavior: Bound

import QtQuick
import Caelestia.Config
import qs.components
import qs.components.containers
import qs.services

Item {
    id: root

    required property string searchQuery
    required property real listHeight
    required property real contentWidth

    property bool noMatches: false

    readonly property int gridColumns: 2
    readonly property real cardWidth: Math.floor((contentWidth - gridSpacing * (gridColumns - 1)) / gridColumns)
    readonly property int gridSpacing: Tokens.spacing.medium

    readonly property var keySubstitutions: ({
        "Super": "󰣇",
        "Ctrl": "Ctrl",
        "Shift": "󰘶",
        "Alt": "Alt",
        "Caps": "Caps",
        "Escape": "Esc",
        "ESCAPE": "Esc",
        "Return": "Enter",
        "RETURN": "Enter",
        "Comma": ",",
        "COMMA": ",",
        "Period": ".",
        "PERIOD": ".",
        "BackSpace": "BKSP",
        "BACKSPACE": "BKSP",
        "Backspace": "BKSP",
        "Delete": "Del",
        "DELETE": "Del",
        "Insert": "Ins",
        "INSERT": "Ins",
        "Home": "Hm",
        "HOME": "Hm",
        "End": "End",
        "END": "End",
        "Print": "PrtSc",
        "PRINT": "PrtSc",
        "Pause": "Pause",
        "PAUSE": "Pause",
        "Scroll_Lock": "ScrLk",
        "SCROLL_LOCK": "ScrLk",
        "Slash": "/",
        "SLASH": "/",
        "Backslash": "\\",
        "BACKSLASH": "\\",
        "Semicolon": ";",
        "SEMICOLON": ";",
        "Apostrophe": "'",
        "APOSTROPHE": "'",
        "Grave": "`",
        "GRAVE": "`",
        "Minus": "-",
        "MINUS": "-",
        "Equal": "=",
        "EQUAL": "=",
        "Plus": "+",
        "PLUS": "+",
        "Space": "Spc",
        "SPACE": "Spc",
        "Tab": "Tab",
        "TAB": "Tab",
        "Left": "←",
        "LEFT": "←",
        "Right": "→",
        "RIGHT": "→",
        "Up": "↑",
        "UP": "↑",
        "Down": "↓",
        "DOWN": "↓",
        "Page_Up": "PgUp",
        "PAGE_UP": "PgUp",
        "Page_Down": "PgDn",
        "PAGE_DOWN": "PgDn",
        "mouse_up": "󱕐",
        "mouse_down": "󱕑",
        "mouse:272": "LMB",
        "mouse:273": "RMB",
        "mouse:275": "󰍌",
        "XF86AudioPlay": "⏯",
        "XF86AudioPause": "⏯",
        "XF86AudioNext": "⏭",
        "XF86AudioPrev": "⏮",
        "XF86AudioStop": "⏹",
        "XF86AudioRaiseVolume": "󰕾",
        "XF86AudioLowerVolume": "󰕿",
        "XF86AudioMute": "󰝟",
        "XF86AudioMicMute": "󰍭",
        "XF86MonBrightnessUp": "󰃠",
        "XF86MonBrightnessDown": "󰃟",
        "XF86Search": "󰍉",
        "XF86Tools": "󰒓",
    })

    readonly property var keyBlacklist: ["SUPER_L", "SUPER_R", "CATCHALL"]

    implicitWidth: contentWidth
    implicitHeight: listHeight

    onSearchQueryChanged: matchUpdateTimer.restart()
    onContentWidthChanged: matchUpdateTimer.restart()

    Timer {
        id: matchUpdateTimer
        interval: 0
        onTriggered: {
            if (!root.searchQuery.trim()) {
                root.noMatches = false;
                return;
            }
            let any = false;
            for (let i = 0; i < grid.children.length; i++) {
                if (grid.children[i].visible) {
                    any = true;
                    break;
                }
            }
            root.noMatches = !any;
        }
    }

    VerticalFadeFlickable {
        id: flickable

        anchors.fill: parent
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: width
        contentHeight: grid.height + Tokens.padding.medium * 2

        Flow {
            id: grid

            width: flickable.width
            flow: Flow.LeftToRight
            spacing: root.gridSpacing
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: Tokens.padding.small

            Repeater {
                model: [...HyprlandKeybinds.keybindCategories, ""]

                delegate: CategoryColumn {
                    required property var modelData

                    cardWidth: root.cardWidth
                    categoryName: modelData
                    searchQuery: root.searchQuery
                    keySubstitutions: root.keySubstitutions
                    keyBlacklist: root.keyBlacklist
                }
            }
        }
    }

    StyledText {
        anchors.centerIn: parent
        visible: root.noMatches && !HyprlandKeybinds.loading
        text: qsTr("No matching keybinds")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.builders.large.build()
    }

    StyledText {
        anchors.centerIn: parent
        visible: HyprlandKeybinds.loading
        text: qsTr("Loading keybinds…")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.body.builders.medium.build()
    }
}
