import QtQuick
import QtQuick.Controls

Label {
    id: label
    property string role: "body"
    property bool secondary: role === "caption"
    readonly property var typography: Mui.type(role)
    font.family: Theme.dashboardFont
    font.pixelSize: typography[0]
    font.weight: typography[1]
    // MUI only applies its default tracking to Roboto. Cascadia uses its own spacing.
    lineHeightMode: Text.FixedHeight
    property real lineHeightRatio: typography[2]
    lineHeight: Math.ceil(font.pixelSize * lineHeightRatio)
    verticalAlignment: Text.AlignVCenter
    property string alignmentContext: role
    color: secondary ? Theme.dashboardMuted : Theme.dashboardInk
    textFormat: Text.PlainText
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide {
            baselineY: label.baselineOffset
            lineStep: label.lineHeight
            lineCount: label.lineCount
            targetContext: label.alignmentContext
            readonly property bool singleLine: label.lineCount === 1 && label.truncated === false
            TextMetrics {
                id: ink
                font: label.font
                text: label.text
            }
            inkBounds: singleLine
                ? Qt.rect(label.leftPadding + (label.effectiveHorizontalAlignment === Text.AlignHCenter
                    ? (label.availableWidth - ink.advanceWidth) / 2
                    : label.effectiveHorizontalAlignment === Text.AlignRight ? label.availableWidth - ink.advanceWidth : 0)
                    + ink.tightBoundingRect.x, label.baselineOffset + ink.tightBoundingRect.y,
                    ink.tightBoundingRect.width, ink.tightBoundingRect.height)
                : Qt.rect(0, 0, 0, 0)
        }
    }
}
