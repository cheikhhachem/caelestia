pragma ComponentBehavior: Bound

import "cheatsheet_search.js" as CheatsheetSearch
import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property string categoryName
    required property string searchQuery
    required property var keySubstitutions
    required property var keyBlacklist
    required property real cardWidth

    readonly property bool isCategorized: categoryName.length > 0
    readonly property int keyColumnWidth: Math.floor(cardWidth * 0.36)
    readonly property int padding: Tokens.padding.small

    implicitWidth: cardWidth
    implicitHeight: contentColumn.implicitHeight + padding * 2
    visible: repeater.count > 0

    Column {
        id: contentColumn

        width: parent.width - padding * 2
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: padding
        spacing: Tokens.spacing.small

        StyledText {
            width: parent.width
            text: root.isCategorized ? root.categoryName : qsTr("Other")
            color: Colours.palette.m3primary
            font: Tokens.font.label.builders.medium.weight(Font.Medium).build()
            elide: Text.ElideRight
        }

        Column {
            width: parent.width
            spacing: 2

            Repeater {
                id: repeater

                model: {
                    let binds;
                    if (!root.isCategorized) {
                        binds = HyprlandKeybinds.keybinds.filter(bind => root.hasDescription(bind) && root.isUncategorized(bind) && !root.containsNonFirstRepetitive(bind));
                    } else {
                        binds = HyprlandKeybinds.keybinds.filter(bind => root.hasDescription(bind) && root.isCategory(bind, root.categoryName) && !root.containsNonFirstRepetitive(bind));
                    }
                    if (!root.searchQuery.trim()) return binds;
                    const category = root.isCategorized ? root.categoryName : "";
                    return binds.filter(bind => CheatsheetSearch.matchesQuery(
                        CheatsheetSearch.keybindHaystack(bind, root.keySubstitutions, category),
                        root.searchQuery,
                    ));
                }

                delegate: BindLine {
                    required property var modelData

                    width: parent.width
                    keyColumnWidth: root.keyColumnWidth
                    keyData: modelData
                    categoryName: root.categoryName
                    keySubstitutions: root.keySubstitutions
                    keyBlacklist: root.keyBlacklist
                }
            }
        }
    }

    function hasDescription(bind): bool {
        return bind.description?.length > 0;
    }

    function isCategory(bind, name: string): bool {
        return bind.description.substring(0, bind.description.indexOf(":")) === name;
    }

    function isUncategorized(bind): bool {
        return bind.description.indexOf(":") === -1;
    }

    function containsNonFirstRepetitive(bind): bool {
        const key = bind.key;
        if (key.includes("mouse") || key.includes("page")) return false;
        if (/\d/.test(key) && !key.includes("1")) return true;
        if (/^(right|up|down)\b/i.test(key)) return true;
        return false;
    }
}
