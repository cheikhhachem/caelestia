pragma ComponentBehavior: Bound

import "cheatsheet_search.js" as CheatsheetSearch
import QtQuick
import Caelestia.Config
import qs.components
import qs.services

Item {
    id: root

    required property var keyData
    required property string categoryName
    required property var keySubstitutions
    required property var keyBlacklist
    required property int keyColumnWidth

    implicitHeight: Math.max(keysBox.height, descBox.height) + 2
    width: parent?.width ?? implicitWidth

    readonly property int keyDescGap: Tokens.spacing.large

    function transformDescription(bind, category: string): string {
        const description = bind.description;
        const regex = new RegExp("\\s*" + category + "\\s*:\\s*");
        const decategorized = description.replace(regex, "");
        const key = bind.key;
        if (!(key.includes("1") || /left/i.test(key))) return decategorized;
        const denumbered = decategorized.replace("1", "<Number>");
        return denumbered.replace(/ \b(left|right|up|down)\b/i, " <Direction>");
    }

    Item {
        id: keysBox

        width: root.keyColumnWidth
        height: keysRow.implicitHeight
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        KeyCombo {
            id: keysRow

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            keyData: root.keyData
            keySubstitutions: root.keySubstitutions
            keyBlacklist: root.keyBlacklist
        }
    }

    Item {
        id: descBox

        anchors.left: keysBox.right
        anchors.leftMargin: root.keyDescGap
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        height: descText.implicitHeight

        StyledText {
            id: descText

            width: parent.width
            wrapMode: Text.Wrap
            maximumLineCount: 2
            text: root.transformDescription(root.keyData, root.categoryName)
            color: Colours.palette.m3onSurface
            font: Tokens.font.body.builders.small.build()
        }
    }
}
