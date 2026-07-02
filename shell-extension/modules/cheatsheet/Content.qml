pragma ComponentBehavior: Bound

import "cheatsheet_search.js" as CheatsheetSearch
import QtQuick
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

Item {
    id: root

    required property DrawerVisibilities visibilities
    required property var panels
    required property real maxHeight
    required property bool dashboardShowing

    readonly property int padding: Tokens.padding.large
    readonly property real panelWidth: Tokens.sizes.launcher.itemWidth * 1.6 + padding * 2
    readonly property real listHeight: maxHeight - searchWrapper.implicitHeight - padding * 3

    readonly property int visibleBindCount: {
        if (!search.text.trim()) return HyprlandKeybinds.keybinds.length;
        let count = 0;
        for (const bind of HyprlandKeybinds.keybinds) {
            if (CheatsheetSearch.matchesQuery(
                CheatsheetSearch.keybindHaystack(bind, keybindList.keySubstitutions, bind.description?.split(":")[0] ?? ""),
                search.text))
                count++;
        }
        return count;
    }

    implicitWidth: panelWidth
    implicitHeight: searchWrapper.height + listWrapper.height + padding + searchWrapper.anchors.bottomMargin

    Item {
        id: listWrapper

        width: parent.width - padding * 2
        height: root.listHeight

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: searchWrapper.top
        anchors.bottomMargin: padding

        KeybindList {
            id: keybindList

            anchors.fill: parent
            contentWidth: width
            listHeight: root.listHeight
            searchQuery: search.text
        }
    }

    StyledRect {
        id: searchWrapper

        color: Colours.layer(Colours.palette.m3surfaceContainer, 2)
        radius: Tokens.rounding.full

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        implicitHeight: Math.max(searchIcon.implicitHeight, search.implicitHeight, clearIcon.implicitHeight)

        MaterialIcon {
            id: searchIcon

            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: root.padding

            text: "search"
            color: Colours.palette.m3onSurfaceVariant
        }

        StyledTextField {
            id: search

            anchors.left: searchIcon.right
            anchors.right: clearIcon.left
            anchors.leftMargin: Tokens.spacing.small
            anchors.rightMargin: Tokens.spacing.small

            topPadding: Tokens.padding.small
            bottomPadding: Tokens.padding.small

            placeholderText: HyprlandKeybinds.loading
                ? qsTr("Search keybinds…")
                : qsTr("Search %1 keybinds…").arg(root.visibleBindCount)

            Keys.onEscapePressed: root.visibilities.cheatsheet = false

            Component.onCompleted: forceActiveFocus()

            Connections {
                function onCheatsheetChanged(): void {
                    if (!root.visibilities.cheatsheet)
                        search.text = "";
                    else
                        search.forceActiveFocus();
                }

                target: root.visibilities
            }
        }

        MaterialIcon {
            id: clearIcon

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: root.padding

            width: search.text ? implicitWidth : implicitWidth / 2
            opacity: search.text ? 1 : 0

            text: "close"
            color: Colours.palette.m3onSurfaceVariant

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: search.text ? Qt.PointingHandCursor : undefined
                onClicked: search.text = ""
            }

            Behavior on width {
                Anim {
                    type: Anim.StandardSmall
                }
            }

            Behavior on opacity {
                Anim {
                    type: Anim.StandardSmall
                }
            }
        }
    }
}
