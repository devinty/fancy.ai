import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button {
    id: button
    property int symbol: -1
    property bool showSymbol: true
    property int corners: Theme.pillRadius
    property bool filled: false
    property bool destructive: false
    property bool leftAligned: false
    property bool quiet: false
    property string segment: ""
    property string label: text
    property int motion: Theme.reducedMotion ? 0 : Theme.duration
    property int iconSize: Theme.iconMedium
    property int labelSize: Theme.typeSize.label
    hoverEnabled: true
    implicitHeight: Theme.buttonHeight
    topPadding: 5
    bottomPadding: 5
    leftPadding: label ? 15 : 11
    rightPadding: leftPadding
    Accessible.name: text

    readonly property color fillInk: destructive ? Theme.dashboardIncorrect : Theme.dashboardAccent
    readonly property color onFill: destructive && !Theme.dark ? "#ffffff" : Theme.dashboardOnAccent
    readonly property color contentInk: filled ? onFill : destructive ? fillInk : Theme.dashboardInk
    contentItem: RowLayout {
        spacing: 7
        opacity: button.enabled ? 1 : 0.5
        Item { Layout.fillWidth: true; visible: !button.leftAligned }
        DockIcon {
            visible: button.showSymbol && button.symbol >= 0
            Layout.preferredWidth: button.iconSize
            Layout.preferredHeight: button.iconSize
            destination: button.symbol
            ink: button.filled ? button.contentInk : button.fillInk
        }
        ExpressiveText {
            visible: !!button.label
            Layout.maximumWidth: Math.max(0, button.availableWidth - (!button.showSymbol || button.symbol < 0 ? 0 : button.iconSize + 7))
            role: "label"
            font.pixelSize: button.labelSize
            color: button.contentInk
            text: button.label
            elide: Text.ElideRight
        }
        Item { Layout.fillWidth: true }
    }
    background: Rectangle {
        radius: Math.min(button.corners, button.pressed ? Theme.fieldRadius : height / 2)
        topLeftRadius: button.segment === "end" || button.segment === "middle" ? Theme.spaceSmall : radius
        bottomLeftRadius: topLeftRadius
        topRightRadius: button.segment === "start" || button.segment === "middle" ? Theme.spaceSmall : radius
        bottomRightRadius: topRightRadius
        color: button.filled
            ? Theme.mix(button.fillInk, button.onFill, button.pressed ? 0.16 : button.hovered ? 0.08 : 0)
            : button.pressed ? Theme.dashboardContainerHighest
            : button.hovered ? Theme.dashboardContainerHigh
            : button.quiet ? "transparent" : Theme.dashboardContainerLow
        border.width: button.visualFocus ? 2 : 0
        border.color: button.filled ? button.onFill : button.fillInk
        Behavior on radius { NumberAnimation { duration: button.motion; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: button.motion } }
    }
    SurfaceTooltip { visible: !button.label && button.hovered; text: button.text }
}
