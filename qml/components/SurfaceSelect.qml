import QtQuick
import QtQuick.Controls

ComboBox {
    id: control
    property bool expressive: true
    property bool dense: true
    implicitHeight: dense ? Mui.denseInput : Mui.input
    leftPadding: Mui.outlinedInputInset
    rightPadding: IconContext.glyph("input") + Mui.spacing(2)
    contentItem: ExpressiveText {
        text: control.displayText
        alignmentContext: "selected value"
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    indicator: Icon {
        alignmentTarget: control.contentItem
        alignmentContext: "select label"
        destination: 57
        ink: Theme.dashboardMuted
        variant: "input"
        anchors.right: parent.right
        anchors.rightMargin: Mui.spacing(1)
        anchors.verticalCenter: parent.verticalCenter
        rotation: panel.requestedOpen ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: Motion.quick; easing.type: Motion.easing } }
    }
    background: Rectangle {
        property real openShape: panel.requestedOpen ? 1 : 0
        Behavior on openShape { enabled: Motion.spatial; MotionSpring { epsilon: 0.001 } }
        radius: AppShape.morph(AppShape.large, AppShape.medium, openShape, width, height)
        color: control.down ? Theme.dashboardContainerHigh : Theme.dashboardContainerLow
        border.width: control.visualFocus ? 2 : 1
        border.color: control.visualFocus ? Theme.dashboardAccent : Theme.divider
    }
    delegate: SurfaceMenuItem {
        width: ListView.view.width
        expressive: control.expressive
        dense: control.dense
        text: control.textAt(index)
        highlighted: control.highlightedIndex === index
        checked: control.currentIndex === index
        required property int index
    }
    down: pointer.pressed || panel.requestedOpen

    // Popup.visible remains true during an exit. Use its requested state for a
    // repeat click, so a new click can reverse that exit without waiting.
    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: control.enabled && !control.editable
        onClicked: {
            control.forceActiveFocus(Qt.MouseFocusReason)
            if (panel.requestedOpen)
                panel.close()
            else
                panel.open()
        }
    }

    popup: ExpressivePopover {
        id: panel
        parent: control
        anchorItem: control
        width: Math.max(0, Math.min((overlayHost?.width ?? control.width) - 2 * Theme.overlayGap, Math.max(165, anchorWidth, control.width)))
        readonly property real desiredHeight: Math.min(360, control.count * (control.dense ? Mui.denseMenuRow : Mui.menuRow) + topPadding + bottomPadding)
        height: Math.min(desiredHeight, availableAnchorHeight)
        horizontalPadding: 0
        verticalPadding: Mui.spacing(1)
        modal: false
        dim: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        contentItem: ListView {
            id: options
            clip: true
            model: control.delegateModel
            currentIndex: control.highlightedIndex
            ScrollBar.vertical: ScrollBar {
                width: 6
                contentItem: Rectangle { radius: AppShape.full(width, height); color: control.expressive ? Theme.dashboardAccent : Theme.materialAccent; opacity: 0.75 }
            }
        }
        onOpened: {
            options.positionViewAtIndex(Math.max(0, control.currentIndex), ListView.Contain)
        }
    }
    Loader {
        anchors.fill: parent
        active: AlignmentDebug.enabled
        z: 120
        sourceComponent: AlignmentGuide { leftInset: control.leftPadding; rightInset: control.rightPadding; topInset: control.topPadding; bottomInset: control.bottomPadding }
    }
}
