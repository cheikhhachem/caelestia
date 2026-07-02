import QtQuick
import Caelestia.Config
import qs.components
import qs.services

StyledRect {
    id: root

    required property string label

    property bool accent: false

    radius: Tokens.rounding.small
    color: accent
        ? Colours.palette.m3primaryContainer
        : Colours.palette.m3surfaceContainerHigh
    border.color: accent
        ? Colours.palette.m3primary
        : Colours.palette.m3outlineVariant
    border.width: 1

    implicitWidth: Math.max(minWidth, labelText.implicitWidth + horizontalPadding * 2)
    implicitHeight: Math.max(minHeight, labelText.implicitHeight + verticalPadding * 2)

    readonly property int minWidth: label.length <= 1 ? 16 : 18
    readonly property int minHeight: 16
    readonly property int horizontalPadding: label.length <= 1 ? 4 : 5
    readonly property int verticalPadding: 1

    StyledText {
        id: labelText

        anchors.centerIn: parent
        text: root.label
        color: accent ? Colours.palette.m3onPrimaryContainer : Colours.palette.m3onSurface
        font: Tokens.font.label.builders.small.weight(accent ? Font.DemiBold : Font.Medium).build()
    }
}
