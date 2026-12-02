import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button {
    id: button
    property int symbol: -1
    property bool showSymbol: true
    property int corners: Theme.pillRadius
    property string variant: filled ? "contained" : quiet ? "text" : "tonal"
    readonly property bool contained: variant === "contained"
    readonly property bool outlined: variant === "outlined"
    readonly property bool iconOnly: !label
    property bool filled: false
    property bool destructive: false
    property bool leftAligned: false
    property bool quiet: false
    property string segment: ""
    property string label: text
    property int motion: Theme.reducedMotion ? 0 : Theme.duration
    property string iconVariant: "action"
    property int labelSize: Theme.typeSize.label
    hoverEnabled: true
    implicitWidth: Math.max(iconOnly ? Mui.iconButton : Mui.buttonMinWidth,
                            implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: Math.max(iconOnly ? Mui.iconButton : Mui.buttonHeight, implicitContentHeight + 2 * regularVerticalPadding)
    readonly property int regularVerticalPadding: 6
    topPadding: Math.max(0, Math.min(regularVerticalPadding, (height - implicitContentHeight) / 2))
    bottomPadding: topPadding
    leftPadding: iconOnly || variant === "text" ? Mui.spacing(1) : outlined ? 15 : Mui.spacing(2)
    rightPadding: leftPadding
    Accessible.name: text

    readonly property color fillInk: destructive ? Theme.dashboardIncorrect : Theme.dashboardAccent
    readonly property color onFill: destructive && !Theme.dark ? "#ffffff" : Theme.dashboardOnAccent
    readonly property color contentInk: !enabled ? Theme.dashboardInk : contained ? onFill : destructive || outlined || variant === "text" ? fillInk : Theme.dashboardInk
    contentItem: Item {
        implicitWidth: buttonContent.implicitWidth
        implicitHeight: buttonContent.implicitHeight
        opacity: button.enabled ? 1 : Mui.disabledOpacity
        RowLayout {
            id: buttonContent
            anchors.verticalCenter: parent.verticalCenter
            anchors.horizontalCenter: button.leftAligned ? undefined : parent.horizontalCenter
            anchors.left: button.leftAligned ? parent.left : undefined
            width: Math.min(button.iconOnly ? button.width : parent.width, implicitWidth)
            spacing: Mui.spacing(1)
            Icon {
                visible: button.showSymbol && button.symbol >= 0
                Layout.alignment: Qt.AlignVCenter
                variant: button.iconVariant
                alignmentTarget: button.iconOnly ? button : buttonLabel
                alignmentContext: button.iconOnly ? "control" : "button label"
                destination: button.symbol
                ink: button.contained ? button.contentInk : button.fillInk
            }
            ExpressiveText {
                id: buttonLabel
                visible: !!button.label
                Layout.alignment: Qt.AlignVCenter
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                horizontalAlignment: button.leftAligned ? Text.AlignLeft : Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                role: "button"
                alignmentContext: "action label"
                font.pixelSize: button.labelSize
                color: button.contentInk
                text: button.label
                elide: Text.ElideRight
            }
        }
    }
    background: Rectangle {
        scale: button.down && button.motion ? Motion.pressedScale : 1
        Behavior on scale { enabled: Motion.spatial && button.motion > 0; MotionSpring { epsilon: 0.001 } }
        property real pressShape: button.pressed && button.motion ? 1 : 0
        Behavior on pressShape { enabled: Motion.spatial && button.motion > 0; MotionSpring { epsilon: 0.001 } }
        radius: AppShape.morph(button.corners, AppShape.medium, pressShape, width, height)
        readonly property real joinedRadius: AppShape.clamp(AppShape.small, width, height)
        topLeftRadius: button.segment === "end" || button.segment === "middle" ? joinedRadius : radius
        bottomLeftRadius: topLeftRadius
        topRightRadius: button.segment === "start" || button.segment === "middle" ? joinedRadius : radius
        bottomRightRadius: topRightRadius
        color: !button.enabled && button.contained
            ? Theme.mix(Theme.dashboardContainer, Theme.dashboardInk, Mui.selected(Theme.dark))
            : button.contained
            ? Theme.mix(button.fillInk, button.onFill, button.pressed ? Mui.selected(Theme.dark) : button.hovered ? Mui.hover(Theme.dark) : 0)
            : button.pressed || button.hovered
                ? Theme.mix(button.variant === "tonal" ? Theme.dashboardContainerLow : Theme.dashboardContainer,
                            button.fillInk, button.pressed ? Mui.selected(Theme.dark) : Mui.hover(Theme.dark))
                : button.variant === "tonal" ? Theme.dashboardContainerLow : "transparent"
        border.width: button.visualFocus ? 2 : button.outlined ? 1 : 0
        border.color: !button.enabled ? Theme.divider : button.contained ? button.onFill : button.fillInk
        Behavior on color { ColorAnimation { duration: button.motion ? Motion.quick : 0 } }
    }
    SurfaceTooltip { visible: !button.label && button.hovered; text: button.text }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { leftInset: button.leftPadding; rightInset: button.rightPadding; topInset: button.topPadding; bottomInset: button.bottomPadding }
    }
}
