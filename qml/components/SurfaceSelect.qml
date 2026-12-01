import QtQuick
import QtQuick.Controls

ComboBox {
    id: control
    property bool expressive: true
    delegate: SurfaceMenuItem {
        width: ListView.view.width
        expressive: control.expressive
        text: control.textAt(index)
        highlighted: control.highlightedIndex === index
        checked: control.currentIndex === index
        required property int index
    }
    popup: ExpressivePopover {
        id: panel
        parent: Overlay.overlay
        property point trigger: Qt.point(0, 0)
        property real triggerWidth: control.width
        property real below: 0
        function positionAtTrigger() {
            trigger = control.mapToItem(parent, 0, 0)
            const corner = control.mapToItem(parent, control.width, control.height)
            triggerWidth = corner.x - trigger.x
            below = corner.y + 8
        }
        onAboutToShow: positionAtTrigger()
        Connections {
            target: panel.parent
            enabled: panel.visible
            function onWidthChanged() { panel.positionAtTrigger() }
            function onHeightChanged() { panel.positionAtTrigger() }
        }
        width: Math.min(parent.width - 16, Math.max(165, triggerWidth))
        x: Math.max(8, Math.min(parent.width - width - 8, trigger.x))
        readonly property real availableBelow: parent.height - below - 8
        readonly property real availableAbove: trigger.y - 16
        readonly property bool upward: availableBelow < desiredHeight && availableAbove > availableBelow
        readonly property real desiredHeight: Math.min(360, control.count * 36 + 10)
        y: upward ? trigger.y - height - 8 : below
        height: Math.max(0, Math.min(desiredHeight, upward ? availableAbove : availableBelow))
        padding: 5
        modal: false
        dim: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        contentItem: ListView {
            id: options
            clip: true
            model: panel.visible ? control.delegateModel : null
            currentIndex: control.highlightedIndex
            ScrollBar.vertical: ScrollBar {
                width: 6
                contentItem: Rectangle { radius: 3; color: control.expressive ? Theme.dashboardAccent : Theme.materialAccent; opacity: 0.75 }
            }
        }
        onOpened: {
            positionAtTrigger()
            options.positionViewAtIndex(Math.max(0, control.currentIndex), ListView.Contain)
        }
    }
}
